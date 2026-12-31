import Core
import EFAAPI
import UIKit

public final class TripConfigurationViewController: UICollectionViewController {
    private nonisolated enum Section: Hashable {
        case plan, saved, departures(String?)
    }
    private nonisolated enum Item: Hashable {
        case planner, pinned, addStop, board(String)
    }

    private let model: TripSearchViewModel
    private let savedBoards: SavedDepartureBoards
    private var pinnedTrip: CachedEFATrip?
    private var source: UICollectionViewDiffableDataSource<Section, Item>!
    private let refresh = DepartureBoardRefresh()
    private var savedTask: Task<Void, Never>?
    private var needsBoardUpdate = false

    public convenience init() {
        self.init(viewModel: TripSearchViewModel())
    }

    public init(viewModel: TripSearchViewModel) {
        model = viewModel
        savedBoards = SavedDepartureBoards(service: viewModel.service)
        super.init(collectionViewLayout: TransitList.layout())
        navigationItem.title = String(localized: "Public Transport", bundle: .module)
        navigationItem.largeTitleDisplayMode = .always
        navigationItem.backButtonDisplayMode = .minimal
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.accessibilityIdentifier = "transit.planner"
        collectionView.backgroundColor = .systemGroupedBackground
        collectionView.selfSizingInvalidation = .enabledIncludingConstraints
        collectionView.collectionViewLayout = TransitList.layout(appearance: .insetGrouped, sectionGap: 14) { [weak self] index, configuration in
            configuration.showsSeparators = false
            guard let self, let section = source?.sectionIdentifier(for: index) else { return }
            switch section {
            case .plan: break
            case .saved: configuration.headerMode = .supplementary
            case .departures(let id):
                if id == savedBoards.boards.first?.stop.transitID { configuration.headerMode = .supplementary }
                configuration.trailingSwipeActionsConfigurationProvider = { [weak self] path in self?.swipeActions(at: path) }
            }
        }
        let refresh = UIRefreshControl()
        refresh.addAction(UIAction { [weak self] _ in self?.refreshBoard() }, for: .valueChanged)
        collectionView.refreshControl = refresh
        configureDataSource()
        render()
        NotificationCenter.default.addObserver(
            self, selector: #selector(resume), name: UIApplication.didBecomeActiveNotification, object: nil
        )
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        savedTask?.cancel()
        savedTask = Task { [weak self] in
            let trip = await SavedTrip.shared.read()
            guard let self, !Task.isCancelled else { return }
            pinnedTrip = trip
            render()
        }
        refreshBoard()
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UserActivity.current = TransportationUserActivity.configureTransportationOverview()
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        refresh.stop()
        savedTask?.cancel()
    }

    @objc private func resume() {
        if viewIfLoaded?.window != nil { refreshBoard() }
    }

    private func refreshBoard() {
        refresh.start(savedBoards.boards) { [weak self] finished in
            guard let self else { return }
            if finished { collectionView.refreshControl?.endRefreshing() }
            needsBoardUpdate = true
            renderBoardWhenIdle()
        }
    }

    private func renderBoardWhenIdle() {
        guard needsBoardUpdate, !collectionView.isDragging, !collectionView.isDecelerating else { return }
        render()
    }

    public override func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        renderBoardWhenIdle()
    }

    public override func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { renderBoardWhenIdle() }
    }

    private func configureDataSource() {
        let planner = UICollectionView.CellRegistration<TripPlannerCell, Item> { [weak self] cell, _, _ in
            guard let self else { return }
            cell.endpoints.select = { [weak self] in self?.chooseLocation($0) }
            cell.endpoints.onSwap = { [weak self, weak cell] in
                guard let self else { return }
                model.swapOriginDestination()
                cell?.apply(model)
                cell?.endpoints.animateSwap()
            }
            cell.onOptions = { [weak self] in self?.showOptions() }
            cell.onSearch = { [weak self] in self?.search() }
            cell.apply(model)
        }
        let boardCell = UICollectionView.CellRegistration<DepartureBoardCell, String> { [weak self] cell, _, id in
            guard let self, let board = savedBoards.board(for: id) else { return }
            cell.onOpen = { [weak self] in self?.showBoard(board) }
            cell.onRetry = { [weak self] in self?.refreshBoard() }
            cell.onSelect = { [weak self] row in
                let line = TransitLineViewController(departure: row, stop: board.stop, service: board.service)
                self?.navigationController?.pushViewController(line, animated: true)
            }
            cell.apply(board, menu: menu(for: board))
        }
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, item in
            self?.configure(cell, for: item)
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .planner: collection.dequeueConfiguredReusableCell(using: planner, for: indexPath, item: item)
            case .board(let id): collection.dequeueConfiguredReusableCell(using: boardCell, for: indexPath, item: id)
            default: collection.dequeueConfiguredReusableCell(using: row, for: indexPath, item: item)
            }
        }
        let header = UICollectionView.SupplementaryRegistration<TransitBoardHeaderCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] header, _, path in
            guard let self else { return }
            if source.sectionIdentifier(for: path.section) == .saved {
                header.apply(title: String(localized: "Pinned", bundle: .module))
            } else {
                header.apply(title: String(localized: "Departures", bundle: .module)) { [weak self] in self?.chooseLocation(.departuresBoard) }
            }
        }
        source.supplementaryViewProvider = { collection, _, path in
            collection.dequeueConfiguredReusableSupplementary(using: header, for: path)
        }
    }

    private func configure(_ cell: UICollectionViewListCell, for item: Item) {
        var content = UIListContentConfiguration.subtitleCell()
        content.textProperties.numberOfLines = 0
        content.secondaryTextProperties.numberOfLines = 0
        content.textProperties.font = .preferredFont(forTextStyle: .headline)
        content.imageProperties.tintColor = .secondaryLabel
        cell.accessibilityHint = nil
        cell.accessories = [.disclosureIndicator()]
        cell.accessibilityTraits = .button
        switch item {
        case .pinned:
            guard let trip = pinnedTrip else { return }
            content.image = UIImage(systemName: "pin.fill")
            content.imageProperties.tintColor = .systemOrange
            cell.accessibilityHint = String(localized: "Pinned trip", bundle: .module)
            content.text = "\(TransitName.display(trip.request.origin.name)) → \(TransitName.display(trip.request.destination.name))"
            if let route = trip.response.route {
                let summary = TripSummary(route: route)
                content.secondaryText = [summary.day, summary.times, summary.status].compactMap { $0 }.joined(separator: " · ")
            }
            cell.accessibilityIdentifier = "transit.pinned"
        case .addStop:
            content.image = UIImage(systemName: "bus")
            content.text = String(localized: "Add stop", bundle: .module)
            content.secondaryText = nil
            cell.accessibilityIdentifier = "transit.board.empty"
        default: break
        }
        cell.contentConfiguration = content
    }

    private func render() {
        needsBoardUpdate = false
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.plan])
        snapshot.appendItems([.planner])
        if pinnedTrip != nil {
            snapshot.appendSections([.saved])
            snapshot.appendItems([.pinned])
        }
        if savedBoards.boards.isEmpty {
            snapshot.appendSections([.departures(nil)])
            snapshot.appendItems([.addStop])
        }
        for board in savedBoards.boards {
            let id = board.stop.transitID
            snapshot.appendSections([.departures(id)])
            snapshot.appendItems([.board(id)])
        }
        TransitList.apply(snapshot, to: source, in: collectionView)
    }

    public override func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        switch source.itemIdentifier(for: indexPath) {
        case .pinned, .addStop: true
        default: false
        }
    }

    public override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        switch source.itemIdentifier(for: indexPath) {
        case .addStop: chooseLocation(.departuresBoard)
        case .pinned:
            guard let trip = pinnedTrip else { return }
            let detail = TripExperienceViewController(trip: trip, service: model.service, saved: true)
            navigationController?.pushViewController(detail, animated: true)
        default: break
        }
    }

    private func chooseLocation(_ mode: TransitLocationSearchMode, thenSearch: Bool = false) {
        let picker = TransitLocationSearchViewController(mode: mode, service: model.service) { [weak self] location in
            guard let self else { return }
            switch mode {
            case .departure: model.origin = location
            case .arrival: model.destination = location
            case .departuresBoard:
                savedBoards.add(location)
                UISelectionFeedbackGenerator().selectionChanged()
                refreshBoard()
            }
            render()
            if thenSearch { search() }
        }
        TransitList.present(picker, from: self)
    }

    private func showOptions() {
        let controller = TripOptionsViewController(options: model.options) { [weak self] options in
            self?.model.options = options
            self?.render()
        }
        TransitList.present(controller, from: self)
    }

    private func search() {
        if model.origin == nil { return chooseLocation(.departure, thenSearch: true) }
        if model.destination == nil { return chooseLocation(.arrival, thenSearch: true) }
        guard model.canSearch else {
            let alert = UIAlertController(title: String(localized: "Choose a different destination", bundle: .module), message: nil, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: String(localized: "OK", bundle: .module), style: .default))
            present(alert, animated: true)
            return
        }
        navigationController?.pushViewController(TripSearchViewController(viewModel: model), animated: true)
    }

    nonisolated deinit {
        savedTask?.cancel()
    }
}

private extension TripConfigurationViewController {
    func showBoard(_ board: StopDepartureViewModel) {
        let detail = TransitBoardViewController(board: board, savedBoards: savedBoards)
        navigationController?.pushViewController(detail, animated: true)
    }

    func swipeActions(at indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard case .board(let id) = source.itemIdentifier(for: indexPath), let board = savedBoards.board(for: id) else { return nil }
        let action = UIContextualAction(style: .destructive, title: String(localized: "Remove stop", bundle: .module)) { [weak self] _, _, done in
            self?.remove(board)
            done(true)
        }
        action.image = UIImage(systemName: "trash")
        let config = UISwipeActionsConfiguration(actions: [action])
        config.performsFirstActionWithFullSwipe = false
        return config
    }

    func menu(for board: StopDepartureViewModel) -> UIMenu {
        let filter = UIAction(title: String(localized: "Filter lines", bundle: .module), image: UIImage(systemName: "line.3.horizontal.decrease")) { [weak self] _ in
            guard let self else { return }
            DepartureLineFilterViewController.show(for: board, in: self) { [weak self] lines in
                self?.savedBoards.setLines(lines, for: board)
                self?.render()
                self?.refreshBoard()
            }
        }
        filter.accessibilityIdentifier = "transit.board.filter"
        filter.subtitle = board.filterDescription
        if board.availableLines.isEmpty { filter.attributes = .disabled }
        let origin = UIAction(title: String(localized: "Use as starting point", bundle: .module), image: UIImage(systemName: "circle.circle")) { [weak self] _ in
            self?.setEndpoint(board, asOrigin: true)
        }
        let destination = UIAction(title: String(localized: "Use as destination", bundle: .module), image: UIImage(systemName: "mappin")) { [weak self] _ in
            self?.setEndpoint(board, asOrigin: false)
        }
        let delete = UIAction(title: String(localized: "Remove stop", bundle: .module), image: UIImage(systemName: "trash"),
                              attributes: .destructive) { [weak self] _ in self?.remove(board) }
        delete.accessibilityIdentifier = "transit.board.remove"
        return UIMenu(children: [filter, UIMenu(options: .displayInline, children: [origin, destination]), delete])
    }

    func setEndpoint(_ board: StopDepartureViewModel, asOrigin: Bool) {
        let other = asOrigin ? model.destination : model.origin
        if other?.transitID == board.stop.transitID {
            model.swapOriginDestination()
        } else if asOrigin {
            model.origin = board.stop
        } else {
            model.destination = board.stop
        }
        render()
        collectionView.setContentOffset(CGPoint(x: collectionView.contentOffset.x, y: -collectionView.adjustedContentInset.top),
                                        animated: !UIAccessibility.isReduceMotionEnabled)
    }

    func remove(_ board: StopDepartureViewModel) {
        savedBoards.remove(board)
        render()
        refreshBoard()
    }
}

#Preview("Public Transport") {
    let model = TripSearchViewModel(transitService: StaticTransitService(), origin: TransitStops.moers)
    let navigation = UINavigationController(rootViewController: TripConfigurationViewController(viewModel: model))
    navigation.navigationBar.prefersLargeTitles = true
    return navigation
}
