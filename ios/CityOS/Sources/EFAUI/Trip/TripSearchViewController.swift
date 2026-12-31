import AppScaffold
import Core
import EFAAPI
import UIKit

public final class TripSearchViewController: UICollectionViewController {
    private nonisolated enum Section: Hashable {
        case query, results
    }
    private nonisolated enum Item: Hashable {
        case options, state, trip(TripIdentifier)
    }
    private let model: TripSearchViewModel
    private var source: UICollectionViewDiffableDataSource<Section, Item>!
    private let controls = TripQueryControls()
    private var paletteHeight: CGFloat = 0
    private var searchTask: Task<Void, Never>?

    public init(viewModel: TripSearchViewModel) {
        model = viewModel
        super.init(collectionViewLayout: TransitList.layout { _, list in
            list.separatorConfiguration.topSeparatorVisibility = .hidden
            list.separatorConfiguration.bottomSeparatorInsets = .init(top: 0, leading: 20, bottom: 0, trailing: 20)
        })
        navigationItem.title = String(localized: "Connections", bundle: .module)
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.backButtonDisplayMode = .minimal
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.backgroundColor = .systemBackground
        collectionView.accessibilityIdentifier = "transit.connections"
        let refresh = UIRefreshControl()
        refresh.addAction(UIAction { [weak self] _ in self?.search() }, for: .valueChanged)
        collectionView.refreshControl = refresh
        configureNavigation()
        configureDataSource()
        search()
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        rememberSearch()
    }

    private func rememberSearch() {
        guard let origin = model.origin, let destination = model.destination else { return }
        let activity = TransportationUserActivity.configureTransportationSearch(origin: origin.displayName, destination: destination.displayName)
        let payload = TripSearchActivityData(
            origin: origin.displayName, destination: destination.displayName,
            originID: origin.routingIdentifier, destinationID: destination.routingIdentifier
        )
        try? activity.setTypedPayload(payload)
        UserActivity.current = activity
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isMovingFromParent { searchTask?.cancel() }
    }

    private func configureNavigation() {
        navigationItem.titleMenuProvider = { [weak self] _ in
            guard let self else { return nil }
            let start = UIAction(title: TransitLocationSearchMode.departure.title, image: UIImage(systemName: "circle.circle")) { [weak self] _ in
                self?.edit(.departure)
            }
            start.subtitle = model.origin?.displayName
            start.accessibilityIdentifier = "transit.route.origin"
            let end = UIAction(title: TransitLocationSearchMode.arrival.title, image: UIImage(systemName: "mappin")) { [weak self] _ in
                self?.edit(.arrival)
            }
            end.subtitle = model.destination?.displayName
            end.accessibilityIdentifier = "transit.route.destination"
            return UIMenu(children: [start, end])
        }
        let swap = UIBarButtonItem(image: UIImage(systemName: "arrow.up.arrow.down"), primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            model.swapOriginDestination()
            search()
        })
        swap.accessibilityIdentifier = "transit.swap"
        swap.accessibilityLabel = String(localized: "Swap starting point and destination", bundle: .module)
        navigationItem.rightBarButtonItem = swap
        controls.onOptions = { [weak self] in self?.showOptions() }
        controls.onEarlier = { [weak self] in self?.loadMore(.earlier) }
        controls.onLater = { [weak self] in self?.loadMore(.later) }
        paletteHeight = controls.preferredHeight
        navigationItem.navigationBarPalette = NavigationBarPalette.make(contentView: controls, preferredHeight: paletteHeight)
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let palette = navigationItem.navigationBarPalette else { return }
        let height = controls.preferredHeight
        guard abs(height - paletteHeight) > 0.5 else { return }
        paletteHeight = height
        NavigationBarPalette.setPreferredHeight(height, of: palette)
    }

    private func updateTitle() {
        guard let origin = model.origin?.displayName, let destination = model.destination?.displayName else { return }
        if #available(iOS 26, *) {
            navigationItem.title = destination
            navigationItem.subtitle = String(localized: "From \(origin)", bundle: .module)
        } else {
            navigationItem.title = "\(origin) → \(destination)"
        }
    }

    private func configureDataSource() {
        let header = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, _ in
            guard let self, controls.superview !== cell.contentView else { return }
            cell.isAccessibilityElement = false
            controls.removeFromSuperview()
            cell.contentView.directionalLayoutMargins = .zero
            cell.contentView.pinTransitContent(controls, to: cell.contentView.layoutMarginsGuide)
        }
        let result = UICollectionView.CellRegistration<TripResultCell, TripIdentifier> { [weak self] cell, _, id in
            if let route = self?.model.routes[id] { cell.apply(TripSummary(route: route)) }
        }
        let state = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, _ in
            cell.accessibilityIdentifier = "transit.connections.status"
            cell.contentConfiguration = self?.statusConfiguration()
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .options: collection.dequeueConfiguredReusableCell(using: header, for: indexPath, item: item)
            case .trip(let id): collection.dequeueConfiguredReusableCell(using: result, for: indexPath, item: id)
            case .state: collection.dequeueConfiguredReusableCell(using: state, for: indexPath, item: item)
            }
        }
    }

    private func edit(_ mode: TransitLocationSearchMode) {
        let picker = TransitLocationSearchViewController(mode: mode, service: model.service) { [weak self] location in
            guard let self else { return }
            let other = mode == .departure ? model.destination : model.origin
            if location.transitID == other?.transitID {
                model.swapOriginDestination()
            } else if mode == .departure {
                model.origin = location
            } else {
                model.destination = location
            }
            search()
        }
        TransitList.present(picker, from: self)
    }

    private func statusConfiguration() -> UIContentUnavailableConfiguration {
        if searchTask != nil { return .loading() }
        if let error = model.result.error, !(error is DateError || error is HourError) {
            return TransitList.unavailable(String(localized: "Couldn’t load connections", bundle: .module), symbol: "exclamationmark.triangle") { [weak self] in
                self?.search()
            }
        }
        var state = TransitList.unavailable(
            String(localized: "No connections found", bundle: .module),
            symbol: "bus", detail: model.result.error?.localizedDescription ?? String(localized: "Try a different time or change the filters.", bundle: .module)
        )
        state.button.title = String(localized: "Time and options", bundle: .module)
        state.buttonProperties.primaryAction = UIAction { [weak self] _ in self?.showOptions() }
        return state
    }

    private func search() {
        searchTask?.cancel()
        updateTitle()
        if viewIfLoaded?.window != nil { rememberSearch() }
        searchTask = Task { [weak self, model] in
            await model.search()
            guard !Task.isCancelled, let self else { return }
            searchTask = nil
            collectionView.refreshControl?.endRefreshing()
            render()
            if let page = model.initialExtension { loadMore(page, automatic: true) }
        }
        render(searching: true)
    }

    private func loadMore(_ page: TripSearchViewModel.Page, automatic: Bool = false) {
        guard searchTask == nil, model.nextDate(for: page) != nil else { return }
        updateControls(loading: page)
        searchTask = Task { [weak self, model] in
            do {
                let previousCount = model.routeIDs.count
                try await model.loadMore(page)
                guard !Task.isCancelled, let self else { return }
                searchTask = nil
                render()
                if !automatic, model.routeIDs.count > previousCount { collectionView.flashScrollIndicators() }
            } catch {
                guard !Task.isCancelled, let self else { return }
                searchTask = nil
                updateControls()
                guard !automatic, viewIfLoaded?.window != nil, presentedViewController == nil else { return }
                let alert = UIAlertController(
                    title: String(localized: "Couldn’t load connections", bundle: .module),
                    message: error.localizedDescription, preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: String(localized: "Try again", bundle: .module), style: .default) { [weak self] _ in
                    self?.loadMore(page)
                })
                alert.addAction(UIAlertAction(title: String(localized: "Cancel", bundle: .module), style: .cancel))
                present(alert, animated: true)
            }
        }
    }

    private func updateControls(searching: Bool = false, loading: TripSearchViewModel.Page? = nil) {
        controls.apply(model, canGoEarlier: !searching && model.nextDate(for: .earlier) != nil,
                       canGoLater: !searching && model.nextDate(for: .later) != nil, loading: loading)
        view.setNeedsLayout()
    }

    private func render(searching: Bool = false) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        if navigationItem.navigationBarPalette == nil {
            snapshot.appendSections([.query])
            snapshot.appendItems([.options])
        }
        snapshot.appendSections([.results])
        if searching || model.routeIDs.isEmpty {
            snapshot.appendItems([.state])
        } else {
            snapshot.appendItems(model.routeIDs.map(Item.trip))
        }
        updateControls(searching: searching)
        TransitList.apply(snapshot, to: source, in: collectionView)
    }

    public override func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        if case .trip = source.itemIdentifier(for: indexPath) { return true }
        return false
    }

    public override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        switch source.itemIdentifier(for: indexPath) {
        case .trip(let id):
            guard let route = model.routes[id], let trip = model.cachedTrip(for: route) else { return }
            let detail = TripExperienceViewController(trip: trip, service: model.service)
            if #available(iOS 18, *), !UIAccessibility.isReduceMotionEnabled {
                detail.preferredTransition = .zoom { [weak self] _ in
                    guard let self, let index = source.indexPath(for: .trip(id)) else { return nil }
                    return self.collectionView.cellForItem(at: index)
                }
            }
            navigationController?.pushViewController(detail, animated: true)
        default: break
        }
    }

    private func showOptions() {
        let options = TripOptionsViewController(options: model.options) { [weak self] options in
            self?.model.options = options
            self?.search()
        }
        TransitList.present(options, from: self)
    }

    nonisolated deinit { searchTask?.cancel() }
}

#Preview("No trips") {
    let model = TripSearchViewModel(transitService: StaticTransitService(), origin: TransitStops.moers, destination: TransitStops.suggestions.last)
    return UINavigationController(rootViewController: TripSearchViewController(viewModel: model))
}
