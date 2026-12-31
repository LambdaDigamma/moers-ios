import AppIntents
import Core
import EFAAPI
import Events
import FactoryKit
import FuelFeature
import ParkingFeature
import RubbishFeature
import UIKit
import WidgetKit
import XCTest
@testable import Moers

@MainActor
final class CityIntentTests: XCTestCase {
    func testCalendarGroupsLocalDaysAcrossDSTAndRetainsToday() async throws {
        let clock = try date("2026-03-28T23:15:00Z")
        let sameDay = try date("2026-03-29T21:59:00Z")
        let nextDay = try date("2026-03-29T22:00:00Z")
        let items: [RubbishPickupItem] = [
            .init(date: nextDay, type: .plastic),
            .init(date: sameDay, type: .organic),
            .init(date: clock, type: .paper),
            .init(date: sameDay, type: .paper),
            .init(date: try date("2026-03-28T22:59:00Z"), type: .residual)
        ]
        let days = WasteCollections.group(items, type: nil, day: nil, now: clock)
        XCTAssertEqual(days.map(\.types), [[.organic, .paper], [.plastic]])
        XCTAssertEqual(days.map(\.date), [try date("2026-03-28T23:00:00Z"), nextDay])
        let selected = WasteCollections.group(items, type: .paper, day: sameDay, now: clock)
        XCTAssertEqual(selected.map(\.types), [[.paper]])
        XCTAssertTrue(WasteCollections.group(items, type: .paper, day: nextDay, now: clock).isEmpty)
    }

    func testWasteIntentRequiresSetupThenReturnsTypedCollection() async throws {
        let original = Container.shared.rubbishService()
        defer { Container.shared.rubbishService.register { original } }
        let service = StaticRubbishService()
        Container.shared.rubbishService.register { service }
        let action = GetNextWasteCollectionIntent()
        do {
            _ = try await action.perform()
            XCTFail("An empty street selection must prompt for setup")
        } catch CityIntentError.setupWaste {}
        let streets = try await service.loadRubbishCollectionStreets()
        let street = try XCTUnwrap(streets.first)
        service.register(street)
        let pickups = try await service.loadRubbishPickupItems(for: street)
        let paper = try XCTUnwrap(pickups.first { $0.type == .paper })
        action.type = .paper
        let result = try await action.perform()
        let collection = try XCTUnwrap(result.value)
        XCTAssertEqual(collection.types, [.paper])
        XCTAssertEqual(collection.date, RubbishPickupItem.collectionCalendar.startOfDay(for: paper.date))
        action.type = .residual
        do {
            _ = try await action.perform()
            XCTFail("A missing collection must not return a different waste type")
        } catch CityIntentError.noCollection {}
    }

    func testWasteCollectionsActionMatchesNextCollectionAndAppliesBothFilters() async throws {
        let original = Container.shared.rubbishService()
        defer { Container.shared.rubbishService.register { original } }
        let service = StaticRubbishService()
        let streets = try await service.loadRubbishCollectionStreets()
        service.register(try XCTUnwrap(streets.first))
        Container.shared.rubbishService.register { service }

        let calendar = RubbishPickupItem.collectionCalendar
        let today = calendar.startOfDay(for: Date())
        let tomorrow = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: today))
        service.pickupItems = [
            .init(date: tomorrow, type: .plastic),
            .init(date: today, type: .paper),
            .init(date: today, type: .organic),
            .init(date: today, type: .paper),
            .init(date: today.addingTimeInterval(-1), type: .residual)
        ]

        let action = GetWasteCollectionsIntent()
        let all = try await action.perform()
        let days = try XCTUnwrap(all.value)
        XCTAssertEqual(days.map(\.date), [today, tomorrow])
        XCTAssertEqual(days.map(\.types), [[.organic, .paper], [.plastic]])
        let next = try await GetNextWasteCollectionIntent().perform()
        XCTAssertEqual(next.value?.date, days.first?.date)
        XCTAssertEqual(next.value?.types, days.first?.types)

        action.date = today
        action.type = .paper
        let matching = try await action.perform()
        XCTAssertEqual(matching.value?.map(\.types), [[.paper]])
        action.date = tomorrow
        let empty = try await action.perform()
        XCTAssertTrue(try XCTUnwrap(empty.value).isEmpty)
    }

    func testWasteWidgetOpensSettingsUntilAStreetIsSelected() async throws {
        let original = Container.shared.rubbishService()
        defer { Container.shared.rubbishService.register { original } }
        let service = StaticRubbishService()
        Container.shared.rubbishService.register { service }
        let coordinator = ApplicationCoordinator()
        let activity = NSUserActivity(activityType: "widget")
        activity.addUserInfoEntries(from: [WidgetCenter.UserInfoKey.kind: WidgetKinds.rubbish.rawValue])
        coordinator.handle(userActivity: activity)
        let settings = coordinator.currentOther.navigationController.topViewController
        if #available(iOS 26, *) {
            XCTAssertTrue(settings is SettingsViewController)
        } else {
            XCTAssertTrue(settings is LegacySettingsViewController)
        }

        let streets = try await service.loadRubbishCollectionStreets()
        service.register(try XCTUnwrap(streets.first))
        coordinator.handle(userActivity: activity)
        XCTAssertTrue(coordinator.currentDashboard.navigationController.topViewController is RubbishScheduleController)
    }

    func testLegacyWasteShortcutAndNewActionOpenTheSameScreen() async throws {
        let coordinator = ApplicationCoordinator()
        let activity = UserManager.shared.nextRubbishActivity()
        XCTAssertEqual(activity.activityType, UserActivities.IDs.rubbishSchedule)
        coordinator.handle(userActivity: activity)
        XCTAssertTrue(coordinator.currentDashboard.navigationController.topViewController is RubbishScheduleController)
        try await coordinator.open(.section(.waste))
        XCTAssertTrue(coordinator.currentDashboard.navigationController.topViewController is RubbishScheduleController)
    }

    func testParkingExcludesClosedMissingInconsistentAndStaleReports() async throws {
        let clock = Date()
        func area(_ used: Int?, state: ParkingAreaOpeningState = .open, age: Double = 0) -> ParkingAreaEntity {
            ParkingAreaEntity(.init(
                id: 1, name: "Kastell", currentOpeningState: state, capacity: 20,
                occupiedSites: used, updatedAt: clock.addingTimeInterval(-age)
            ), now: clock)
        }
        XCTAssertEqual(area(20).freeSpaces, 0)
        XCTAssertEqual(area(0).freeSpaces, 20)
        XCTAssertNil(area(nil).freeSpaces)
        XCTAssertNil(area(25).freeSpaces)
        XCTAssertNil(area(-1).freeSpaces)
        XCTAssertNil(area(1, age: 86_400).freeSpaces)
        XCTAssertNil(area(1, state: .unknown).freeSpaces)
        let action = GetFreeParkingSpacesIntent()
        action.area = area(3)
        let result = try await action.perform()
        XCTAssertEqual(result.value, 17)
        action.area = area(3, state: .closed)
        do {
            _ = try await action.perform()
            XCTFail("A closed car park has no usable spaces")
        } catch CityIntentError.closed {}
    }

    func testEntityResolutionBatchesRequestsKeepsOrderAndDropsMissingIDs() async throws {
        let original = Container.shared.parkingService()
        defer { Container.shared.parkingService.register { original } }
        let service = StaticParkingService()
        var loads = 0
        service.retrieveParkingAreas = {
            loads += 1
            return [
                ParkingArea(id: 1, name: "Kastell", capacity: 90, occupiedSites: 50),
                ParkingArea(id: 2, name: "Mühlenstraße", capacity: 40, occupiedSites: 25)
            ]
        }
        Container.shared.parkingService.register { service }
        let query = ParkingAreaEntity.defaultQuery
        let empty = try await query.entities(for: [])
        XCTAssertTrue(empty.isEmpty)
        XCTAssertEqual(loads, 0)
        let resolved = try await query.entities(for: [2, 99, 1, 2])
        XCTAssertEqual(resolved.map(\.id), [2, 1, 2])
        XCTAssertEqual(loads, 1)
        let matches = try await query.entities(matching: "  mühlen ")
        XCTAssertEqual(matches.map(\.id), [2])
        let available = try await FindAvailableParkingIntent().perform()
        XCTAssertEqual(available.value?.map(\.id), [1, 2])
    }

    func testPricesDependOnGradeOpeningStateAndUsableQuotes() async throws {
        let station = PetrolStation.stub(withID: "moers")
        station.isOpen = true
        station.diesel = 1.519
        station.e5 = 0
        station.e10 = nil
        let entity = FuelStationEntity(station)
        XCTAssertEqual(entity.price(for: .diesel), 1.519)
        XCTAssertNil(entity.superE5)
        XCTAssertNil(entity.price(for: .superE5))
        XCTAssertNil(entity.price(for: .superE10))
        station.isOpen = false
        let closed = FuelStationEntity(station)
        XCTAssertNil(closed.diesel)
        XCTAssertNil(closed.price(for: .diesel))
    }

    func testEventsExcludeExpiredAndCancelledEntriesAndRespectHiddenFields() async throws {
        let now = try date("2026-05-10T12:00:00Z")
        let yesterday = now.addingTimeInterval(-86_400)
        var cancelled = Event(id: 1, name: "Cancelled", startDate: now)
        cancelled.cancelledAt = now
        let past = Event(id: 2, name: "Past", startDate: yesterday)
        let spanning = Event(id: 3, name: "Moerser Straßenfest", startDate: yesterday, endDate: now)
        let hidden = Event(id: 4, name: "Vorschau", startDate: now, extras: EventExtras(scheduleDisplay: .hidden))
        let dayOnly = Event(id: 5, name: "Markt", startDate: now, extras: EventExtras(scheduleDisplay: .date))
        let events = CityEventQuery.upcoming([cancelled, past, hidden, spanning, dayOnly, spanning], now: now)
        XCTAssertEqual(events.map(\.id), [3, 5, 4])
        let preview = try XCTUnwrap(events.last)
        XCTAssertNil(preview.date)
        XCTAssertNil(preview.start)
        XCTAssertNil(preview.end)
        XCTAssertNotNil(events[1].date)
        XCTAssertNil(events[1].start)
        XCTAssertTrue(CityEventEntity.defaultQuery.matches(events[0], text: "strassenfest moerser"))
    }

    func testOpenEndAndHiddenScheduleApplyToTheEventDisplayAndCalendarLink() async throws {
        var extras = EventExtras()
        extras.openEnd = true
        let now = try date("2026-03-29T10:00:00Z")
        var event = Event(
            id: 8, name: "Lesung", subtitle: "Mit <b>Autorin</b>", calendarURL: "https://moers.de/8.ics",
            startDate: now, endDate: now.addingTimeInterval(3600), extras: extras
        )
        let open = CityEventEntity(event)
        XCTAssertNil(open.end)
        XCTAssertEqual(open.calendarLink?.lastPathComponent, "8.ics")
        XCTAssertFalse(try XCTUnwrap(open.overview).contains("<b>"))
        event.endDate = nil
        XCTAssertEqual(open.summary, CityEventEntity(event).summary)
        event.extras = EventExtras(scheduleDisplay: .hidden)
        let hidden = CityEventEntity(event)
        XCTAssertTrue(hidden.summary.isEmpty)
        XCTAssertNil(hidden.calendarLink)
    }

    func testSetEventFavoriteIsIdempotentAndSupportsRemoval() async throws {
        let saved = UserDefaults.standard.object(forKey: EventDetailsViewModel.keyLikes)
        defer { UserDefaults.standard.set(saved, forKey: EventDetailsViewModel.keyLikes) }
        let id = 987_654_321
        let action = SetEventFavoriteIntent()
        action.event = CityEventEntity(Event(id: id, name: "City concert", startDate: Date()))
        action.value = true
        _ = try await action.perform()
        _ = try await action.perform()
        XCTAssertEqual(EventDetailsViewModel.getLikedIDs().filter { $0 == id }, [id])
        action.value = false
        _ = try await action.perform()
        XCTAssertFalse(EventDetailsViewModel.isLiked(id: id))
    }

    func testParkingTimerKeepsTheSavedPinWhenTimeRunsOutButDoesNotInventOne() async {
        let empty = ParkingTimerViewModel()
        XCTAssertNil(empty.activeEndDate)
        XCTAssertNil(empty.savedParkingLocation)
        let end = Date(timeIntervalSinceNow: 300)
        let active = ParkingTimerViewModel(data: .init(endDate: end, shouldSendNotifications: false))
        XCTAssertEqual(active.activeEndDate, end)
        XCTAssertNil(active.savedParkingLocation)
        let expired = ParkingTimerViewModel(data: .init(
            endDate: .distantPast, shouldSendNotifications: false,
            carPosition: .init(latitude: 51.45, longitude: 6.62)
        ))
        XCTAssertNil(expired.activeEndDate)
        XCTAssertEqual(expired.savedParkingLocation?.latitude, 51.45)
        XCTAssertEqual(expired.savedParkingLocation?.longitude, 6.62)
    }

    func testMapSearchExcludesDraftsAndInvalidLinks() async throws {
        let entry = Entry(
            id: 42, name: "Bücherei", street: "Musterstraße", houseNumber: "2",
            postcode: "47441", place: "Moers", lat: 51.45, lng: 6.62
        )
        entry.tags = ["Lesen"]
        entry.url = "file:///tmp/example"
        let place = try XCTUnwrap(CityPlaceEntity(entry))
        XCTAssertEqual(place.address, "Musterstraße 2, 47441 Moers")
        XCTAssertNil(place.website)
        XCTAssertTrue(CityPlaceEntity.defaultQuery.matches(place, text: "lesen 47441"))
        entry.url = "https://moers.de"
        XCTAssertEqual(CityPlaceEntity(entry)?.website?.host, "moers.de")
        entry.isValidated = false
        XCTAssertNil(CityPlaceEntity(entry))
    }

    func testStopPickerUsesRealStationIDsAndRejectsSameStopTrip() async throws {
        let query = TransitStopEntity.defaultQuery
        let stops = try await query.entities(for: [20_016_032, 20_036_308, 0])
        XCTAssertEqual(stops.map(\.name), ["Duisburg Hbf", "Moers Bahnhof"])
        XCTAssertNil(TransitStopEntity(TransitLocation(name: "Musterstraße", description: "")))
        let trip = FindTransitConnectionsIntent()
        trip.origin = try XCTUnwrap(stops.last)
        trip.destination = trip.origin
        do {
            _ = try await trip.perform()
            XCTFail("A trip must have two different stops")
        } catch CityIntentError.sameStop {}
    }

    private func date(_ string: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: string))
    }
}
