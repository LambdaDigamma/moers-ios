import FactoryKit
import GRDB
import Events
import SwiftUI
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class UserScheduleDayNavigationTests: XCTestCase {
    private var previousFilter: Any?

    override func setUp() async throws {
        try await super.setUp()
        previousFilter = UserDefaults.standard.object(forKey: "favoritesFilter")
        UserDefaults.standard.removeObject(forKey: "favoritesFilter")
    }

    override func tearDown() async throws {
        UserDefaults.standard.set(previousFilter, forKey: "favoritesFilter")
        Container.shared.favoriteEventsStore.reset()
        try await super.tearDown()
    }

    func testGroupingKeepsThreeAMBoundaryAndUnscheduledFavorites() async {
        XCTAssertEqual(UserScheduleDay(startDate: date(day: 22, hour: 2)), .scheduled(date(day: 21)))
        XCTAssertEqual(UserScheduleDay(startDate: date(day: 22, hour: 4)), .scheduled(date(day: 22)))
        XCTAssertEqual(UserScheduleDay(startDate: nil), .unscheduled)
    }

    func testScheduledAndUnscheduledDaysRemainSelectable() async throws {
        let (controller, _) = try await makeController(events: [
            event(id: 1, startDate: date(day: 21, hour: 12)),
            event(id: 2, startDate: date(day: 22, hour: 12)),
            event(id: 3, startDate: nil)
        ])
        await waitUntil { controller.days.count == 3 }
        XCTAssertEqual(controller.days, [.scheduled(date(day: 21)), .scheduled(date(day: 22)), .unscheduled])
        controller.selectDay(.unscheduled)
        XCTAssertEqual(controller.selectedDay, .unscheduled)
        controller.selectDay(.scheduled(date(day: 22)))
        XCTAssertEqual(controller.selectedDay, .scheduled(date(day: 22)))
    }

    func testRemovingFavoritesPreservesSelectionOrSelectsAnAvailableDay() async throws {
        let (controller, favorites) = try await makeController(events: [
            event(id: 1, startDate: date(day: 21, hour: 12)),
            event(id: 2, startDate: date(day: 22, hour: 12)),
            event(id: 3, startDate: nil)
        ])
        await waitUntil { controller.days.count == 3 }
        controller.selectDay(.scheduled(date(day: 22)))
        try await favorites.deleteFavoriteEvent(eventID: 1)
        await waitUntil { controller.days.count == 2 }
        XCTAssertEqual(controller.selectedDay, .scheduled(date(day: 22)))
        try await favorites.deleteFavoriteEvent(eventID: 2)
        await waitUntil { controller.days == [.unscheduled] }
        XCTAssertEqual(controller.selectedDay, .unscheduled)
    }

    func testEmptyFilteredResultsKeepClearFilterAvailable() async throws {
        let (controller, _) = try await makeController(events: [event(id: 1, startDate: date(day: 21, hour: 12))])
        await waitUntil { !controller.days.isEmpty }
        controller.filter = EventFilter(venueIDs: [999])
        await waitUntil { controller.days.isEmpty }
        XCTAssertTrue(controller.days.isEmpty)
        XCTAssertNil(controller.selectedDay)
        XCTAssertNotNil(controller.collectionView.backgroundView)
        XCTAssertNotNil(controller.navigationItem.timetableBottomPalette)
        controller.filter = .empty
        await waitUntil { !controller.days.isEmpty }
        XCTAssertEqual(controller.days, [.scheduled(date(day: 21))])
    }

    func testObservationDoesNotRetainController() async throws {
        var controller: UserScheduleViewController? = try await makeController(events: []).0
        weak let released = controller
        controller = nil
        for _ in 0..<10 where released != nil { await Task.yield() }
        XCTAssertNil(released)
    }

    func testFilterSheetEditsUpdateFavoritesPersistAndSurviveReopening() async throws {
        let (controller, _) = try await makeController(events: [event(id: 1, startDate: date(day: 21, hour: 12))])
        await waitUntil { !controller.days.isEmpty }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }

        controller.showFilter()
        let sheet = try XCTUnwrap(controller.presentedViewController as? UIHostingController<EventFilterSheetWrapper>)
        await waitUntil { !sheet.isBeingPresented }
        let selectedFilter = EventFilter(venueIDs: [999])
        sheet.rootView.model.value = selectedFilter
        await waitUntil { controller.days.isEmpty }

        XCTAssertEqual(controller.filter, selectedFilter)
        XCTAssertTrue(controller.days.isEmpty)
        XCTAssertNotNil(controller.collectionView.backgroundView)
        let persisted = try XCTUnwrap(UserDefaults.standard.data(forKey: "favoritesFilter"))
        XCTAssertEqual(try JSONDecoder().decode(EventFilter.self, from: persisted), selectedFilter)

        controller.dismiss(animated: false)
        controller.showFilter()
        let reopened = try XCTUnwrap(controller.presentedViewController as? UIHostingController<EventFilterSheetWrapper>)
        await waitUntil { !reopened.isBeingPresented }
        XCTAssertEqual(reopened.rootView.model.value, selectedFilter)
        reopened.rootView.model.value = .empty
        await waitUntil { !controller.days.isEmpty }
        XCTAssertEqual(controller.filter, .empty)
        XCTAssertEqual(controller.days, [.scheduled(date(day: 21))])
        controller.dismiss(animated: false)
    }

    func testFilterModelDoesNotRetainControllerAfterSheetDismissal() async throws {
        var controller: UserScheduleViewController? = try await makeController(events: []).0
        weak let released = controller
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }

        controller?.showFilter()
        var sheet: UIHostingController<EventFilterSheetWrapper>? = try XCTUnwrap(
            controller?.presentedViewController as? UIHostingController<EventFilterSheetWrapper>
        )
        await waitUntil { sheet?.isBeingPresented == false }
        let model = try XCTUnwrap(sheet?.rootView.model)
        controller?.dismiss(animated: false)
        sheet = nil
        window.rootViewController = nil
        controller = nil
        await waitUntil { released == nil }

        XCTAssertNil(released)
        model.value = EventFilter(venueIDs: [999])
        XCTAssertNil(released)
    }

    func testResizeKeepsSelectedPageAligned() async throws {
        let (controller, _) = try await makeController(events: [
            event(id: 1, startDate: date(day: 21, hour: 12)),
            event(id: 2, startDate: date(day: 22, hour: 12))
        ])
        await waitUntil { controller.days.count == 2 }
        let container = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 600, height: 800))
        window.rootViewController = container
        container.addChild(controller)
        container.view.addSubview(controller.view)
        controller.didMove(toParent: container)
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.frame = CGRect(x: 0, y: 0, width: 340, height: 700)
        controller.view.layoutIfNeeded()
        controller.selectDay(.scheduled(date(day: 22)))
        await waitUntil { abs(controller.collectionView.contentOffset.x - controller.collectionView.bounds.width) < 1 }

        for width in [CGFloat(360), 280, 420] {
            controller.view.frame.size.width = width
            controller.view.setNeedsLayout()
            controller.view.layoutIfNeeded()
            for _ in 0..<5 { await Task.yield() }
            XCTAssertEqual(controller.collectionView.contentOffset.x, controller.collectionView.bounds.width, accuracy: 1)
            XCTAssertEqual(controller.selectedDay, .scheduled(date(day: 22)))
        }
    }

    func testOffscreenResizeUpdatesCachedPagesAndRestoresSelectedScrollView() async throws {
        let (controller, _) = try await makeController(events: [
            event(id: 1, startDate: date(day: 21, hour: 12)),
            event(id: 2, startDate: date(day: 22, hour: 12))
        ])
        await waitUntil { controller.days.count == 2 }
        controller.title = "Favorites"
        let navigation = UINavigationController(rootViewController: controller)
        navigation.navigationBar.prefersLargeTitles = true
        let split = AdaptiveTabSplitViewController(overviewNavigationController: navigation) { UIViewController() }
        split.traitOverrides.horizontalSizeClass = .compact
        let otherNavigation = UINavigationController(rootViewController: UIViewController())
        let tabs = UITabBarController()
        tabs.viewControllers = [split, otherNavigation]
        if #available(iOS 18.0, *) { tabs.mode = .tabBar }
        let host = UIViewController()
        host.addChild(tabs)
        host.view.addSubview(tabs.view)
        tabs.didMove(toParent: host)
        tabs.view.autoresizingMask = []
        tabs.view.frame = CGRect(x: 0, y: 0, width: 466, height: 678)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let previousKeyWindow = scene.windows.first(where: \.isKeyWindow)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            window.rootViewController = nil
            previousKeyWindow?.makeKey()
        }
        await settle(window)
        controller.selectDay(.scheduled(date(day: 22)))
        await settle(window)
        XCTAssertEqual(controller.collectionView.contentOffset.x, controller.collectionView.bounds.width, accuracy: 1)

        let configurations: [(CGSize, UIUserInterfaceSizeClass)] = [
            (CGSize(width: 678, height: 466), .compact),
            (CGSize(width: 1_000, height: 800), .regular),
            (CGSize(width: 466, height: 678), .compact)
        ]
        for (size, sizeClass) in configurations {
            tabs.selectedIndex = 1
            await settle(window)
            XCTAssertNil(controller.view.window)
            tabs.view.frame.size = size
            split.traitOverrides.horizontalSizeClass = sizeClass
            await settle(window)
            tabs.selectedIndex = 0
            await settle(window)

            let collection = controller.collectionView
            let indexPath = IndexPath(item: 1, section: 0)
            let page = try XCTUnwrap(collection.cellForItem(at: indexPath) as? TimetableDayPageCell)
            XCTAssertEqual(tabs.view.bounds.size, size)
            XCTAssertEqual(split.isCollapsed, sizeClass == .compact)
            XCTAssertEqual(collection.bounds.width, controller.view.bounds.width, accuracy: 1)
            XCTAssertEqual(page.bounds.width, collection.bounds.width, accuracy: 1)
            XCTAssertEqual(page.listView.bounds.width, collection.bounds.width, accuracy: 1)
            XCTAssertEqual(collection.contentOffset.x, collection.bounds.width, accuracy: 1)
            XCTAssertEqual(controller.selectedDay, .scheduled(date(day: 22)))
            XCTAssertTrue(controller.contentScrollView(for: .top) === page.listView)
            XCTAssertEqual(page.listView.adjustedContentInset.top, controller.view.safeAreaInsets.top, accuracy: 1)
        }
    }

    private func settle(_ view: UIView) async {
        for _ in 0..<15 {
            view.setNeedsLayout()
            view.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    private func makeController(events: [Event]) async throws -> (UserScheduleViewController, FavoriteEventsStore) {
        let queue = try DatabaseQueue()
        let database = try AppDatabase(queue)
        let store = EventStore(writer: database.dbWriter, reader: database.reader)
        let favorites = FavoriteEventsStore(writer: queue, reader: queue)
        Container.shared.favoriteEventsStore.register { favorites }
        try await store.deleteAllAndInsert(events.map { $0.toRecord() })
        for event in events {
            try await favorites.createFavoriteEvent(eventID: event.id)
        }
        let controller = UserScheduleViewController()
        controller.loadViewIfNeeded()
        return (controller, favorites)
    }

    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<100 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("Favorites did not update within one second.")
    }

    private func event(id: Int, startDate: Date?) -> Event {
        var event = Event(id: id, name: "Favorite \(id)")
        event.startDate = startDate
        return event
    }

    private func date(day: Int, hour: Int = 0) -> Date {
        Calendar.autoupdatingCurrent.date(from: DateComponents(year: 2030, month: 5, day: day, hour: hour))!
    }
}
