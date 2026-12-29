import RubbishFeature
import UserNotifications
import XCTest
@testable import Moers

@MainActor
final class RubbishBackgroundRefreshTests: XCTestCase {
    private let service = RubbishPickerService()
    private let calendar = RubbishPickupItem.collectionCalendar
    private let street = RubbishCollectionStreet(
        id: 225, street: "Donaustraße", residualWaste: 9, organicWaste: 7, paperWaste: 17,
        yellowBag: 7, greenWaste: 7, sweeperDay: "", year: 2027
    )

    func testHostAllowsTheRegisteredRefreshTask() async throws {
        let modes = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String])
        let allowed = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String])
        XCTAssertTrue(modes.contains("fetch"))
        XCTAssertTrue(allowed.contains(RubbishBackgroundRefresh.identifier))
    }

    func testNextAttemptStartsOnTheNextBerlinDayIncludingClockChanges() async throws {
        service.register(street)
        var dates: [Date] = []
        let refresh = RubbishBackgroundRefresh(service: service, authorization: { .provisional }) { date in
            if let date { dates.append(date) }
        }
        for (year, month, day, hours) in [(2026, 12, 31, 24), (2027, 3, 28, 23), (2027, 10, 31, 25)] {
            let start = try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day)))
            await refresh.scheduleNext(now: start.addingTimeInterval(3600))
            XCTAssertEqual(dates.last, start.addingTimeInterval(TimeInterval(hours * 3600)))
        }
        XCTAssertEqual(dates.count, 3)
    }

    func testMissingConsentAddressOrPreferenceCancelsWithoutFetching() async {
        var status: UNAuthorizationStatus = .authorized
        var cancellations = 0
        var completions: [Bool] = []
        let refresh = RubbishBackgroundRefresh(service: service, authorization: { status }) { date in
            XCTAssertNil(date)
            cancellations += 1
        }
        service.backgroundRefresh = { XCTFail("No background fetch expected"); return false }
        await refresh.start { completions.append($0) }.value
        service.register(street)
        service.isEnabled = false
        await refresh.start { completions.append($0) }.value
        service.isEnabled = true
        service.remindersEnabled = false
        await refresh.start { completions.append($0) }.value
        service.remindersEnabled = true
        for permission in [UNAuthorizationStatus.denied, .notDetermined] {
            status = permission
            await refresh.start { completions.append($0) }.value
        }
        XCTAssertEqual(cancellations, 5)
        XCTAssertEqual(completions, Array(repeating: true, count: 5))
        XCTAssertTrue(service.remindersEnabled)
        XCTAssertEqual(service.rubbishStreet, street)
    }

    func testRetryIsScheduledBeforeWorkAndCompletionReportsTheWriteResult() async {
        service.register(street)
        var events: [String] = []
        let refresh = RubbishBackgroundRefresh(service: service, authorization: { .authorized }) { date in
            XCTAssertNotNil(date)
            events.append("submit")
        }
        for result in [false, true] {
            service.backgroundRefresh = {
                events.append("refresh")
                return result
            }
            await refresh.start { events.append("complete \($0)") }.value
        }
        XCTAssertEqual(events, ["submit", "refresh", "complete false", "submit", "refresh", "complete true"])
    }

    func testExpirationCancelsWorkAndCompletesOnce() async {
        service.register(street)
        let started = expectation(description: "Fetch in progress")
        var completions: [Bool] = []
        let refresh = RubbishBackgroundRefresh(service: service, authorization: { .authorized }) { _ in }
        service.backgroundRefresh = {
            started.fulfill()
            do {
                try await Task.sleep(for: .seconds(5))
                XCTFail("Task should have expired")
            } catch {
                XCTAssertTrue(Task.isCancelled)
            }
            return true
        }
        let work = refresh.start { completions.append($0) }
        await fulfillment(of: [started], timeout: 2)
        work.cancel()
        await work.value
        XCTAssertEqual(completions, [false])
    }
}
