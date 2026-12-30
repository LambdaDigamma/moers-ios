import Combine
import Core
import FactoryKit
import Fuse
import SwiftUI
import UIKit

public final class SearchDrawerViewController: UIViewController {
    
    @LazyInjected(\.locationManager) private var locationManager
    
    weak var container: MapContainerViewController?
    
    public let searchDrawer = SearchDrawerView()
    public let searchController = UISearchController(searchResultsController: nil)
    
    private let fuse = Fuse(threshold: 0.25, isCaseSensitive: false)
    private var locations: [Location] = []
    private var locationsByID: [Core.AnyLocation: Location] = [:]
    private var categorySymbols: [String: String] = [:]
    private var dataSource: UICollectionViewDiffableDataSource<MapSearchSection, SearchDrawerItem>!
    private var distanceUpdates: AnyCancellable?
    
    public init() {
        super.init(nibName: nil, bundle: nil)
        configureSearch()
        searchDrawer.collectionView.delegate = self
        configureDataSource()
    }

    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func loadView() {
        view = searchDrawer
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        setContentScrollView(searchDrawer.collectionView)
    }

    var compactSheetHeight: CGFloat {
        let field = searchController.searchBar.searchTextField
        guard let navigationController, let panel = navigationController.viewIfLoaded, field.window != nil else { return 92 }
        let frame = field.convert(field.bounds, to: panel)
        // Repeat the space between the sheet's top edge and the field below the field.
        return frame.isEmpty ? 92 : frame.minY + frame.maxY
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let sheet = navigationController?.presentingViewController == nil
            ? nil : navigationController?.presentationController as? UISheetPresentationController
        searchDrawer.collectionView.isHidden = sheet?.selectedDetentIdentifier == MapSheetPresentationController.compactDetent
        container?.updateSheetLayout()
    }

    private func configureSearch() {

        definesPresentationContext = true
        searchController.searchResultsUpdater = self
        searchController.delegate = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.hidesNavigationBarDuringPresentation = false

        let bar = searchController.searchBar
        bar.delegate = self
        bar.placeholder = String(localized: "Where do you want to go?", bundle: .module)
        bar.accessibilityIdentifier = "SearchBar"
        bar.searchTextField.adjustsFontForContentSizeCategory = true
        bar.searchTextField.allowsCopyingTokens = false
        // Let the navigation bar supply the side margins. When search activates, UIKit otherwise
        // expands the bar to the entire sheet width and the Close button goes past the trailing edge.
        let title = UIView(frame: CGRect(origin: .zero, size: UIView.layoutFittingExpandedSize))
        title.frame.size.height = bar.sizeThatFits(title.bounds.size).height
        bar.translatesAutoresizingMaskIntoConstraints = false
        title.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: title.trailingAnchor),
            bar.topAnchor.constraint(equalTo: title.topAnchor),
            bar.bottomAnchor.constraint(equalTo: title.bottomAnchor)
        ])
        navigationItem.titleView = title
    }

    func focusSearch() {
        searchController.isActive = true
        searchController.searchBar.searchTextField.becomeFirstResponder()
    }

    private func configureDataSource() {
        let categoryRegistration = UICollectionView.CellRegistration<MapCategoryCell, String> {
            [weak self] cell, _, category in
            guard let self else { return }
            cell.configure(category: category, symbol: categorySymbols[category] ?? "tag.fill")
        }
        let placeRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, Core.AnyLocation> {
            [weak self] cell, _, identifier in
            guard let location = self?.locationsByID[identifier] else { return }
            cell.contentConfiguration = UIProperties.listContent(for: location)
            cell.accessibilityTraits.insert(.button)
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: searchDrawer.collectionView) {
            collection, indexPath, item in
            switch item {
            case .category(let category):
                collection.dequeueConfiguredReusableCell(using: categoryRegistration, for: indexPath, item: category)
            case .location(let identifier):
                collection.dequeueConfiguredReusableCell(using: placeRegistration, for: indexPath, item: identifier)
            }
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { view, _, _ in
            var content = UIListContentConfiguration.prominentInsetGroupedHeader()
            content.text = String(localized: "Places", bundle: .module)
            content.textProperties.color = .label
            view.contentConfiguration = content
            view.accessibilityTraits.insert(.header)
        }
        dataSource.supplementaryViewProvider = { collection, _, indexPath in
            collection.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
    }

    private func updateResults() {
        let query = (searchController.searchBar.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let selectedCategories = searchController.searchBar.searchTextField.tokens.compactMap { $0.representedObject as? String }
        categorySymbols.removeAll(keepingCapacity: true)
        let candidates = locations.filter { location in
            let tags = location.tags
            guard selectedCategories.allSatisfy(tags.contains) else { return false }
            for tag in tags where !selectedCategories.contains(tag) {
                categorySymbols[tag] = location is Entry ? "tag.fill" : UIProperties.symbolName(for: location)
            }
            return true
        }
        let categories = categorySymbols.keys.sorted()
        let suggestions = query.isEmpty ? categories : Array(categories.filter { $0.localizedStandardContains(query) }.prefix(5))
        let results = query.isEmpty ? candidates : matches(query, in: candidates.map(\.name)).map { candidates[$0] }
        locationsByID.removeAll(keepingCapacity: true)
        var snapshot = NSDiffableDataSourceSnapshot<MapSearchSection, SearchDrawerItem>()
        snapshot.appendSections([.categories])
        snapshot.appendItems(suggestions.map(SearchDrawerItem.category), toSection: .categories)
        if !results.isEmpty {
            snapshot.appendSections([.places])
            snapshot.appendItems(results.compactMap { location in
                let identifier = Core.AnyLocation(location)
                guard locationsByID[identifier] == nil else { return nil }
                locationsByID[identifier] = location
                return .location(identifier)
            }, toSection: .places)
        }
        let previousItems = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { previousItems.contains($0) })
        dataSource.apply(snapshot, animatingDifferences: false)
        if results.isEmpty, suggestions.isEmpty, !query.isEmpty || !selectedCategories.isEmpty {
            var empty = UIContentUnavailableConfiguration.search()
            empty.text = String(localized: "No Results", bundle: .module)
            searchDrawer.collectionView.backgroundView = UIContentUnavailableView(configuration: empty)
        } else {
            searchDrawer.collectionView.backgroundView = nil
        }
    }

    private func matches(_ query: String, in names: [String]) -> [Int] {
        // Prefer actual name matches. Only suggest spelling corrections when no name contains the query.
        let exact = names.indices.filter { names[$0].localizedStandardContains(query) }
        if !exact.isEmpty {
            return exact.sorted {
                let first = names[$0].localizedCaseInsensitiveCompare(query) == .orderedSame
                let second = names[$1].localizedCaseInsensitiveCompare(query) == .orderedSame
                return first && !second
            }
        }
        return fuse.search(query, in: names).sorted { $0.score < $1.score }.map(\.index)
    }

    private func updateLocations() {
        updateResults()
        distanceUpdates = locationManager.updateDistances(locations: locations)
            .receive(on: DispatchQueue.main)
            .sink { _ in } receiveValue: { [weak self] locations in
                self?.locations = locations.sorted { $0.distance < $1.distance }
                self?.updateResults()
            }
    }

    public func addLocation(_ location: Location) {
        locations.append(location)
        updateLocations()
    }

    nonisolated deinit {}
}

extension SearchDrawerViewController: UISearchResultsUpdating, UISearchControllerDelegate {
    public func updateSearchResults(for searchController: UISearchController) {
        updateResults()
    }

    public func didPresentSearchController(_ searchController: UISearchController) {
        // UIKit completes placement of the search field after this callback.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.searchController.isActive else { return }
            self.searchController.searchBar.searchTextField.becomeFirstResponder()
        }
    }
}

extension SearchDrawerViewController: UISearchBarDelegate {
    
    public func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        if let sheet = navigationController?.presentationController as? UISheetPresentationController {
            sheet.animateChanges { sheet.selectedDetentIdentifier = .large }
        }
    }

    public func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
    
}

extension SearchDrawerViewController: UICollectionViewDelegate {
    public func scrollViewDidChangeAdjustedContentInset(_ scrollView: UIScrollView) {
        guard #available(iOS 27.1, *) else { return }
        // Keep the side bar inset for rows only. The scroll indicator belongs at the sheet edge.
        let automatic = traitCollection.verticalBarEdge == .unspecified
        if scrollView.automaticallyAdjustsScrollIndicatorInsets != automatic {
            scrollView.automaticallyAdjustsScrollIndicatorInsets = automatic
        }
        let safe = scrollView.adjustedContentInset
        let insets = automatic ? UIEdgeInsets.zero : UIEdgeInsets(top: safe.top, left: 0, bottom: safe.bottom, right: 0)
        if scrollView.verticalScrollIndicatorInsets != insets {
            scrollView.verticalScrollIndicatorInsets = insets
        }
    }
    
    public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
        collectionView.deselectItem(at: indexPath, animated: true)
        
        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }
        
        switch item {
        case .category(let category):
            let field = searchController.searchBar.searchTextField
            let token = UISearchToken(icon: UIImage(systemName: categorySymbols[category] ?? "tag.fill"), text: category)
            token.representedObject = category
            field.insertToken(token, at: field.tokens.count)
            searchController.searchBar.text = ""
        case .location(let identifier):
            guard let location = locationsByID[identifier] else { return }
            container?.showLocation(location)
        }
        
    }
}

extension SearchDrawerViewController: EntryDatasource, CameraDatasource, PetrolDatasource {
    
    func didReceiveEntries(_ entries: [Entry]) {
        locations.removeAll { $0 is Entry }
        locations.append(contentsOf: entries)
        updateLocations()
    }

    func didReceiveCameras(_ cameras: [Camera]) {
        locations.removeAll { $0 is Camera }
        locations.append(contentsOf: cameras)
        updateLocations()
    }

    func didReceivePetrolStations(_ stations: [PetrolStationViewModel]) {
        locations.removeAll { $0 is PetrolStationViewModel }
        locations.append(contentsOf: stations)
        updateLocations()
    }
    
}

#Preview {
    let controller = SearchDrawerViewController()
    controller.addLocation(Camera.stub(withID: 1))
    return UINavigationController(rootViewController: controller)
}
