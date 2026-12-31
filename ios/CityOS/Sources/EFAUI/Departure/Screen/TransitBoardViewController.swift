import EFAAPI
import UIKit

final class TransitBoardViewController: UICollectionViewController {
    private nonisolated enum Item: Hashable { case status, departure(DepartureRow.ID) }

    private let board: StopDepartureViewModel
    private let savedBoards: SavedDepartureBoards
    private let refresh = DepartureBoardRefresh()
    private var source: UICollectionViewDiffableDataSource<Int, Item>!
    private var pendingRefresh = false

    init(board: StopDepartureViewModel, savedBoards: SavedDepartureBoards) {
        self.board = board
        self.savedBoards = savedBoards
        super.init(collectionViewLayout: TransitList.layout { _, list in
            list.separatorConfiguration.topSeparatorVisibility = .hidden
            list.separatorConfiguration.bottomSeparatorInsets = .init(top: 0, leading: 20, bottom: 0, trailing: 20)
        })
        title = board.stop.displayName
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.backButtonDisplayMode = .minimal
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.accessibilityIdentifier = "transit.board"
        collectionView.backgroundColor = .systemBackground
        let control = UIRefreshControl()
        control.addAction(UIAction { [weak self] _ in self?.reload() }, for: .valueChanged)
        collectionView.refreshControl = control
        let filter = UIBarButtonItem(primaryAction: UIAction { [weak self] _ in self?.editLines() })
        filter.accessibilityIdentifier = "transit.board.filter"
        filter.accessibilityLabel = String(localized: "Filter lines", bundle: .module)
        navigationItem.rightBarButtonItem = filter
        let row = UICollectionView.CellRegistration<TransitDepartureCell, DepartureRow.ID> { [weak self] cell, _, id in
            guard let self, let value = board.departures[id] else { return }
            cell.apply(value, stale: board.failed)
        }
        let status = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, _ in
            cell.accessibilityIdentifier = "transit.board.status"
            cell.contentConfiguration = self?.notice()
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .status: collection.dequeueConfiguredReusableCell(using: status, for: indexPath, item: item)
            case .departure(let id): collection.dequeueConfiguredReusableCell(using: row, for: indexPath, item: id)
            }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(resume), name: UIApplication.didBecomeActiveNotification, object: nil)
        render()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        refresh.stop()
    }

    @objc private func resume() {
        if viewIfLoaded?.window != nil { reload() }
    }

    private func reload() {
        refresh.start([board]) { [weak self] _ in
            guard let self else { return }
            collectionView.refreshControl?.endRefreshing()
            pendingRefresh = true
            if !collectionView.isDragging && !collectionView.isDecelerating { render() }
        }
    }

    override func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        if pendingRefresh { render() }
    }

    override func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate && pendingRefresh { render() }
    }

    private func notice() -> UIContentUnavailableConfiguration {
        if board.failed {
            let when = board.updatedAt.map { String(localized: "Updated at \(TransitFormat.time($0))", bundle: .module) }
            return TransitList.unavailable(String(localized: "Couldn’t update departures", bundle: .module),
                                           symbol: "wifi.exclamationmark", detail: when) { [weak self] in self?.reload() }
        }
        guard board.updatedAt != nil else { return .loading() }
        var state = TransitList.unavailable(String(localized: "No upcoming departures", bundle: .module), symbol: "bus")
        if !board.lineFilter.isEmpty {
            state.button.title = String(localized: "All lines", bundle: .module)
            state.buttonProperties.primaryAction = UIAction { [weak self] _ in self?.setLines([]) }
        }
        return state
    }

    private func render() {
        pendingRefresh = false
        let filter = board.filterDescription
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: filter == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
        navigationItem.rightBarButtonItem?.accessibilityValue = filter
        navigationItem.rightBarButtonItem?.isEnabled = !board.availableLines.isEmpty
        if #available(iOS 26, *) {
            navigationItem.subtitle = filter ?? board.updatedAt.map { String(localized: "Updated at \(TransitFormat.time($0))", bundle: .module) }
        }
        let ids = board.visibleIDs
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        if board.failed || ids.isEmpty { snapshot.appendItems([.status]) }
        snapshot.appendItems(ids.map(Item.departure))
        TransitList.apply(snapshot, to: source, in: collectionView)
    }

    private func editLines() {
        DepartureLineFilterViewController.show(for: board, in: self) { [weak self] in self?.setLines($0) }
    }

    private func setLines(_ lines: Set<String>) {
        savedBoards.setLines(lines, for: board)
        render()
        reload()
    }

    override func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        guard case .departure(let id) = source.itemIdentifier(for: indexPath) else { return false }
        return !id.line.isEmpty
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard case .departure(let id) = source.itemIdentifier(for: indexPath), let row = board.departures[id], !id.line.isEmpty else { return }
        let line = TransitLineViewController(departure: row, stop: board.stop, service: board.service)
        navigationController?.pushViewController(line, animated: true)
    }

    nonisolated deinit {}
}

#Preview("All departures") {
    let saved = SavedDepartureBoards(service: StaticTransitService())
    let board = StopDepartureViewModel(service: StaticTransitService())
    return UINavigationController(rootViewController: TransitBoardViewController(board: board, savedBoards: saved))
}
