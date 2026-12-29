import UserNotifications
import XCTest
@testable import RubbishFeature

@MainActor
final class RubbishBackgroundUpdateTests: XCTestCase {
    private let suite = UUID().uuidString
    private let center = MockNotificationCenter()
    private let calendar = RubbishPickupItem.collectionCalendar
    private let street = RubbishCollectionStreet(
        id: 225, street: "Donaustraße", residualWaste: 9, organicWaste: 7,
        paperWaste: 17, yellowBag: 7, greenWaste: 7, sweeperDay: "", year: 2027
    )
    private let refill = RubbishReminderSchedule.refillIdentifier

    override func tearDown() async throws {
        UserDefaults.standard.removePersistentDomain(forName: suite)
        try await super.tearDown()
    }

    func testBackgroundRefillAdvancesOneWarningThenRemovesItWhenAllDaysFit() async throws {
        let client = try makeClient()
        let service = makeService(client)
        var saved = street
        saved.year = 2026
        saved.paperWaste = 16
        service.register(saved)
        service.isEnabled = true
        service.remindersEnabled = true
        service.reminderHour = 18
        service.reminderMinute = 37
        let parking = UNNotificationRequest(identifier: "Parking-1", content: UNMutableNotificationContent(), trigger: nil)
        center.pendingNotifications = [parking]

        let installed = await service.refreshRemindersInBackground()
        XCTAssertTrue(installed)
        XCTAssertEqual(service.rubbishStreet, street)
        XCTAssertEqual(center.pendingNotifications.count, 61)
        let first = try warningDate()
        let unchanged = await service.refreshRemindersInBackground()
        XCTAssertTrue(unchanged)
        XCTAssertEqual(center.attemptedIdentifiers.count, 60)
        let calls = await client.requests
        XCTAssertEqual(calls.map(\.path), Array(repeating: [
            "/api/v2/rubbish/streets", "/api/v2/rubbish/streets/225/pickups"
        ], count: 2).flatMap { $0 })

        let advanced = await makeService(client, day: 2).refreshRemindersInBackground()
        XCTAssertTrue(advanced)
        XCTAssertGreaterThan(try warningDate(), first)
        XCTAssertEqual(center.pendingNotifications.count, 61)
        let complete = await makeService(client, day: 6).refreshRemindersInBackground()
        XCTAssertTrue(complete)
        XCTAssertFalse(center.pendingNotifications.contains { $0.identifier == refill })
        XCTAssertEqual(center.pendingNotifications.filter { $0.identifier == parking.identifier }.count, 1)
        XCTAssertEqual(center.pendingNotifications.count, 61)
        XCTAssertEqual(service.reminderHour, 18)
        XCTAssertEqual(service.reminderMinute, 37)
    }

    func testFailedReloadOrNotificationWriteKeepsThePreviousWarningUntilRetry() async throws {
        let initial = try await installPlan()
        let prior = center.pendingNotifications.map(\.identifier)
        for offline in [RubbishHTTPClient(streets: Data()), try makeClient(pickups: Data())] {
            let success = await makeService(offline, day: 6).refreshRemindersInBackground()
            XCTAssertFalse(success)
            XCTAssertEqual(center.pendingNotifications.map(\.identifier), prior)
            XCTAssertEqual(try warningDate(), initial)
        }
        let service = makeService(try makeClient(), day: 6)
        center.failNextAdd = true
        let failure = await service.refreshRemindersInBackground()
        XCTAssertFalse(failure)
        XCTAssertEqual(try warningDate(), initial)
        let attempts = center.attemptedIdentifiers.count
        let retry = await service.refreshRemindersInBackground()
        XCTAssertTrue(retry)
        XCTAssertEqual(center.attemptedIdentifiers.count, attempts + 1)
        XCTAssertFalse(center.pendingNotifications.contains { $0.identifier == refill })
    }

    func testChangedRangeCancelsOnlyOwnedRequestsAndPreservesPreference() async throws {
        _ = try await installPlan()
        let other = UNNotificationRequest(identifier: "Radio-1", content: UNMutableNotificationContent(), trigger: nil)
        center.pendingNotifications.append(other)
        var different = street
        different.streetAddition = "1-56"
        let client = RubbishHTTPClient(streets: try JSONEncoder().encode([different]))
        let service = makeService(client)
        let result = await service.refreshRemindersInBackground()
        XCTAssertTrue(result)
        XCTAssertEqual(center.pendingNotifications.map(\.identifier), [other.identifier])
        XCTAssertEqual(service.rubbishStreet, street)
        XCTAssertTrue(service.remindersEnabled)
        XCTAssertFalse(service.restoreCachedReminders())
        let paths = await client.requests.map(\.path)
        XCTAssertEqual(paths, ["/api/v2/rubbish/streets"])
    }

    func testCancellationStopsTheRemainingWritesAndDoesNotAdvanceTheWarning() async throws {
        let initial = try await installPlan()
        let service = makeService(try makeClient(), day: 2)
        let started = expectation(description: "The next collection is being added")
        var resume: CheckedContinuation<Void, Never>?
        center.beforeAdd = {
            await withCheckedContinuation { continuation in
                resume = continuation
                started.fulfill()
            }
        }
        let task = Task { await service.refreshRemindersInBackground() }
        await fulfillment(of: [started], timeout: 2)
        task.cancel()
        resume?.resume()
        let success = await task.value
        XCTAssertFalse(success)
        XCTAssertEqual(center.attemptedIdentifiers.count, 61)
        XCTAssertEqual(try warningDate(), initial)
    }

    func testDisabledRemindersNeverStartANetworkRequestOrRecreateAWarning() async throws {
        _ = try await installPlan()
        let client = try makeClient()
        let service = makeService(client)
        let removed = expectation(description: "The request to open the app was removed")
        center.removePendingExpectation = removed
        service.disableReminder()
        await fulfillment(of: [removed], timeout: 2)
        let success = await service.refreshRemindersInBackground()
        let requests = await client.requests
        XCTAssertFalse(success)
        XCTAssertTrue(requests.isEmpty)
        XCTAssertTrue(center.pendingNotifications.isEmpty)
    }

    private func warningDate() throws -> Date {
        let warnings = center.pendingNotifications.filter { $0.identifier == refill }
        XCTAssertEqual(warnings.count, 1)
        let trigger = try XCTUnwrap(warnings.first?.trigger as? UNCalendarNotificationTrigger)
        return try XCTUnwrap(calendar.date(from: trigger.dateComponents))
    }

    private func installPlan() async throws -> Date {
        let service = makeService(try makeClient())
        service.register(street)
        service.isEnabled = true
        service.remindersEnabled = true
        let success = await service.refreshRemindersInBackground()
        XCTAssertTrue(success)
        return try warningDate()
    }

    private func makeClient(pickups: Data? = nil) throws -> RubbishHTTPClient {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        let rows = try (1...65).map { day in
            let pickup = try XCTUnwrap(calendar.date(byAdding: .day, value: day, to: start))
            return ["type": "paper", "date": formatter.string(from: pickup)]
        }
        return RubbishHTTPClient(
            streets: try JSONEncoder().encode([street]),
            pickups: try pickups ?? JSONEncoder().encode(rows)
        )
    }

    private func makeService(_ client: RubbishHTTPClient, day: Int = 1) -> DefaultRubbishService {
        let now = calendar.date(from: DateComponents(year: 2027, month: 1, day: day))!
        return DefaultRubbishService(
            client: client, notificationCenter: center, userDefaults: UserDefaults(suiteName: suite)!, now: { now }
        )
    }
}
