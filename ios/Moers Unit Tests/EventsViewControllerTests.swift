import Core
import Events
import UIKit
import XCTest
@testable import Moers

@MainActor
final class EventsViewControllerTests: XCTestCase {
    private var animationsWereEnabled = true

    override func setUp() async throws {
        try await super.setUp()
        animationsWereEnabled = UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
    }

    override func tearDown() async throws {
        UIView.setAnimationsEnabled(animationsWereEnabled)
        try await super.tearDown()
    }

    func testQuickFilterSelectionAndHeaderCountFollowTheResults() async throws {
        let now = Date()
        let events = [Event(id: 1, name: "Library", startDate: now), Event(id: 2, name: "Museum", startDate: now)]
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .success(events)))
        let window = install(controller)
        defer { window.isHidden = true }
        let collection = try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UICollectionView }.first)
        await settle(collection)
        guard let palette = controller.navigationItem.timetableBottomPalette else {
            XCTAssertNotNil(controller.navigationItem.rightBarButtonItem)
            XCTAssertNotNil(controller.navigationItem.searchController)
            return
        }
        let chip = try XCTUnwrap(buttons(in: palette).first { $0.accessibilityIdentifier == "events.quickFilter.today" })
        chip.sendActions(for: .primaryActionTriggered)
        await settle(collection)
        XCTAssertTrue(chip.isSelected)
        let search = try XCTUnwrap(controller.navigationItem.searchController)
        search.searchBar.text = "Library"
        search.searchResultsUpdater?.updateSearchResults(for: search)
        try await Task.sleep(for: .milliseconds(200))
        await settle(collection)
        XCTAssertEqual(collection.numberOfItems(inSection: 0), 1)
        let header = try XCTUnwrap(collection.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: 0)))
        XCTAssertTrue(labels(in: header).contains("1"))
    }

    func testQuickFiltersStayVisibleWhenScrollingAndKeepPositionOnEmptyResults() async throws {
        let now = Date()
        let events = (1...35).map { Event(id: $0, name: "Tour", startDate: now) }
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .success(events)))
        let window = install(controller)
        defer { window.isHidden = true }
        let collection = try collectionView(in: controller)
        await settle(collection)
        guard let palette = controller.navigationItem.timetableBottomPalette else {
            throw XCTSkip("Navigation bar palette unavailable")
        }
        let online = try XCTUnwrap(buttons(in: palette).first { $0.accessibilityIdentifier == "events.quickFilter.online" })
        let bar = try XCTUnwrap(online.superview?.superview as? EventFilterBar)
        collection.scrollToItem(at: IndexPath(item: 30, section: 0), at: .top, animated: false)
        await settle(collection)
        let end = bar.contentSize.width - bar.bounds.width + bar.adjustedContentInset.right
        bar.setContentOffset(CGPoint(x: end, y: bar.contentOffset.y), animated: false)
        await settle(collection)
        let offset = bar.contentOffset.x
        XCTAssertGreaterThan(offset, 0)
        let frame = online.convert(online.bounds, to: window)
        XCTAssertTrue(window.bounds.contains(frame), "Last filter \(frame) outside \(window.bounds)")
        online.sendActions(for: .primaryActionTriggered)
        await settle(collection)
        XCTAssertTrue(online.isSelected)
        XCTAssertEqual(bar.contentOffset.x, offset, accuracy: 1)
        XCTAssertTrue(collection.visibleCells.first is EventEmptyCell)
    }

    func testEventsWithNoDisplayableDateShowAnEmptyState() async throws {
        let past = Date().addingTimeInterval(-172_800)
        let events = [Event(id: 1, name: "Undated"), Event(id: 2, name: "Ended", startDate: past, endDate: past)]
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .success(events)))
        let window = install(controller)
        defer { window.isHidden = true }
        await settle(controller.view)
        XCTAssertTrue(labels(in: controller.view).contains("No events found"))
    }

    func testOvernightEventKeepsStartDayAndShowsEndDay() async throws {
        let calendar = Calendar(identifier: .gregorian)
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 1, day: 16, hour: 17)))
        let end = try XCTUnwrap(calendar.date(byAdding: .hour, value: 8, to: start))
        let cell = EventListCell()
        cell.configure(with: Event(id: 1, name: "Concert", startDate: start, endDate: end), calendar: calendar)
        let text = labels(in: cell)
        for template in ["EEE", "d", "MMM"] {
            XCTAssertTrue(text.contains(EventPresentation.dateString(start, template: template, calendar: calendar)))
        }
        let endText = EventPresentation.dateString(end, template: "EddMMjm", calendar: calendar)
        XCTAssertTrue(text.contains { $0.contains(endText) })
    }

    func testCalendarGroupsByMonthAcrossYearsAndKeepsHiddenDatesPrivate() async throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 1)))
        let december = try XCTUnwrap(calendar.date(byAdding: .day, value: 8, to: now))
        let january = try XCTUnwrap(calendar.date(byAdding: .month, value: 1, to: december))
        let events = [
            Event(id: 1, name: "Concert", startDate: january),
            Event(id: 2, name: "Festival", startDate: december),
            Event(id: 3, name: "Tour", startDate: january),
            Event(id: 4, name: "Workshop", startDate: now, extras: EventExtras(scheduleDisplay: .hidden))
        ]
        let controller = Moers.EventsViewController(
            eventService: StaticEventService(events: .success(events)), calendar: calendar, now: { now }
        )
        let window = install(controller)
        defer { window.isHidden = true }
        let collection = try collectionView(in: controller)
        await settle(collection)
        XCTAssertEqual(collection.numberOfSections, 3)
        for (index, date) in [december, january].enumerated() {
            let path = IndexPath(item: 0, section: index)
            let header = try XCTUnwrap(collection.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: path))
            XCTAssertTrue(header.accessibilityTraits.contains(.header))
            XCTAssertEqual(header.accessibilityLabel, EventPresentation.dateString(date, template: "yMMMM", calendar: calendar))
            XCTAssertEqual(collection.numberOfItems(inSection: index), index + 1)
        }
        let hidden = try XCTUnwrap(collection.cellForItem(at: IndexPath(item: 0, section: 2)))
        XCTAssertEqual(hidden.accessibilityLabel, "Workshop")
    }

    func testSpotlightSkipsRepeatedPostersButCalendarKeepsEveryPerformance() async throws {
        let now = Date()
        let nextMonth = try XCTUnwrap(Calendar.current.date(byAdding: .month, value: 1, to: now))
        let poster = URL(fileURLWithPath: "/nonexistent-concert-poster")
        let events = [
            Event(id: 1, name: "First concert", startDate: now, image: poster),
            Event(id: 2, name: "Second concert", startDate: now, image: poster),
            Event(id: 3, name: "Tour", startDate: nextMonth, image: URL(fileURLWithPath: "/nonexistent-tour-photo"))
        ]
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .success(events)))
        let window = install(controller)
        defer { window.isHidden = true }
        let collection = try collectionView(in: controller)
        await settle(collection)
        XCTAssertEqual(collection.numberOfSections, 3)
        XCTAssertEqual(collection.numberOfItems(inSection: 0), 2)
        XCTAssertEqual(collection.numberOfItems(inSection: 1), 2)
        XCTAssertEqual(collection.numberOfItems(inSection: 2), 1)
        XCTAssertEqual(collection.cellForItem(at: IndexPath(item: 0, section: 0))?.accessibilityIdentifier, "events.spotlight.1")
    }

    func testSearchShowsOneResultPerEventAndRestoresPhotosAfterClearing() async throws {
        let now = Date()
        let photo = URL(fileURLWithPath: "/nonexistent-events-layout-test-image")
        let events = [
            Event(id: 1, name: "Festival", startDate: now, image: photo),
            Event(id: 2, name: "Library", startDate: now)
        ]
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .success(events)))
        let window = install(controller)
        defer { window.isHidden = true }
        let collection = try collectionView(in: controller)
        await settle(collection)
        let first = IndexPath(item: 0, section: 0)
        XCTAssertTrue(collection.cellForItem(at: first) is EventSpotlightCell)
        let search = try XCTUnwrap(controller.navigationItem.searchController)
        search.searchBar.text = "Festival"
        search.searchResultsUpdater?.updateSearchResults(for: search)
        await settle(collection)
        XCTAssertEqual(collection.numberOfSections, 1)
        XCTAssertEqual(collection.numberOfItems(inSection: 0), 1)
        let result = try XCTUnwrap(collection.cellForItem(at: first))
        XCTAssertTrue(result is EventListCell)
        XCTAssertTrue(result.accessibilityTraits.contains(.button))
        XCTAssertTrue(result.accessibilityLabel?.contains("Festival") == true)
        search.searchBar.text = ""
        search.searchResultsUpdater?.updateSearchResults(for: search)
        await settle(collection)
        XCTAssertTrue(collection.cellForItem(at: first) is EventSpotlightCell)
        XCTAssertEqual(collection.numberOfItems(inSection: 1), 2)
    }

    func testFailureOffersRetryAndPullToRefresh() async throws {
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .failure(URLError(.notConnectedToInternet))))
        let window = install(controller)
        defer { window.isHidden = true }
        await settle(controller.view)
        XCTAssertTrue(labels(in: controller.view).contains("Events could not be loaded"))
        let collection = try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UICollectionView }.first)
        XCTAssertNotNil(collection.refreshControl)
        XCTAssertTrue(buttons(in: controller.view).contains { $0.accessibilityIdentifier == "events.retry" && !$0.isHidden })
    }

    func testPartialFailureKeepsRowsAndRetryReplacesTheWarning() async throws {
        let service = RecoveringEventService(events: [Event(id: 1, name: "Library", startDate: Date())])
        let controller = Moers.EventsViewController(eventService: service)
        let window = install(controller)
        defer { window.isHidden = true }
        await settle(controller.view)
        XCTAssertTrue(labels(in: controller.view).contains("Library"))
        XCTAssertTrue(labels(in: controller.view).contains("Events could not be loaded"))
        let retry = try XCTUnwrap(buttons(in: controller.view).first { $0.accessibilityIdentifier == "events.retry" && !$0.isHidden })
        retry.sendActions(for: .touchUpInside)
        await settle(controller.view)
        XCTAssertEqual(service.requestCount, 2)
        XCTAssertTrue(labels(in: controller.view).contains("Library"))
        XCTAssertFalse(labels(in: controller.view).contains("Events could not be loaded"))
        let collection = try collectionView(in: controller)
        XCTAssertFalse(collection.refreshControl?.isRefreshing ?? true)
    }

    func testCalendarDayChangeReloadsAndMovesTomorrowToToday() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        var clock = Date(timeIntervalSince1970: 1_791_240_000)
        clock = calendar.startOfDay(for: clock)
        let nextDay = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: clock))
        let service = RecoveringEventService(events: [Event(id: 1, name: "Library", startDate: nextDay.addingTimeInterval(36_000))], failsFirstRequest: false)
        let controller = Moers.EventsViewController(eventService: service, calendar: calendar, now: { clock })
        let window = install(controller)
        defer { window.isHidden = true }
        await settle(controller.view)
        let collection = try collectionView(in: controller)
        XCTAssertTrue(headerLabels(in: collection).contains("Tomorrow"))
        XCTAssertFalse(headerLabels(in: collection).contains("Today"))
        let requestCount = service.requestCount
        clock = nextDay
        NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)
        await settle(controller.view)
        XCTAssertEqual(service.requestCount, requestCount + 1)
        XCTAssertTrue(headerLabels(in: collection).contains("Today"))
        XCTAssertFalse(headerLabels(in: collection).contains("Tomorrow"))
    }

    func testRowSelectedDuringSearchDismissalWaitsForTheTransition() async throws {
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .success([Event(id: 1, name: "Library", startDate: Date())])))
        let window = install(controller)
        defer { window.isHidden = true }
        let collection = try collectionView(in: controller)
        await settle(collection)
        let navigation = try XCTUnwrap(controller.navigationController)
        let search = try XCTUnwrap(controller.navigationItem.searchController)
        // UIKit can clear isActive before its dismissal transition ends.
        controller.willDismissSearchController(search)
        XCTAssertFalse(search.isActive)
        collection.delegate?.collectionView?(collection, didSelectItemAt: IndexPath(item: 0, section: 0))
        XCTAssertTrue(navigation.topViewController === controller)
        controller.didDismissSearchController(search)
        await settle(navigation.view)
        XCTAssertTrue(navigation.topViewController is EventDetailViewController)
        XCTAssertEqual(navigation.viewControllers.count, 2)
    }

    private func collectionView(in controller: Moers.EventsViewController) throws -> UICollectionView {
        try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UICollectionView }.first)
    }

    private func headerLabels(in collection: UICollectionView) -> [String] {
        collection.visibleSupplementaryViews(ofKind: UICollectionView.elementKindSectionHeader).flatMap(labels(in:))
    }

    private func install(_ controller: Moers.EventsViewController) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 430, height: 900))
        window.rootViewController = UINavigationController(rootViewController: controller)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        controller.loadViewIfNeeded()
        return window
    }

    private func settle(_ view: UIView) async {
        for _ in 0..<12 {
            view.setNeedsLayout()
            view.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    private func labels(in view: UIView) -> [String] {
        guard !view.isHidden else { return [] }
        return ([view as? UILabel].compactMap { $0?.text }) + view.subviews.flatMap(labels(in:))
    }

    private func buttons(in view: UIView) -> [UIButton] {
        ([view as? UIButton].compactMap { $0 }) + view.subviews.flatMap(buttons(in:))
    }
}
