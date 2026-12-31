import EFAAPI
import FactoryKit
import UIKit

public final class TripExperienceViewController: UICollectionViewController {
    private nonisolated enum Section: Hashable {
        case overview, transfer(String), leg(String)
    }
    private nonisolated enum Item: Hashable {
        case summary, legacy
        case line(String), start(String), stops(String), end(String), transfer(String)
        case intermediate(String, Int)
    }

    private let service: TransitService
    private let fromSaved: Bool
    private var trip: CachedEFATrip?
    private var legs: [String: TransitLeg] = [:]
    private var order: [String] = []
    private var mapHeader: TransitMapHeader?
    private var source: UICollectionViewDiffableDataSource<Section, Item>!
    private var pinTask: Task<Void, Never>?
    private var pinned: CachedEFATrip?
    private let pinButton = UIBarButtonItem()
    private let shareButton = UIBarButtonItem(systemItem: .action)

    public var onCancel: (() -> Void)?

    public convenience init() {
        self.init(trip: nil, service: Container.shared.transitService(), saved: true)
    }

    init(trip: CachedEFATrip?, service: TransitService, saved: Bool = false) {
        self.trip = trip
        self.service = service
        self.fromSaved = saved
        super.init(collectionViewLayout: TransitList.layout())
        navigationItem.title = saved ? String(localized: "Pinned trip", bundle: .module) : String(localized: "Trip details", bundle: .module)
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.collectionViewLayout = journeyLayout()
        collectionView.backgroundColor = .systemGroupedBackground
        collectionView.accessibilityIdentifier = "transit.details"
        configureDataSource()
        pinButton.accessibilityIdentifier = "transit.pin"
        pinButton.primaryAction = UIAction { [weak self] _ in self?.togglePin() }
        shareButton.primaryAction = UIAction { [weak self] _ in self?.share() }
        shareButton.accessibilityIdentifier = "transit.share"
        if trip != nil { prepareTrip() }
        pinTask = Task { [weak self] in
            let current = await SavedTrip.shared.read()
            guard let self, !Task.isCancelled else { return }
            pinned = current
            if trip == nil {
                trip = current
                prepareTrip()
            }
            updateActions()
        }
    }

    private func journeyLayout() -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { [weak self] index, environment in
            let current = self?.source?.sectionIdentifier(for: index)
            var list = UICollectionLayoutListConfiguration(appearance: current == .overview ? .plain : .insetGrouped)
            list.showsSeparators = false
            list.backgroundColor = .clear
            let section = NSCollectionLayoutSection.list(using: list, layoutEnvironment: environment)
            section.contentInsetsReference = environment.traitCollection.horizontalSizeClass == .regular ? .readableContent : .safeArea
            section.contentInsets.top = 0
            section.contentInsets.bottom = 0
            if current != .overview {
                section.contentInsets.leading = 16
                section.contentInsets.trailing = 16
            }
            if case .leg = current, index > 0, case .leg = self?.source?.sectionIdentifier(for: index - 1) {
                section.contentInsets.top = 10
            }
            return section
        }
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        mapHeader?.resize(in: collectionView)
    }

    public override func scrollViewDidScroll(_ scrollView: UIScrollView) {
        mapHeader?.follow(scrollView)
    }

    private func prepareTrip() {
        guard let trip else {
            contentUnavailableConfiguration = TransitList.unavailable(String(localized: "No pinned trip", bundle: .module), symbol: "pin.slash")
            return
        }
        if let route = trip.response.route {
            let content = TransitMapContent(route: route)
            if content.hasContent { mapHeader = TransitMapHeader(content: content, in: self) }
            for leg in TransitLeg.grouped(route.partialRouteList.partialRoutes) {
                var key = leg.value.bookingCode
                if legs[key] != nil { key = "\(key)-\(order.count)" }
                legs[key] = leg
                order.append(key)
            }
        }
        render()
    }

    private func configureDataSource() {
        let summary = UICollectionView.CellRegistration<TransitHeadingCell, Item> { [weak self] cell, _, _ in
            cell.backgroundConfiguration = .clear()
            if let self, let trip { cell.apply(trip: trip, saved: fromSaved) }
        }
        let line = UICollectionView.CellRegistration<TransitLegCell, String> { [weak self] cell, _, id in
            if let leg = self?.legs[id] { cell.apply(leg) }
        }
        let stops = UICollectionView.CellRegistration<TransitStopsCell, String> { [weak self] cell, _, id in
            if let leg = self?.legs[id] { cell.apply(leg) }
        }
        let point = UICollectionView.CellRegistration<TransitStopCell, Item> { [weak self] cell, _, item in
            self?.configureStop(cell, for: item)
        }
        let transfer = UICollectionView.CellRegistration<TransitTransferCell, String> { [weak self] cell, _, id in
            if let value = self?.legs[id]?.transfer { cell.apply(value) }
        }
        let label = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, item in
            self?.configureText(cell, for: item)
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .summary: collection.dequeueConfiguredReusableCell(using: summary, for: indexPath, item: item)
            case .transfer(let id): collection.dequeueConfiguredReusableCell(using: transfer, for: indexPath, item: id)
            case .line(let id): collection.dequeueConfiguredReusableCell(using: line, for: indexPath, item: id)
            case .stops(let id): collection.dequeueConfiguredReusableCell(using: stops, for: indexPath, item: id)
            case .start, .end, .intermediate: collection.dequeueConfiguredReusableCell(using: point, for: indexPath, item: item)
            default: collection.dequeueConfiguredReusableCell(using: label, for: indexPath, item: item)
            }
        }
    }

    private func showTravelInformation(for id: String) {
        guard let leg = legs[id], !leg.messages.isEmpty else { return }
        let details = TransitInformationViewController(line: leg.value.lineName, messages: leg.messages)
        let navigation = UINavigationController(rootViewController: details)
        navigation.modalPresentationStyle = .formSheet
        navigation.sheetPresentationController?.detents = [.medium(), .large()]
        navigation.sheetPresentationController?.prefersGrabberVisible = true
        present(navigation, animated: true)
    }

    private func render() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.overview])
        snapshot.appendItems([.summary])
        if order.isEmpty { snapshot.appendItems([.legacy]) }
        for id in order {
            guard let state = legs[id] else { continue }
            if state.transfer != nil {
                snapshot.appendSections([.transfer(id)])
                snapshot.appendItems([.transfer(id)])
            }
            snapshot.appendSections([.leg(id)])
            snapshot.appendItems([.line(id), .start(id)])
            if state.hasStopsControl { snapshot.appendItems([.stops(id)]) }
            snapshot.appendItems([.end(id)])
        }
        source.apply(snapshot, animatingDifferences: false)
    }

    private func toggleStops(for id: String) {
        guard let state = legs[id], state.canExpand else { return }
        state.toggleStops(service: service) { [weak self] in self?.updateStops(for: id) }
    }

    private func updateStops(for id: String) {
        guard let leg = legs[id] else { return }
        let parent = Item.stops(id)
        let animated = !UIAccessibility.isReduceMotionEnabled
        if let path = source.indexPath(for: parent), let cell = collectionView.cellForItem(at: path) as? TransitStopsCell {
            cell.updateDisclosure(leg, animated: animated)
        }
        // Keep the summary, map and all other rides out of the expansion animation.
        guard let points = leg.stops.value, !points.isEmpty else { return }
        let section = Section.leg(id)
        var snapshot = source.snapshot(for: section)
        if !snapshot.contains(.intermediate(id, 0)) {
            snapshot.append(points.indices.map { .intermediate(id, $0) }, to: parent)
        }
        if leg.expanded {
            snapshot.expand([parent])
        } else {
            snapshot.collapse([parent])
        }
        source.apply(snapshot, to: section, animatingDifferences: animated)
    }

    private func configureText(_ cell: UICollectionViewListCell, for item: Item) {
        var content = UIListContentConfiguration.cell()
        content.textProperties.numberOfLines = 0
        cell.accessibilityTraits = .staticText
        switch item {
        case .legacy:
            content.text = String(localized: "Search this route again", bundle: .module)
            content.image = UIImage(systemName: "arrow.clockwise")
            cell.accessibilityTraits = .button
        default: break
        }
        cell.contentConfiguration = content
    }

    private func configureStop(_ cell: TransitStopCell, for item: Item) {
        cell.accessories = []
        cell.indentationWidth = 0
        cell.accessibilityIdentifier = nil
        cell.accessibilityTraits = .staticText
        switch item {
        case .start(let id), .end(let id):
            guard let state = legs[id] else { return }
            let leg = state.value
            guard let point = item == .start(id) ? leg.startPoint : leg.endPoint else { return }
            let type = leg.meansOfTransport.motType
            let platform = type == nil ? nil : TransitFormat.platform(point.platformName, type: type)
            let changed = platform != nil && point.plannedPlatformName?.isEmpty == false && point.plannedPlatformName != point.platformName
            let short = TransitFormat.shortPlatform(point.platformName, type: type)
            let detail = platform.map { changed ? String(localized: "Now \($0)", bundle: .module) : $0 }
            let compact = short.map { changed ? String(localized: "Now \($0)", bundle: .module) : $0 }
            let name = TransitName.display(point.name)
            cell.apply(name: name, position: item == .start(id) ? .start : .end, color: type?.routeColor ?? .systemGray,
                       emphasized: true, detail: detail, compactPlatform: compact, expected: point.expected, scheduled: point.scheduled,
                       cancelled: leg.isCancelled, platformChanged: changed)
        case .intermediate(let id, let index):
            guard let state = legs[id], let point = state.stops.value?[index] else { return }
            cell.apply(name: TransitName.display(point.name), position: .middle, color: state.value.meansOfTransport.motType?.routeColor ?? .systemGray,
                       emphasized: false, expected: point.estimatedArrival, scheduled: point.scheduled, cancelled: point.isArrivalCancelled)
            cell.accessibilityIdentifier = "transit.intermediate.stop"
        default: break
        }
    }

    public override func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        switch source.itemIdentifier(for: indexPath) {
        case .legacy: true
        case .line(let id): legs[id]?.messages.isEmpty == false
        case .stops(let id): legs[id]?.canExpand == true
        default: false
        }
    }

    public override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        switch source.itemIdentifier(for: indexPath) {
        case .line(let id): showTravelInformation(for: id)
        case .stops(let id): toggleStops(for: id)
        case .legacy:
            guard let request = trip?.request else { return }
            let model = TripSearchViewModel(activity: .init(origin: request.origin.name, destination: request.destination.name,
                                                             originID: request.origin.id, destinationID: request.destination.id))
            navigationController?.pushViewController(TripSearchViewController(viewModel: model), animated: true)
        default: break
        }
    }

    nonisolated deinit { pinTask?.cancel() }
}

private extension TripExperienceViewController {
    var isPinned: Bool {
        guard let pinned, let trip else { return false }
        if let route = trip.response.route, let current = pinned.response.route {
            return TripIdentifier(current) == TripIdentifier(route)
        }
        return fromSaved
    }

    func updateActions() {
        guard let trip else { return }
        pinButton.image = UIImage(systemName: isPinned ? "pin.fill" : "pin")
        pinButton.accessibilityLabel = isPinned ? String(localized: "Unpin trip", bundle: .module) : String(localized: "Pin trip", bundle: .module)
        pinButton.isEnabled = true
        navigationItem.rightBarButtonItems = trip.response.route == nil ? [pinButton] : [pinButton, shareButton]
    }

    func togglePin() {
        if pinned != nil && !isPinned {
            let alert = UIAlertController(title: String(localized: "Replace pinned trip?", bundle: .module), message: nil, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: String(localized: "Cancel", bundle: .module), style: .cancel))
            alert.addAction(UIAlertAction(title: String(localized: "Replace", bundle: .module), style: .default) { [weak self] _ in
                self?.save(self?.trip)
            })
            present(alert, animated: true)
        } else {
            save(isPinned ? nil : trip)
        }
    }

    func save(_ value: CachedEFATrip?) {
        pinButton.isEnabled = false
        pinTask = Task { [weak self] in
            do {
                try await SavedTrip.shared.update(value)
                guard let self, !Task.isCancelled else { return }
                pinned = value
                updateActions()
                UISelectionFeedbackGenerator().selectionChanged()
                if !UIAccessibility.isReduceMotionEnabled { pinButton.addSymbolEffect(.bounce) }
                if value == nil && fromSaved {
                    if let onCancel { onCancel() } else { navigationController?.popViewController(animated: true) }
                }
            } catch {
                guard let self else { return }
                pinButton.isEnabled = true
                let alert = UIAlertController(title: String(localized: "Couldn’t save changes", bundle: .module), message: nil, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: String(localized: "OK", bundle: .module), style: .default))
                present(alert, animated: true)
            }
        }
    }

    func share() {
        guard let trip, let route = trip.response.route else { return }
        let summary = TripSummary(route: route)
        var lines = ["\(trip.request.origin.name) → \(trip.request.destination.name)", [route.targetStartDate.map(TransitFormat.day), summary.times, summary.status]
            .compactMap { $0 }.joined(separator: " · ")]
        for leg in route.partialRouteList.partialRoutes {
            let mode = leg.meansOfTransport.motType
            let name = mode == nil ? String(localized: "Walk", bundle: .module) : leg.lineName
            let platform = mode == nil ? nil : TransitFormat.platform(leg.startPoint?.platformName, type: mode)
            let start = [TransitFormat.time(leg.startPoint?.expected), leg.startPoint?.name, platform].compactMap { $0 }.joined(separator: " · ")
            let end = [TransitFormat.time(leg.endPoint?.expected), leg.endPoint?.name].compactMap { $0 }.joined(separator: " · ")
            lines.append("\(name)   \(start) → \(end)")
        }
        let controller = UIActivityViewController(activityItems: [lines.joined(separator: "\n")], applicationActivities: nil)
        controller.popoverPresentationController?.sourceItem = shareButton
        present(controller, animated: true)
    }
}
