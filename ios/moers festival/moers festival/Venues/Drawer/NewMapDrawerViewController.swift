//
//  NewMapDrawerViewController.swift
//  moers festival
//
//  Created by Lennart Fischer on 20.03.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import UIKit
import Core
import Events
import FactoryKit
import Combine

protocol FestivalMapDrawerDelegate: AnyObject {
    func drawerDidSelectBooth(_ booth: DorfFeature)
    func drawerDidSelectVenue(_ venue: FestivalPlaceRowUi)
    func drawerDidSelectCategory()
    func drawerDidBeginSearch()
}

final class NewMapDrawerViewController: UIViewController {
    weak var delegate: FestivalMapDrawerDelegate?
    @LazyInjected(\.placeRepository) var placeRepository

    private var cancellables = Set<AnyCancellable>()
    private(set) var dataSource: UICollectionViewDiffableDataSource<DrawerFestivalMapSection, DrawerItem>!
    private var allPlaces: [Place] = []
    private var booths: [DorfFeature] = []
    private var placesByID: [Place.ID: Place] = [:]
    private var boothsByID: [UUID: DorfFeature] = [:]
    private(set) var selectedFilter: FestivalMapFilter = .all
    let categoriesView = FestivalMapCategoriesView()
    var mapToolbarItems: [UIBarButtonItem] = []
    private var usesSidebar = false
    var onDidAppear: (() -> Void)?
    var onCompactSheetHeightChange: (() -> Void)?

    let searchBar = UISearchBar()
    var searchField: UISearchTextField { searchBar.searchTextField }

    /// Apple Maps keeps the field 16 points below the sheet's top edge, which is this inset plus the search bar's own 10 points of padding.
    private static let headerTopInset: CGFloat = 6
    private let header = UIStackView()
    private var headerTop: NSLayoutConstraint?

    var compactSheetHeight: CGFloat {
        // Like the collapsed Apple Maps sheet: only the search field, the filter pills stay below the fold.
        let searchHeight = max(56, searchBar.sizeThatFits(CGSize(width: view.bounds.width, height: 0)).height)
        // The sheet is resolved before it is laid out, so read the inset from the screen the map is on.
        let bottomInset = navigationController?.presentingViewController?.view.safeAreaInsets.bottom ?? view.safeAreaInsets.bottom
        return Self.headerTopInset + searchHeight + bottomInset + 8
    }

    private lazy var collectionView: UICollectionView = {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        configuration.headerMode = .supplementary
        configuration.backgroundColor = .clear
        let collection = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewCompositionalLayout.list(using: configuration))
        collection.translatesAutoresizingMaskIntoConstraints = false
        collection.backgroundColor = .clear
        collection.delegate = self
        collection.keyboardDismissMode = .interactive
        collection.accessibilityIdentifier = "FestivalMapPlaces"
        return collection
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        searchBar.searchBarStyle = .minimal
        searchBar.placeholder = String(localized: "Search venues and booths")
        searchBar.delegate = self
        searchBar.returnKeyType = .search
        searchField.clearButtonMode = .whileEditing
        searchField.adjustsFontForContentSizeCategory = true
        searchField.font = .preferredFont(forTextStyle: .body)
        searchField.accessibilityIdentifier = "FestivalMapSearch"
        searchField.addAction(UIAction { [weak self] _ in self?.reloadDataSource() }, for: .editingChanged)
        categoriesView.onSelect = { [weak self] filter in
            guard let self else { return }
            self.selectFilter(filter)
            self.delegate?.drawerDidSelectCategory()
        }
        // Like Apple Maps, the header is a plain view instead of navigation bar content, so its spacing is ours to set.
        header.translatesAutoresizingMaskIntoConstraints = false
        header.axis = .vertical
        header.addArrangedSubview(searchBar)
        header.addArrangedSubview(categoriesView)
        view.addSubview(header)
        view.addSubview(collectionView)
        // The collapsed sheet is shorter than the header, so the list must not squeeze the header to fit.
        let headerTop = header.topAnchor.constraint(equalTo: view.topAnchor, constant: Self.headerTopInset)
        self.headerTop = headerTop
        let collectionBottom = collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        collectionBottom.priority = UILayoutPriority(500)
        NSLayoutConstraint.activate([
            collectionBottom,
            headerTop,
            header.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.topAnchor.constraint(equalTo: header.bottomAnchor)
        ])
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: NewMapDrawerViewController, _) in
            self.onCompactSheetHeightChange?()
        }
        setupDataSource()
        observePlaces()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureMapControls(usesSidebar: usesSidebar)
    }

    func configureMapControls(usesSidebar: Bool) {
        self.usesSidebar = usesSidebar
        // The sidebar sits under the floating tab bar, which only the navigation bar lays out around.
        // The sheet has no such bar, so its search field is part of the header.
        navigationController?.setNavigationBarHidden(!usesSidebar, animated: false)
        if usesSidebar {
            header.removeArrangedSubview(searchBar)
            searchBar.removeFromSuperview()
            navigationItem.titleView = searchBar
            navigationItem.largeTitleDisplayMode = .never
            if #available(iOS 27, *) { navigationItem.navigationBarMinimization.minimizationBehavior = .never }
        } else {
            navigationItem.titleView = nil
            if searchBar.superview !== header { header.insertArrangedSubview(searchBar, at: 0) }
        }
        headerTop?.constant = usesSidebar ? 0 : Self.headerTopInset
        setToolbarItems(usesSidebar ? mapToolbarItems : [], animated: false)
        navigationController?.setToolbarHidden(!usesSidebar || mapToolbarItems.isEmpty, animated: false)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        var isCollapsed = false
        if let navigationController, navigationController.presentingViewController != nil {
            let sheet = navigationController.presentationController as? UISheetPresentationController
            isCollapsed = sheet?.selectedDetentIdentifier == .mapSearch
        }
        collectionView.isHidden = isCollapsed
        if usesSidebar, let bar = navigationController?.navigationBar, !bar.isHidden {
            headerTop?.constant = max(0, view.convert(bar.bounds, from: bar).maxY)
        }
        // Hiding the pills would change the header's height during layout. Without this they show through the tab bar below the collapsed sheet.
        categoriesView.alpha = isCollapsed ? 0 : 1
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        onDidAppear?()
    }

    func selectFilter(_ filter: FestivalMapFilter) {
        guard selectedFilter != filter else { return }
        selectedFilter = filter
        if categoriesView.selectedFilter != filter { categoriesView.select(filter) }
        reloadDataSource()
    }

    func resignSearch() {
        searchField.resignFirstResponder()
    }

    func updateBooths(_ booths: [DorfFeature]) {
        self.booths = booths.sorted {
            ($0.properties.name ?? "").localizedStandardCompare($1.properties.name ?? "") == .orderedAscending
        }
        boothsByID = Dictionary(booths.map { ($0.identifier, $0) }, uniquingKeysWith: { _, last in last })
        reloadDataSource()
    }

    func updatePlaces(_ places: [Place]) {
        placesByID = Dictionary(places.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        allPlaces = placesByID.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        reloadDataSource()
    }

    private func observePlaces() {
        placeRepository.changeObserver()
            .receive(on: DispatchQueue.main)
            .sink { _ in } receiveValue: { [weak self] places in self?.updatePlaces(places) }
            .store(in: &cancellables)
    }

    private func reloadDataSource() {
        guard let dataSource else { return }
        let query = (searchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let places = allPlaces.filter {
            (selectedFilter == .all || selectedFilter == .venues)
                && (query.isEmpty || "\($0.name) \($0.streetName ?? "") \($0.streetNumber ?? "")"
                    .localizedStandardContains(query))
        }
        let matchingBooths = booths.filter {
            selectedFilter != .venues && (selectedFilter != .food || $0.properties.isFood)
                && (query.isEmpty || "\($0.properties.name ?? "") \($0.properties.description ?? "")"
                    .localizedStandardContains(query))
        }
        var snapshot = NSDiffableDataSourceSnapshot<DrawerFestivalMapSection, DrawerItem>()
        if !places.isEmpty {
            snapshot.appendSections([.main])
            snapshot.appendItems(places.map { .venue($0.id) }, toSection: .main)
        }
        if !matchingBooths.isEmpty {
            snapshot.appendSections([.booths])
            snapshot.appendItems(matchingBooths.map { .booth($0.identifier) }, toSection: .booths)
        }
        let existing = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { existing.contains($0) })
        dataSource.apply(snapshot, animatingDifferences: false)
        updateEmptyState(isEmpty: snapshot.numberOfItems == 0, query: query)
    }

    private func updateEmptyState(isEmpty: Bool, query: String) {
        guard isEmpty else {
            collectionView.backgroundView = nil
            return
        }
        var configuration = query.isEmpty ? UIContentUnavailableConfiguration.empty() : .search()
        configuration.text = query.isEmpty ? String(localized: "No places available") : String(localized: "No results")
        configuration.secondaryText = String(localized: "Try another search or category.")
        collectionView.backgroundView = UIContentUnavailableView(configuration: configuration)
    }

    private func setupDataSource() {
        let registration = UICollectionView.CellRegistration<UICollectionViewListCell, DrawerItem> { [weak self] cell, _, item in
            guard let self else { return }
            var content = Self.placeRowContent(in: cell.traitCollection)
            switch item {
            case .venue(let id):
                guard let place = self.placesByID[id] else { return }
                content.text = place.name
                content.secondaryText = [place.streetName, place.streetNumber].compactMap { $0 }.joined(separator: " ")
                content.image = Self.badge(symbol: "music.mic", color: .systemPurple, in: cell.traitCollection)
                cell.accessibilityHint = nil
            case .booth(let id):
                guard let booth = self.boothsByID[id] else { return }
                content.text = booth.properties.name
                content.secondaryText = booth.properties.description
                content.image = Self.badge(
                    symbol: booth.properties.isFood ? "fork.knife" : "bag.fill",
                    color: booth.properties.isFood ? .systemOrange : .systemBlue,
                    in: cell.traitCollection
                )
                cell.accessibilityHint = String(localized: "Show on map")
            }
            cell.accessories = []
            cell.accessibilityTraits.insert(.button)
            cell.contentConfiguration = content
        }
        let headerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] header, _, indexPath in
            guard let section = self?.dataSource.sectionIdentifier(for: indexPath.section) else { return }
            var content = UIListContentConfiguration.prominentInsetGroupedHeader()
            content.text = section == .main ? String(localized: "Venues") : String(localized: "Booths")
            header.contentConfiguration = content
            header.accessibilityTraits.insert(.header)
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            collection.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: item)
        }
        dataSource.supplementaryViewProvider = { collection, _, indexPath in
            collection.dequeueConfiguredReusableSupplementary(using: headerRegistration, for: indexPath)
        }
        reloadDataSource()
    }

    /// A circle with a white glyph and Apple Maps' vertical gradient, lighter at the top and darker at the bottom.
    private static func badge(symbol: String, color: UIColor, in traits: UITraitCollection) -> UIImage {
        let size = CGSize(width: 32, height: 32)
        let glyph = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold))?
            .withTintColor(.white, renderingMode: .alwaysOriginal)
        let base = color.resolvedColor(with: traits)
        let colors = [base.mixed(with: .white, by: 0.32), base.mixed(with: .black, by: 0.12)].map(\.cgColor)
        return UIGraphicsImageRenderer(size: size).image { context in
            let cgContext = context.cgContext
            cgContext.addEllipse(in: CGRect(origin: .zero, size: size))
            cgContext.clip()
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1]) {
                cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            guard let glyph else { return }
            glyph.draw(at: CGPoint(x: (size.width - glyph.size.width) / 2, y: (size.height - glyph.size.height) / 2))
        }
    }

    private static func placeRowContent(in traits: UITraitCollection) -> UIListContentConfiguration {
        var content = UIListContentConfiguration.subtitleCell()
        content.textProperties.font = .preferredFont(forTextStyle: .headline, compatibleWith: traits)
        content.textProperties.numberOfLines = 0
        content.secondaryTextProperties.font = .preferredFont(forTextStyle: .subheadline, compatibleWith: traits)
        content.secondaryTextProperties.color = .secondaryLabel
        content.secondaryTextProperties.numberOfLines = 2
        content.imageProperties.maximumSize = CGSize(width: 32, height: 32)
        content.imageProperties.reservedLayoutSize = CGSize(width: 32, height: 32)
        content.imageToTextPadding = 12
        content.textToSecondaryTextVerticalPadding = 2
        content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        return content
    }

    nonisolated deinit {}
}

private extension UIColor {
    func mixed(with other: UIColor, by fraction: CGFloat) -> UIColor {
        var (r1, g1, b1, a1, r2, g2, b2, a2) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(red: r1 + (r2 - r1) * fraction, green: g1 + (g2 - g1) * fraction, blue: b1 + (b2 - b1) * fraction, alpha: a1)
    }
}

extension NewMapDrawerViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }
        resignSearch()
        switch item {
        case .venue(let id):
            guard let place = placesByID[id] else { return }
            delegate?.drawerDidSelectVenue(FestivalPlaceRowUi(id: id, name: place.name, description: "", timeInformation: nil))
        case .booth(let id):
            guard let booth = boothsByID[id] else { return }
            delegate?.drawerDidSelectBooth(booth)
        }
        collectionView.deselectItem(at: indexPath, animated: true)
    }
}

extension NewMapDrawerViewController: UISearchBarDelegate {
    func searchBarShouldBeginEditing(_ searchBar: UISearchBar) -> Bool {
        delegate?.drawerDidBeginSearch()
        return true
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        resignSearch()
    }
}
