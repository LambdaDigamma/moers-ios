//
//  EventsViewController.swift
//  Moers
//
//  Created by Lennart Fischer on 17.06.19.
//  Copyright © 2019 Lennart Fischer. All rights reserved.
//

import Core
import Events
import OSLog
import AppIntents
import UIKit

@MainActor
final class EventsViewController: UIViewController, TabBarItemProvider, CoordinatorAssignable {

    public var coordinator: EventCoordinator?

    private typealias DataSource = UICollectionViewDiffableDataSource<EventSection, EventItem>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<EventSection, EventItem>

    private let logger = Logger(.coreUi)
    private let searchController = UISearchController(searchResultsController: nil)
    private let injectedEventService: (any EventService)?
    private let calendar: Calendar
    private let now: () -> Date
    private var referenceDate: Date
    private var pendingSelectedEvent: Event?
    private var isDismissingSearch = false

    init(eventService: (any EventService)? = nil, calendar: Calendar = .autoupdatingCurrent, now: @escaping () -> Date = Date.init) {
        self.injectedEventService = eventService
        self.calendar = calendar
        self.now = now
        self.referenceDate = now()
        super.init(nibName: nil, bundle: nil)
        title = AppStrings.Menu.events
        navigationItem.largeTitleDisplayMode = .always
        configureSearch()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var collectionView: UICollectionView!
    private var dataSource: DataSource!
    private var loadTask: Task<Void, Never>?
    private var searchUpdateTask: Task<Void, Never>?

    private var overview = EventOverview([])
    private let filterBar = EventFilterBar()
    private var paletteHeight: CGFloat = 0
    private var filter = EventFilter()
    private var searchText = ""
    private var isLoading = true
    private var errorMessage: String?
    private var sectionCounts: [EventSection: Int] = [:]
    private var suppressCollectionSelectionsUntil: TimeInterval = 0

    override func viewDidLoad() {
        super.viewDidLoad()

        configureView()
        filterBar.onToggle = { [weak self] item in
            guard let self else { return }
            item.option.toggle(in: &filter)
            applySnapshot(animated: true)
        }
        filterBar.update(filter: filter, supportsFree: false)
        paletteHeight = filterBar.preferredHeight
        navigationItem.timetableBottomPalette = NavigationBarPalette.make(contentView: filterBar, preferredHeight: paletteHeight)
        configureCollectionView()
        configureDataSource()
        if #available(iOS 18.4, *) { collectionView.appIntentsDataSource = self }
        NotificationCenter.default.addObserver(self, selector: #selector(favoritesChanged), name: .cityEventFavoritesChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(calendarDayChanged), name: .NSCalendarDayChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(sceneDidActivate(_:)), name: UIScene.didActivateNotification, object: nil)
        applySnapshot(animated: false)
        loadData()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let palette = navigationItem.timetableBottomPalette else { return }
        let height = filterBar.preferredHeight
        guard abs(height - paletteHeight) > 0.5 else { return }
        paletteHeight = height
        NavigationBarPalette.setPreferredHeight(height, of: palette)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UserActivity.current = UserActivities.configureEvents()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        if let selectedIndexPaths = collectionView.indexPathsForSelectedItems {
            for indexPath in selectedIndexPaths {
                collectionView.deselectItem(at: indexPath, animated: animated)
            }
        }

        if !calendar.isDate(referenceDate, inSameDayAs: now()) {
            loadData()
        } else {
            applySnapshot(animated: false)
        }
    }

    nonisolated deinit {
        loadTask?.cancel()
        searchUpdateTask?.cancel()
    }
}

private extension EventsViewController {
    func configureView() {
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "line.3.horizontal.decrease.circle"),
            style: .plain,
            target: self,
            action: #selector(showFilters)
        )
    }

    private func configureSearch() {
        searchController.searchResultsUpdater = self
        searchController.delegate = self
        searchController.searchBar.delegate = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.hidesNavigationBarDuringPresentation = false
        searchController.searchBar.placeholder = String(localized: "Search Events")
        searchController.searchBar.searchTextField.clearButtonMode = .whileEditing

        navigationItem.searchController = searchController
        if #available(iOS 26, *) {
            navigationItem.preferredSearchBarPlacement = .integratedButton
            navigationItem.searchBarPlacementAllowsToolbarIntegration = false
        } else {
            navigationItem.preferredSearchBarPlacement = .stacked
            navigationItem.hidesSearchBarWhenScrolling = false
        }
        definesPresentationContext = true
    }

    private func configureCollectionView() {
        let layout = UICollectionViewCompositionalLayout { [weak self] index, environment in
            (self?.section(at: index) ?? .loading).layout(in: environment)
        }
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .systemBackground
        collectionView.delegate = self
        collectionView.accessibilityIdentifier = "events.list"
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(refreshEvents), for: .valueChanged)
        collectionView.refreshControl = refreshControl
        collectionView.alwaysBounceVertical = true
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)
        setContentScrollView(collectionView)

        NSLayoutConstraint.activate([
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func configureDataSource() {
        let loading = UICollectionView.CellRegistration<EventLoadingCell, EventItem> { cell, _, _ in
            cell.startAnimating()
        }
        let spotlight = UICollectionView.CellRegistration<EventSpotlightCell, Event> { [calendar] cell, _, event in
            cell.configure(with: event, calendar: calendar)
        }
        let row = UICollectionView.CellRegistration<EventListCell, Event> { [weak self] cell, _, event in
            guard let self else { return }
            let today = EventFormatter.overlapsToday(event, calendar: calendar, now: referenceDate)
            cell.configure(with: event, calendar: calendar, today: today)
        }
        let empty = UICollectionView.CellRegistration<EventEmptyCell, EventItem> { [weak self] cell, _, item in
            guard case .empty(let title, let message) = item else { return }
            cell.configure(title: title, message: message, onRetry: self?.errorMessage == nil ? nil : { [weak self] in
                self?.loadData()
            })
        }
        dataSource = DataSource(collectionView: collectionView) { collection, indexPath, item in
            switch item {
            case .loading: collection.dequeueConfiguredReusableCell(using: loading, for: indexPath, item: item)
            case .spotlight(let event): collection.dequeueConfiguredReusableCell(using: spotlight, for: indexPath, item: event)
            case .event(let event): collection.dequeueConfiguredReusableCell(using: row, for: indexPath, item: event)
            case .empty: collection.dequeueConfiguredReusableCell(using: empty, for: indexPath, item: item)
            }
        }

        let header = UICollectionView.SupplementaryRegistration<EventSectionHeaderView>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] view, _, indexPath in
            guard let self, let section = section(at: indexPath.section), let title = section.title else { return }
            view.configure(title: title, count: sectionCounts[section, default: 0])
        }
        dataSource.supplementaryViewProvider = { collection, _, indexPath in
            collection.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
    }

    private func loadData() {
        guard let eventService = injectedEventService ?? coordinator?.eventService else {
            isLoading = false
            applySnapshot(animated: false)
            return
        }

        loadTask?.cancel()
        isLoading = true
        errorMessage = nil
        applySnapshot(animated: true)

        loadTask = Task { [weak self, logger] in
            do {
                let response = try await eventService.index(cacheMode: .revalidate, withPages: false) { [weak self] events in
                    guard !Task.isCancelled else { return }
                    self?.handleLoadingProgress(events)
                }
                let events = response.data

                guard !Task.isCancelled else { return }

                self?.handleLoadedEvents(events)
            } catch {
                guard !Task.isCancelled else { return }

                logger.error("Events could not be fully loaded")
                self?.handleLoadingError(error)
            }
        }
    }

    private func handleLoadingProgress(_ events: [Event]) {
        overview = EventOverview(events + overview.events)
        applySnapshot(animated: false)
    }

    private func handleLoadedEvents(_ events: [Event]) {
        if injectedEventService == nil { CityEventQuery.update(events) }
        overview = EventOverview(events)
        isLoading = false
        collectionView.refreshControl?.endRefreshing()
        errorMessage = nil
        applySnapshot(animated: true)
    }

    private func handleLoadingError(_ error: Error) {
        isLoading = false
        collectionView.refreshControl?.endRefreshing()
        if let partialError = error as? EventIndexLoadError {
            overview = EventOverview(partialError.events + overview.events)
            errorMessage = String(localized: "Some events could not be loaded. Try again.")
        } else {
            errorMessage = String(localized: "Check your connection and try again.")
        }
        applySnapshot(animated: true)
    }

    private func applySnapshot(animated: Bool) {
        referenceDate = now()
        sectionCounts = [:]

        filterBar.update(filter: filter, supportsFree: EventFilterOptions(events: overview.events).supportsFreeFilter)
        var snapshot = Snapshot()

        if isLoading && overview.events.isEmpty {
            snapshot.appendSections([.loading])
            snapshot.appendItems([.loading], toSection: .loading)
            apply(snapshot, animated: animated)
            return
        }

        let sections = overview.sections(filter: filter, searchText: searchText, calendar: calendar, now: referenceDate)
        if sections.isEmpty {
            if isLoading {
                snapshot.appendSections([.loading])
                snapshot.appendItems([.loading], toSection: .loading)
            } else {
                snapshot.appendSections([.empty])
                snapshot.appendItems([emptyItem()], toSection: .empty)
            }
            apply(snapshot, animated: animated)
            updateFilterButton()
            return
        }

        if errorMessage != nil {
            snapshot.appendSections([.empty])
            snapshot.appendItems([emptyItem()], toSection: .empty)
        }

        for (section, events) in sections {
            sectionCounts[section] = events.count
            snapshot.appendSections([section])
            let item = section == .spotlights ? EventItem.spotlight : EventItem.event
            snapshot.appendItems(events.map(item), toSection: section)
        }

        apply(snapshot, animated: animated)
        updateFilterButton()
    }

    private func apply(_ snapshot: Snapshot, animated: Bool) {
        var updatedSnapshot = snapshot
        let oldItems = Set(dataSource.snapshot().itemIdentifiers)
        updatedSnapshot.reconfigureItems(snapshot.itemIdentifiers.filter { oldItems.contains($0) })
        dataSource.apply(updatedSnapshot, animatingDifferences: animated) { [weak self] in
            self?.refreshVisibleHeaders()
        }
    }

    private func refreshVisibleHeaders() {
        for indexPath in collectionView.indexPathsForVisibleSupplementaryElements(ofKind: UICollectionView.elementKindSectionHeader) {
            guard let section = section(at: indexPath.section), let title = section.title,
                  let header = collectionView.supplementaryView(
                    forElementKind: UICollectionView.elementKindSectionHeader, at: indexPath
                  ) as? EventSectionHeaderView else { continue }
            header.configure(title: title, count: sectionCounts[section, default: 0])
        }
    }

    @objc private func refreshEvents() {
        loadData()
    }

    @objc private func calendarDayChanged() {
        guard isViewLoaded, view.window != nil else { return }
        loadData()
    }

    @objc private func sceneDidActivate(_ notification: Notification) {
        guard let scene = notification.object as? UIWindowScene, scene === viewIfLoaded?.window?.windowScene else { return }
        if !calendar.isDate(referenceDate, inSameDayAs: now()) {
            loadData()
        } else {
            applySnapshot(animated: false)
        }
    }

    private func scheduleSearchUpdate() {
        searchUpdateTask?.cancel()

        searchUpdateTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }

            self?.applySnapshot(animated: false)
        }
    }

    private func updateFilterButton() {
        let imageName = filter.isEmpty
            ? "line.3.horizontal.decrease.circle"
            : "line.3.horizontal.decrease.circle.fill"
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: imageName)
        navigationItem.rightBarButtonItem?.accessibilityLabel = filter.activeFilterCount == 0
            ? String(localized: "Filter")
            : String(localized: "Filter, \(filter.activeFilterCount) active", comment: "Accessibility label. The number is the count of active event filters.")
    }

    @objc private func showFilters() {
        let filterViewController = EventFilterViewController(
            filter: filter,
            options: EventFilterOptions(events: overview.events)
        )
        filterViewController.onApply = { [weak self] filter in
            self?.suppressCollectionSelectionsDuringSheetDismissal()
            self?.filter = filter
            self?.applySnapshot(animated: true)
        }

        let navigationController = UINavigationController(rootViewController: filterViewController)
        navigationController.modalPresentationStyle = .pageSheet

        if let sheetPresentationController = navigationController.sheetPresentationController {
            sheetPresentationController.detents = [.medium(), .large()]
            sheetPresentationController.prefersGrabberVisible = true
            sheetPresentationController.preferredCornerRadius = 24
        }

        present(navigationController, animated: true)
    }

}

extension EventsViewController {
    @objc private func favoritesChanged() {
        applySnapshot(animated: false)
        if let detail = navigationController?.topViewController as? EventDetailViewController {
            let symbol = detail.viewModel.isLiked ? "heart.fill" : "heart"
            detail.navigationItem.rightBarButtonItem?.image = UIImage(systemName: symbol)
        }
    }

    func showSearchResults(for term: String) {
        loadViewIfNeeded()
        searchUpdateTask?.cancel()
        searchController.isActive = false
        filter = EventFilter()
        searchText = term
        searchController.searchBar.text = term
        updateFilterButton()
        applySnapshot(animated: false)
    }

    func showLinkedEvent(id: Event.ID) {
        if let event = overview.events.first(where: { $0.id == id }) {
            showEventDetailViewController(for: event)
            return
        }
        guard let service = injectedEventService ?? coordinator?.eventService else { return }
        // A universal link can arrive before the list, or point outside the current date range.
        Task { [weak self] in
            guard let event = try? await service.show(event: id, cacheMode: .revalidate).data,
                  event.id == id, event.deletedAt == nil, let self,
                  navigationController?.topViewController === self else { return }
            showEventDetailViewController(for: event)
        }
    }

    func showEventDetailViewController(for event: Event) {
        view.endEditing(true)
        guard pendingSelectedEvent == nil else { return }
        if searchController.isActive || isDismissingSearch {
            pendingSelectedEvent = event
            searchUpdateTask?.cancel()
            searchController.isActive = false
            return
        }
        pushEventDetail(event)
    }

    private func pushEventDetail(_ event: Event) {
        let viewModel = EventDetailsViewModel(model: event)
        let detailViewController = EventDetailViewController(viewModel: viewModel)

        if #available(iOS 18.4, *) {
            detailViewController.view.appEntityIdentifier = EntityIdentifier(for: CityEventEntity.self, identifier: event.id)
        }
        navigationController?.pushViewController(detailViewController, animated: true)
    }

    private func suppressCollectionSelectionsDuringSheetDismissal() {
        suppressCollectionSelectionsUntil = ProcessInfo.processInfo.systemUptime + 0.6
    }

    private var isSuppressingCollectionSelections: Bool {
        ProcessInfo.processInfo.systemUptime < suppressCollectionSelectionsUntil
    }
}

@available(iOS 18.4, *)
extension EventsViewController: UICollectionViewAppIntentsDataSource {
    func collectionView(_ collectionView: UICollectionView, appEntityIdentifierForItemAt indexPath: IndexPath) -> EntityIdentifier? {
        switch dataSource.itemIdentifier(for: indexPath) {
        case .spotlight(let event), .event(let event):
            EntityIdentifier(for: CityEventEntity.self, identifier: event.id)
        default:
            nil
        }
    }
}

extension EventsViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        guard pendingSelectedEvent == nil else { return }
        searchText = searchController.searchBar.text ?? ""
        scheduleSearchUpdate()
    }
}

extension EventsViewController: UISearchControllerDelegate, UISearchBarDelegate {
    // UIKit hides the bottom palette while the search controller is active.
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        let query = searchBar.text
        searchController.isActive = false
        searchBar.text = query
        updateSearchResults(for: searchController)
    }

    func willDismissSearchController(_ searchController: UISearchController) {
        isDismissingSearch = true
    }

    func didDismissSearchController(_ searchController: UISearchController) {
        isDismissingSearch = false
        guard let event = pendingSelectedEvent else { return }
        pendingSelectedEvent = nil
        searchController.searchBar.text = searchText
        pushEventDetail(event)
    }
}

extension EventsViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard !isSuppressingCollectionSelections else {
            collectionView.deselectItem(at: indexPath, animated: false)
            return
        }

        guard let item = dataSource.itemIdentifier(for: indexPath) else { return }

        switch item {
        case .spotlight(let event), .event(let event):
            showEventDetailViewController(for: event)
            if !LaunchArgumentsHandler.usesStaticServices {
                IntentDonationManager.shared.donate(intent: OpenCityEventIntent(event: CityEventEntity(event)))
            }
        case .loading, .empty:
            break
        }
    }
}

private extension EventsViewController {

    func emptyItem() -> EventItem {
        if let errorMessage {
            return .empty(
                title: String(localized: "Events could not be loaded"),
                message: errorMessage
            )
        }

        if filter.isEmpty && searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .empty(
                title: String(localized: "No events found"),
                message: String(localized: "New events will appear here when they become available.")
            )
        }

        return .empty(
            title: String(localized: "No results"),
            message: String(localized: "Change your search or filters to see more events.")
        )
    }

    func section(at index: Int) -> EventSection? {
        guard dataSource != nil else { return nil }

        let sections = dataSource.snapshot().sectionIdentifiers
        guard sections.indices.contains(index) else { return nil }

        return sections[index]
    }
}
