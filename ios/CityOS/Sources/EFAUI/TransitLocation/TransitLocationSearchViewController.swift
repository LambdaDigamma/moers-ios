import Core
import CoreLocation
import EFAAPI
import UIKit

final class TransitLocationSearchViewController: UICollectionViewController, UISearchResultsUpdating, UISearchBarDelegate {
    private nonisolated enum Section: Hashable {
        case nearby, saved, recents, suggestions, results
    }
    private nonisolated enum Item: Hashable {
        case nearby
        case location(String)
    }

    private let mode: TransitLocationSearchMode
    private let saved: [TransitLocation]
    private let otherStop: TransitLocation?
    var nextStep: ((TransitLocation) -> TransitLocationSearchViewController?)?
    private let model: TransitLocationSearchViewModel
    private let onSelect: (TransitLocation) -> Void
    private let search = UISearchController(searchResultsController: nil)
    private lazy var locationService = DefaultLocationService()
    private var locations: [String: TransitLocation] = [:]
    private var source: UICollectionViewDiffableDataSource<Section, Item>!

    init(
        mode: TransitLocationSearchMode,
        service: TransitService,
        saved: [TransitLocation] = [],
        otherStop: TransitLocation? = nil,
        onSelect: @escaping (TransitLocation) -> Void
    ) {
        self.mode = mode
        self.saved = saved
        self.otherStop = otherStop
        model = TransitLocationSearchViewModel(service: service, stopsOnly: mode == .departuresBoard)
        self.onSelect = onSelect
        super.init(collectionViewLayout: TransitList.layout())
        title = mode.title
        navigationItem.backButtonDisplayMode = .minimal
        if #available(iOS 26, *), let otherStop {
            navigationItem.subtitle = mode == .arrival
                ? String(localized: "From \(otherStop.displayName)", bundle: .module)
                : String(localized: "To \(otherStop.displayName)", bundle: .module)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.accessibilityIdentifier = "transit.locations"
        collectionView.backgroundColor = .systemBackground
        collectionView.keyboardDismissMode = .interactive
        collectionView.collectionViewLayout = TransitList.layout { [weak self] index, configuration in
            guard let self, let section = source?.sectionIdentifier(for: index) else { return }
            if section == .saved || section == .recents || section == .suggestions { configuration.headerMode = .supplementary }
            if section == .recents {
                configuration.trailingSwipeActionsConfigurationProvider = { [weak self] in self?.removeAction(at: $0) }
            }
        }
        let close = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.navigationController?.dismiss(animated: true)
        })
        close.accessibilityIdentifier = "transit.locations.close"
        if navigationController?.viewControllers.first === self {
            navigationItem.leftBarButtonItem = close
        } else {
            navigationItem.rightBarButtonItem = close
        }
        search.obscuresBackgroundDuringPresentation = false
        search.hidesNavigationBarDuringPresentation = false
        search.automaticallyShowsCancelButton = false
        search.searchResultsUpdater = self
        search.searchBar.delegate = self
        search.searchBar.placeholder = mode == .departuresBoard
            ? String(localized: "Stop or station", bundle: .module)
            : String(localized: "Stop or address", bundle: .module)
        search.searchBar.searchTextField.accessibilityIdentifier = "transit.query"
        search.searchBar.searchTextField.textContentType = .location
        search.searchBar.autocorrectionType = .no
        navigationItem.searchController = search
        navigationItem.preferredSearchBarPlacement = .stacked
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true
        configureDataSource()
        model.onChange = { [weak self] in self?.render() }
        render()
        model.loadRecentSearches()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !model.searchActive { search.searchBar.becomeFirstResponder() }
    }

    func updateSearchResults(for searchController: UISearchController) {
        model.searchTerm = searchController.searchBar.text ?? ""
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }

    private func configureDataSource() {
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, item in
            guard let self else { return }
            var content = UIListContentConfiguration.subtitleCell()
            content.textProperties.numberOfLines = 0
            content.secondaryTextProperties.numberOfLines = 0
            content.imageProperties.reservedLayoutSize = CGSize(width: 26, height: 26)
            cell.accessibilityTraits = .button
            switch item {
            case .nearby:
                content.image = UIImage(systemName: model.searchingNearby ? "clock.arrow.circlepath" : "location.fill")
                content.text = model.searchingNearby
                    ? String(localized: "Back to suggestions", bundle: .module)
                    : String(localized: "Stops near me", bundle: .module)
                content.imageProperties.tintColor = .systemBlue
                cell.accessibilityIdentifier = "transit.nearby"
            case .location(let id):
                guard let location = locations[id] else { return }
                content.text = location.displayName
                content.secondaryText = location.subtitle
                content.image = UIImage(systemName: location.symbolName)
                content.imageProperties.tintColor = .secondaryLabel
                if id == otherStop?.transitID {
                    content.textProperties.color = .secondaryLabel
                    content.secondaryText = mode == .arrival
                        ? String(localized: "Already selected as start", bundle: .module)
                        : String(localized: "Already selected as destination", bundle: .module)
                    cell.accessibilityTraits.insert(.notEnabled)
                }
                cell.accessibilityIdentifier = "transit.stop.\(location.stationID.map(String.init) ?? location.locationType.rawValue)"
            }
            cell.contentConfiguration = content
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            collection.dequeueConfiguredReusableCell(using: row, for: indexPath, item: item)
        }
        source.supplementaryViewProvider = TransitList.headers { [weak self] index in
            switch self?.source.sectionIdentifier(for: index) {
            case .saved: String(localized: "Saved stops", bundle: .module)
            case .recents: String(localized: "Recent", bundle: .module)
            case .suggestions: String(localized: "Suggested stops", bundle: .module)
            default: nil
            }
        }
    }

    private func render() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        var items: [String: TransitLocation] = [:]
        func add(_ locations: [TransitLocation], in section: Section) {
            let ids = locations.compactMap { location -> Item? in
                let id = location.transitID
                guard !location.routingIdentifier.isEmpty, items[id] == nil else { return nil }
                if id == otherStop?.transitID && section != .results { return nil }
                items[id] = location
                return .location(id)
            }
            if !ids.isEmpty {
                snapshot.appendSections([section])
                snapshot.appendItems(ids)
            }
        }

        if !model.searchActive || model.searchingNearby {
            snapshot.appendSections([.nearby])
            snapshot.appendItems([.nearby])
        }
        if model.searchActive {
            add(model.transitLocations, in: .results)
        } else {
            add(saved, in: .saved)
            add(model.recentSearches, in: .recents)
            add(TransitStops.suggestions, in: .suggestions)
        }
        locations = items
        let existing = Set(source.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter(existing.contains))
        source.apply(snapshot, animatingDifferences: false)
        setNeedsUpdateContentUnavailableConfiguration()
    }

    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        switch model.state {
        case .empty:
            contentUnavailableConfiguration = nil
        case .loading:
            contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        case .success:
            guard locations.isEmpty else {
                contentUnavailableConfiguration = nil
                return
            }
            var empty = UIContentUnavailableConfiguration.search()
            empty.text = String(localized: "No stops found", bundle: .module)
            empty.secondaryText = String(localized: "Try a different name or include the city.", bundle: .module)
            contentUnavailableConfiguration = empty
        case .error(let error):
            if (error as? CLError)?.code == .denied {
                contentUnavailableConfiguration = TransitList.unavailable(
                    String(localized: "Location access is off", bundle: .module),
                    symbol: "location.slash", detail: String(localized: "Search by name or allow location access in Settings.", bundle: .module)
                )
            } else {
                contentUnavailableConfiguration = TransitList.unavailable(
                    String(localized: "Couldn’t load stops", bundle: .module), symbol: "exclamationmark.triangle"
                ) { [weak self] in
                    guard let self else { return }
                    if model.searchingNearby { model.findNearby(using: locationService) } else { model.search() }
                }
            }
        }
    }

    override func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        guard case .location(let id) = source.itemIdentifier(for: indexPath) else { return true }
        return id != otherStop?.transitID
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        switch source.itemIdentifier(for: indexPath) {
        case .location(let id):
            guard let stop = locations[id], id != otherStop?.transitID else { return }
            if let next = nextStep?(stop) {
                model.addNewRecentSearch(transitLocation: stop)
                navigationController?.pushViewController(next, animated: true)
            } else {
                model.onChange = nil
                model.addNewRecentSearch(transitLocation: stop)
                navigationController?.dismiss(animated: true) { [onSelect] in onSelect(stop) }
            }
        case .nearby:
            search.searchBar.resignFirstResponder()
            if model.searchingNearby { model.endNearbySearch() } else { model.findNearby(using: locationService) }
        case nil: break
        }
    }

    private func removeAction(at indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard case .location(let id) = source.itemIdentifier(for: indexPath) else { return nil }
        let remove = UIContextualAction(style: .destructive, title: String(localized: "Remove", bundle: .module)) { [weak self] _, _, done in
            self?.model.removeRecentSearch(id: id)
            done(true)
        }
        remove.image = UIImage(systemName: "trash")
        return UISwipeActionsConfiguration(actions: [remove])
    }

    nonisolated deinit {}
}

#Preview("Find a stop") {
    UINavigationController(rootViewController: TransitLocationSearchViewController(mode: .departure, service: StaticTransitService()) { _ in })
}
