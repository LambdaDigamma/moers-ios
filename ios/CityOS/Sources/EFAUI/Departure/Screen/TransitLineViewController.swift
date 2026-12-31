import EFAAPI
import UIKit

final class TransitLineViewController: UICollectionViewController {
    private nonisolated enum Section: Hashable { case overview, stops }
    private nonisolated enum Item: Hashable {
        case departure, state, stop(String), call(Int)
    }

    private let model = InTrainMapViewModel()
    private let departure: DepartureRow
    private let stop: TransitLocation
    private var map: TransitMapContent?
    private var mapHeader: TransitMapHeader?
    private var source: UICollectionViewDiffableDataSource<Section, Item>!
    private var stops: [String: RouteStationAnnotation] = [:]
    private var calls: [ITDPoint] = []
    private var task: Task<Void, Never>?

    init(departure: DepartureRow, stop: TransitLocation, service: TransitService) {
        self.departure = departure
        self.stop = stop
        super.init(collectionViewLayout: TransitList.layout { _, list in list.showsSeparators = false })
        model.transitService = service
        navigationItem.title = String(localized: "Line \(departure.line)", bundle: .module)
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.backgroundColor = .systemBackground
        collectionView.accessibilityIdentifier = "transit.line"
        collectionView.allowsSelection = false
        let heading = UICollectionView.CellRegistration<TransitHeadingCell, Item> { [weak self] cell, _, _ in
            guard let self else { return }
            cell.apply(departure: departure, calls: calls, stop: stop.displayName, showsFullLine: calls.isEmpty && mapHeader != nil)
        }
        let stopCell = UICollectionView.CellRegistration<TransitStopCell, String> { [weak self] cell, _, id in
            guard let self, let station = stops[id], let map else { return }
            let position: TransitStopCell.Position = map.stops.first === station ? .start : (map.stops.last === station ? .end : .middle)
            let current = map.focus === station
            let detail = current ? String(localized: "Selected stop", bundle: .module) : nil
            cell.accessibilityIdentifier = "transit.line.stop.\(station.stopID ?? 0)"
            cell.apply(name: station.title ?? "", position: position, color: departure.type.routeColor, emphasized: current, detail: detail)
        }
        let call = UICollectionView.CellRegistration<TransitStopCell, Int> { [weak self] cell, _, index in
            self?.configureCall(cell, at: index)
        }
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, _ in
            guard let self else { return }
            if task != nil {
                cell.contentConfiguration = UIContentUnavailableConfiguration.loading()
            } else {
                cell.contentConfiguration = TransitList.unavailable(String(localized: "Line map unavailable", bundle: .module), symbol: "map") { [weak self] in
                    self?.loadLine()
                }
            }
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .departure: collection.dequeueConfiguredReusableCell(using: heading, for: indexPath, item: item)
            case .stop(let id): collection.dequeueConfiguredReusableCell(using: stopCell, for: indexPath, item: id)
            case .call(let index): collection.dequeueConfiguredReusableCell(using: call, for: indexPath, item: index)
            default: collection.dequeueConfiguredReusableCell(using: row, for: indexPath, item: item)
            }
        }
        loadLine()
    }

    private func configureCall(_ cell: TransitStopCell, at index: Int) {
        let point = calls[index]
        let boarding = index == 0
        let last = index == calls.count - 1
        let platform = boarding ? departure.platform : TransitFormat.platform(point.platformName, type: departure.type)
        let endsHere = !boarding && !point.isArrivalCancelled && point.isDepartureCancelled
        let detail = endsHere ? String(localized: "Service ends here", bundle: .module) : (boarding || last ? platform : nil)
        cell.apply(
            name: TransitName.display(point.name), position: boarding ? .start : (last ? .end : .middle),
            color: departure.type.routeColor, emphasized: boarding || last || endsHere, detail: detail,
            expected: boarding ? departure.expected : point.estimatedArrival,
            scheduled: boarding ? departure.id.scheduled : point.scheduled,
            cancelled: boarding ? point.isDepartureCancelled : point.isArrivalCancelled, platformChanged: endsHere || (boarding && departure.platformChanged)
        )
        cell.accessibilityIdentifier = "transit.call.\(point.stopID)"
    }

    private func loadLine() {
        task?.cancel()
        task = Task { [weak self, model, departure, stop] in
            let points = await model.load(departure: departure, station: stop.stationID)
            guard !Task.isCancelled, let self else { return }
            calls = points.count > 1 ? points : []
            task = nil
            let content = TransitMapContent(paths: model.polyline.value ?? [], stops: model.points.value ?? [],
                                            type: departure.type, selectedStop: calls.isEmpty ? stop.stationID : nil)
            map = content
            if content.hasContent { mapHeader = TransitMapHeader(content: content, in: self) }
            render()
        }
        render()
    }

    private func render() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.overview])
        if mapHeader == nil { snapshot.appendItems([.state]) }
        snapshot.appendItems([.departure])
        if !calls.isEmpty {
            snapshot.appendSections([.stops])
            snapshot.appendItems(calls.indices.map(Item.call))
        } else if let map, !map.stops.isEmpty {
            snapshot.appendSections([.stops])
            var occurrences: [Int: Int] = [:]
            for station in map.stops {
                let key = station.stopID ?? 0
                occurrences[key, default: 0] += 1
                let id = "\(key)-\(occurrences[key, default: 0])"
                stops[id] = station
                snapshot.appendItems([.stop(id)])
            }
        }
        let previous = Set(source.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter(previous.contains))
        source.apply(snapshot, animatingDifferences: false)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        mapHeader?.resize(in: collectionView)
    }

    override func scrollViewDidScroll(_ scrollView: UIScrollView) {
        mapHeader?.follow(scrollView)
    }

    nonisolated deinit { task?.cancel() }
}
