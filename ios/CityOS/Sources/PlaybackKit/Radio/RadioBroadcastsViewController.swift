#if os(iOS)
import Combine
import Core
import SafariServices
import UIKit

public final class RadioBroadcastsViewController: UICollectionViewController, UISearchResultsUpdating {
    private nonisolated enum Section: Hashable {
        case station, schedule, archive
    }

    private nonisolated enum Item: Hashable {
        case station, programme(Int), more, scheduleStatus, episode(String), archiveStatus, archiveLink
    }

    private let schedule: BroadcastListViewModel
    private let player: RadioPlayer
    private let loadArchive: () async throws -> [RadioEpisode]
    private let search = UISearchController(searchResultsController: nil)
    private var source: UICollectionViewDiffableDataSource<Section, Item>!
    private var episodes: [RadioEpisode] = []
    private var results: [RadioEpisode] = []
    private var archiveLoading = true
    private var archiveFailed = false
    private var expanded = false
    private var archiveTask: Task<Void, Never>?
    private var clockTask: Task<Void, Never>?
    private var playerSubscription: AnyCancellable?

    public convenience init() {
        self.init(service: RadioService.shared, player: .shared, loadArchive: NRWisionArchive.load)
    }

    init(service: RadioServiceProtocol, player: RadioPlayer, loadArchive: @escaping () async throws -> [RadioEpisode]) {
        self.schedule = BroadcastListViewModel(service: service)
        self.player = player
        self.loadArchive = loadArchive
        super.init(collectionViewLayout: UICollectionViewCompositionalLayout.list(using: .init(appearance: .insetGrouped)))
        title = AppStrings.Buergerfunk.title
        navigationItem.largeTitleDisplayMode = .always
        navigationItem.backButtonDisplayMode = .minimal
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.accessibilityIdentifier = "radio.list"
        collectionView.backgroundColor = .systemGroupedBackground
        collectionView.keyboardDismissMode = .onDrag
        collectionView.collectionViewLayout = UICollectionViewCompositionalLayout { [weak self] index, environment in
            var list = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            let section = self?.source?.sectionIdentifier(for: index)
            list.headerMode = section == .station ? .none : .supplementary
            list.showsSeparators = section != .station
            let group = NSCollectionLayoutSection.list(using: list, layoutEnvironment: environment)
            group.contentInsetsReference = .readableContent
            return group
        }
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = String(localized: "Search NRWision", bundle: .module)
        navigationItem.searchController = search
        updateSearchPlacement()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (controller: RadioBroadcastsViewController, _) in
            controller.updateSearchPlacement()
        }
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true
        let info = UIBarButtonItem(image: UIImage(systemName: "info.circle"), primaryAction: UIAction { [weak self] _ in
            self?.open(.live)
        })
        info.accessibilityLabel = String(localized: "About community radio", bundle: .module)
        info.accessibilityIdentifier = "radio.info"
        navigationItem.rightBarButtonItem = info
        let refresh = UIRefreshControl()
        refresh.addAction(UIAction { [weak self] _ in self?.reload() }, for: .valueChanged)
        collectionView.refreshControl = refresh
        configureDataSource()
        schedule.onChange = { [weak self] in
            self?.render()
            self?.scheduleTimeChange()
        }
        playerSubscription = player.$playback.receive(on: DispatchQueue.main).sink { [weak self] _ in self?.refreshPlayback() }
        NotificationCenter.default.addObserver(self, selector: #selector(resume), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(resume), name: UIApplication.significantTimeChangeNotification, object: nil)
        reload()
    }

    private func updateSearchPlacement() {
        if #available(iOS 26, *), traitCollection.preferredContentSizeCategory.isAccessibilityCategory {
            navigationItem.preferredSearchBarPlacement = .integratedButton
        } else {
            navigationItem.preferredSearchBarPlacement = .stacked
        }
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        schedule.updateTime()
    }

    @objc private func resume() {
        schedule.updateTime()
        if viewIfLoaded?.window != nil && !schedule.isLoading { schedule.load() }
    }

    private func scheduleTimeChange() {
        clockTask?.cancel()
        guard let change = schedule.nextChange else { return }
        clockTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, change.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            self?.schedule.updateTime()
        }
    }

    private func reload() {
        reloadArchive()
        schedule.load()
    }

    private func reloadArchive() {
        archiveTask?.cancel()
        archiveLoading = true
        archiveFailed = false
        render()
        archiveTask = Task { [weak self, loadArchive] in
            do {
                let items = try await loadArchive()
                guard let self, !Task.isCancelled else { return }
                episodes = items
            } catch {
                guard !Task.isCancelled else { return }
                self?.archiveFailed = true
            }
            self?.archiveLoading = false
            self?.render()
        }
    }

    public func updateSearchResults(for searchController: UISearchController) {
        guard source != nil else { return }
        render()
    }

    private var query: String { search.searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }

    private func render() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        let text = query
        if text.isEmpty {
            snapshot.appendSections([.station, .schedule])
            snapshot.appendItems([.station], toSection: .station)
            var programme = [schedule.currentBroadcast].compactMap { $0 } + schedule.upcomingBroadcasts
            let more = !expanded && programme.count > 2
            if more { programme = Array(programme.prefix(2)) }
            snapshot.appendItems(programme.map { .programme($0.id) }, toSection: .schedule)
            if more { snapshot.appendItems([.more], toSection: .schedule) }
            if programme.isEmpty || schedule.loadFailed { snapshot.appendItems([.scheduleStatus], toSection: .schedule) }
        }
        snapshot.appendSections([.archive])
        results = text.isEmpty ? episodes : episodes.filter { $0.matches(text) }
        if archiveFailed || results.isEmpty { snapshot.appendItems([.archiveStatus]) }
        snapshot.appendItems(results.map { .episode($0.id) })
        if text.isEmpty || results.isEmpty { snapshot.appendItems([.archiveLink]) }
        snapshot.reconfigureItems(visibleItems.filter { snapshot.indexOfItem($0) != nil })
        source.apply(snapshot, animatingDifferences: false)
        if !archiveLoading && !schedule.isLoading { collectionView.refreshControl?.endRefreshing() }
    }

    private var visibleItems: [Item] {
        collectionView.indexPathsForVisibleItems.compactMap { source.itemIdentifier(for: $0) }
    }

    private func refreshPlayback() {
        var snapshot = source.snapshot()
        snapshot.reconfigureItems(visibleItems.filter {
            switch $0 {
            case .station, .episode: true
            default: false
            }
        })
        source.apply(snapshot, animatingDifferences: false)
    }

    private func configureDataSource() {
        let station = UICollectionView.CellRegistration<RadioStationCell, Item> { [weak self] cell, _, _ in
            cell.configure(current: self?.schedule.currentBroadcast, status: self?.player.status(for: .live))
        }
        let row = UICollectionView.CellRegistration<RadioShowCell, Item> { [weak self] cell, _, item in
            guard let self else { return }
            switch item {
            case .programme(let id):
                if let show = broadcast(id) { cell.configure(show) }
            case .episode(let id):
                guard let track = recording(id), case .episode(let episode, _) = track else { return }
                cell.configure(episode, status: player.status(for: track)) { [weak self] in
                    self?.player.toggle(track)
                }
            default: break
            }
        }
        let message = UICollectionView.CellRegistration<UICollectionViewListCell, Item> { [weak self] cell, _, item in
            self?.configureMessage(cell, item: item)
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { collection, path, item in
            switch item {
            case .station: collection.dequeueConfiguredReusableCell(using: station, for: path, item: item)
            case .programme, .episode: collection.dequeueConfiguredReusableCell(using: row, for: path, item: item)
            default: collection.dequeueConfiguredReusableCell(using: message, for: path, item: item)
            }
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] cell, _, path in
            var content = UIListContentConfiguration.prominentInsetGroupedHeader()
            content.text = self?.source.sectionIdentifier(for: path.section) == .archive
                ? String(localized: "NRWision archive", bundle: .module)
                : String(localized: "Programme", bundle: .module)
            content.textProperties.numberOfLines = 0
            cell.contentConfiguration = content
            cell.accessibilityTraits.insert(.header)
        }
        source.supplementaryViewProvider = { collection, _, path in
            collection.dequeueConfiguredReusableSupplementary(using: header, for: path)
        }
    }

    private func configureMessage(_ cell: UICollectionViewListCell, item: Item) {
        var content = UIListContentConfiguration.cell()
        content.textProperties.numberOfLines = 0
        let loading = (item == .archiveStatus && archiveLoading) || (item == .scheduleStatus && schedule.isLoading)
        let retry = (item == .archiveStatus && archiveFailed) || (item == .scheduleStatus && schedule.loadFailed)
        cell.accessories = []
        if loading {
            let indicator = UIActivityIndicatorView(style: .medium)
            indicator.startAnimating()
            cell.accessories = [.customView(configuration: .init(customView: indicator, placement: .trailing()))]
            content.text = String(localized: "Loading…", bundle: .module)
        } else if retry {
            content.image = UIImage(systemName: "arrow.clockwise")
            content.text = item == .archiveStatus
                ? String(localized: "Reload NRWision archive", bundle: .module)
                : String(localized: "Reload programme", bundle: .module)
        } else {
            switch item {
            case .more:
                content.text = String(localized: "Show all broadcasts", bundle: .module)
                content.image = UIImage(systemName: "calendar")
            case .scheduleStatus:
                content.text = String(localized: "No further broadcasts announced.", bundle: .module)
                content.secondaryText = RadioDetailViewController.hours
                content.secondaryTextProperties.numberOfLines = 0
            case .archiveStatus:
                content.text = query.isEmpty ? String(localized: "No recordings available.", bundle: .module) : String(localized: "No matching recordings.", bundle: .module)
            case .archiveLink:
                content.text = String(localized: "Open archive on NRWision", bundle: .module)
                content.image = UIImage(systemName: "arrow.up.right.square")
            default: break
            }
        }
        let actionable = retry || item == .more || item == .archiveLink
        content.textProperties.color = actionable ? .tintColor : .secondaryLabel
        cell.accessibilityTraits = actionable ? .button : .staticText
        cell.contentConfiguration = content
    }

    private func recording(_ id: String) -> RadioTrack? {
        guard let index = results.firstIndex(where: { $0.id == id }) else { return nil }
        return .episode(results[index], upNext: results[(index + 1)...])
    }

    private func broadcast(_ id: Int) -> RadioBroadcast? {
        schedule.broadcasts.first { $0.id == id }
    }

    public override func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        switch source.itemIdentifier(for: indexPath) {
        case .archiveStatus: archiveFailed
        case .scheduleStatus: schedule.loadFailed
        default: true
        }
    }

    public override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        switch source.itemIdentifier(for: indexPath) {
        case .station: player.toggle(.live)
        case .programme(let id):
            if let show = broadcast(id) { RadioDetailViewController.present(.broadcast(show), player: player, from: self) }
        case .more:
            expanded = true
            render()
        case .scheduleStatus: schedule.load()
        case .episode(let id):
            if let track = recording(id) { open(track) }
        case .archiveLink: present(SFSafariViewController(url: NRWisionArchive.page), animated: true)
        case .archiveStatus: reloadArchive()
        case nil: break
        }
    }

    private func open(_ track: RadioTrack) {
        RadioDetailViewController.present(.track(track), player: player, from: self)
    }

    nonisolated deinit {
        archiveTask?.cancel()
        clockTask?.cancel()
    }
}

#Preview("Bürgerfunk") {
    let broadcast = RadioBroadcast(
        id: 1, uid: "preview", title: "Was ist los im Kreis Wesel?",
        startsAt: .now.addingTimeInterval(3600), endsAt: .now.addingTimeInterval(6720)
    )
    let previewURL = URL.temporaryDirectory.appending(path: "preview.m4a")
    let controller = RadioBroadcastsViewController(
        service: StaticRadioService(broadcasts: [broadcast]), player: RadioPlayer(stationURL: previewURL)
    ) {
        ["Am Niederrhein", "Stimmen aus Moers"].map { title in
            RadioEpisode(
                id: title, title: title, summary: nil, published: .now,
                duration: 3120, artwork: nil, page: nil, audio: previewURL
            )
        }
    }
    let navigation = UINavigationController(rootViewController: controller)
    navigation.navigationBar.prefersLargeTitles = true
    return navigation
}
#endif
