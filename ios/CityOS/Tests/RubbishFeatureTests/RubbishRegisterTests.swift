import UserNotifications
import XCTest
@testable import RubbishFeature

@MainActor
final class RubbishRegisterTests: XCTestCase {
    private let suite = UUID().uuidString
    private let center = MockNotificationCenter()
    private let street = RubbishCollectionStreet(
        id: 225, street: "Donaustraße", residualWaste: 9, organicWaste: 7,
        paperWaste: 17, yellowBag: 7, greenWaste: 7, sweeperDay: "", year: 2027
    )
    private let pickups = Data(#"[{"date":"2027-01-06","type":"paper"},{"date":"2027-01-08","type":"organic"}]"#.utf8)

    override func tearDown() async throws {
        UserDefaults.standard.removePersistentDomain(forName: suite)
        try await super.tearDown()
    }

    func testStableIDAllowsNewToursButNeverSubstitutesAnotherRange() async {
        var saved = street
        saved.year = 2026
        saved.paperWaste = 16
        XCTAssertEqual(saved.currentMatch(in: [street]), street)

        saved.street = "Rheinberger Straße"
        saved.streetAddition = "103-367,104-310"
        saved.id = 763
        var replacement = saved
        replacement.id = 1054
        replacement.streetAddition = "103-367,106-310"
        var adjacent = saved
        adjacent.id = 762
        adjacent.streetAddition = "1-101,2-104"
        XCTAssertNil(saved.currentMatch(in: [replacement, adjacent]))
        replacement.id = saved.id
        XCTAssertNil(saved.currentMatch(in: [replacement]))
        XCTAssertNil(saved.currentMatch(in: [saved, replacement]))

        saved.id = 1057
        saved.street = "Asberger Straße"
        saved.streetAddition = "Jan 56"
        replacement = saved
        replacement.streetAddition = "1-56"
        XCTAssertNil(saved.currentMatch(in: [replacement]))
        replacement = saved
        replacement.id = 999
        XCTAssertNil(saved.currentMatch(in: [replacement]))
    }

    func testWidgetRejectsExpiredStreetBeforeLoadingItsPickups() async throws {
        var expired = street
        expired.year = 2026
        expired.id = 763
        let client = RubbishHTTPClient(streets: try JSONEncoder().encode([expired, street]))
        let service = makeService(client)
        service.register(expired)
        do {
            _ = try await service.loadRubbishPickupItems(for: expired)
            XCTFail("An expired address must require a selection")
        } catch RubbishLoadingError.noStreetConfigured {}
        let requests = await client.requests
        XCTAssertEqual(requests.map(\.path), ["/api/v2/rubbish/streets"])
        XCTAssertTrue(try XCTUnwrap(requests.first).queryItems.isEmpty)
        XCTAssertEqual(service.rubbishStreet, expired)
    }

    func testEmptyRegisterLeavesTheCompleteSavedSelectionIntact() async throws {
        let service = makeService(RubbishHTTPClient(streets: Data("[]".utf8)))
        service.register(street)
        do {
            _ = try await service.loadRubbishCollectionStreets()
            XCTFail("An empty register cannot verify a street")
        } catch RubbishLoadingError.noYearData {}
        XCTAssertEqual(service.rubbishStreet, street)
    }

    func testPartialAddRetriesOnlyMissingRequestsOfflineAndExpiresNextBerlinDay() async throws {
        let foreign = UNNotificationRequest(identifier: "Parking-1", content: UNMutableNotificationContent(), trigger: nil)
        let old = UNNotificationRequest(
            identifier: "RubbishReminder-31-12-2026-paper", content: UNMutableNotificationContent(), trigger: nil
        )
        center.pendingNotifications = [foreign, old]
        center.failNextAdd = true
        let client = RubbishHTTPClient(streets: try JSONEncoder().encode([street]), pickups: pickups)
        let service = makeService(client)
        service.register(street)
        _ = try await service.loadRubbishCollectionStreets()
        center.addRequestExpectation = expectation(description: "Second reminder added")
        service.registerNotifications(at: 18, minute: 37)
        await fulfillment(of: [center.addRequestExpectation!], timeout: 2)
        let initialRequests = await client.requests
        XCTAssertEqual(initialRequests.map(\.path), ["/api/v2/rubbish/streets", "/api/v2/rubbish/streets/225/pickups"])
        XCTAssertEqual(center.removedIdentifiers, [old.identifier])
        XCTAssertEqual(center.attemptedIdentifiers.count, 2)
        XCTAssertEqual(center.pendingNotifications.count, 2)

        let offline = RubbishHTTPClient(streets: Data())
        let restored = makeService(offline)
        center.addRequestExpectation = expectation(description: "Missing reminder restored without network")
        XCTAssertTrue(restored.restoreCachedReminders())
        await fulfillment(of: [center.addRequestExpectation!], timeout: 2)
        XCTAssertEqual(center.attemptedIdentifiers.count, 3)
        XCTAssertEqual(center.attemptedIdentifiers.last, center.attemptedIdentifiers.first)
        XCTAssertEqual(center.pendingNotifications.count, 3)
        XCTAssertTrue(center.pendingNotifications.contains(where: { $0.identifier == foreign.identifier }))
        let offlineRequests = await offline.requests
        XCTAssertTrue(offlineRequests.isEmpty)
        XCTAssertFalse(makeService(offline, day: 2).restoreCachedReminders())
    }

    func testDisablingDuringAnAddRemovesItsLateResult() async throws {
        let service = makeService(RubbishHTTPClient(streets: try JSONEncoder().encode([street]), pickups: pickups))
        service.register(street)
        let started = expectation(description: "Notification add suspended")
        var resume: CheckedContinuation<Void, Never>?
        center.beforeAdd = {
            await withCheckedContinuation { continuation in
                resume = continuation
                started.fulfill()
            }
        }
        service.registerNotifications(at: 18, minute: 37)
        await fulfillment(of: [started], timeout: 2)
        center.removePendingExpectation = expectation(description: "Late notification removed")
        service.disableReminder()
        resume?.resume()
        await fulfillment(of: [center.removePendingExpectation!], timeout: 2)
        XCTAssertTrue(center.pendingNotifications.isEmpty)
        XCTAssertEqual(center.attemptedIdentifiers.count, 1)
        XCTAssertFalse(service.restoreCachedReminders())
    }

    func testDeferredReselectionDoesNotRestoreThePreviousStreetReminders() async throws {
        let initial = makeService(RubbishHTTPClient(streets: try JSONEncoder().encode([street]), pickups: pickups))
        initial.register(street)
        center.addRequestExpectation = expectation(description: "Previous schedule installed")
        center.addRequestExpectation?.expectedFulfillmentCount = 2
        initial.registerNotifications(at: 18, minute: 37)
        await fulfillment(of: [center.addRequestExpectation!], timeout: 2)

        var changed = street
        changed.streetAddition = "1-56"
        let client = RubbishHTTPClient(streets: try JSONEncoder().encode([changed]), pickups: pickups)
        let relaunched = makeService(client)
        let register = try await relaunched.loadRubbishCollectionStreets()
        XCTAssertNil(relaunched.rubbishStreet?.currentMatch(in: register))
        center.removePendingExpectation = expectation(description: "Unverified reminders removed")
        relaunched.invalidateRubbishReminderNotifications()
        await fulfillment(of: [center.removePendingExpectation!], timeout: 2)

        // The user deferred the new range. The next activation must not use the old snapshot.
        center.removePendingExpectation = expectation(description: "Still waiting for confirmation")
        relaunched.refreshRemindersIfEnabled()
        await fulfillment(of: [center.removePendingExpectation!], timeout: 2)
        XCTAssertTrue(center.pendingNotifications.isEmpty)
        XCTAssertEqual(relaunched.rubbishStreet, street)
        XCTAssertEqual(relaunched.reminderMinute, 37)
        let requests = await client.requests
        XCTAssertEqual(requests.map(\.path), ["/api/v2/rubbish/streets"])
    }

    private func makeService(_ client: RubbishHTTPClient, day: Int = 1) -> DefaultRubbishService {
        let date = RubbishPickupItem.collectionCalendar.date(from: DateComponents(year: 2027, month: 1, day: day))!
        return DefaultRubbishService(
            client: client, notificationCenter: center, userDefaults: UserDefaults(suiteName: suite)!, now: { date }
        )
    }
}
