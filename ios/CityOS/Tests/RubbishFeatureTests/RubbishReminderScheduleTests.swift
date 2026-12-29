import UserNotifications
import XCTest
@testable import RubbishFeature

@MainActor
final class RubbishReminderScheduleTests: XCTestCase {
    private let calendar = RubbishPickupItem.collectionCalendar

    func testEveryMonthStartsWithAReminderOnThePreviousBerlinDay() async throws {
        let currentDate = try date(2026, 12, 1)
        for year in 2027...2028 {
            for month in 1...12 {
                let pickup = try date(year, month, 1)
                let schedule = RubbishReminderSchedule(
                    items: [RubbishPickupItem(date: pickup, type: .organic)], hour: 18, minute: 37
                )
                let request = try XCTUnwrap(schedule.requests(now: currentDate, otherPending: 0).first)
                let trigger = try XCTUnwrap(request.trigger as? UNCalendarNotificationTrigger)
                let parts = trigger.dateComponents
                XCTAssertEqual(parts.timeZone?.identifier, "Europe/Berlin")
                XCTAssertEqual(parts.hour, 18)
                XCTAssertEqual(parts.minute, 37)
                let reminder = try XCTUnwrap(calendar.date(from: parts))
                let nextDay = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: reminder))
                XCTAssertEqual(calendar.startOfDay(for: nextDay), pickup)
            }
        }
    }

    func testCombinesAllTypesForOneDayAndSkipsElapsedReminders() async throws {
        let date = try date(2027, 3, 8)
        let tomorrow = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: date))
        var items = [RubbishWasteType.organic, .paper, .cuttings, .organic].map {
            RubbishPickupItem(date: tomorrow, type: $0)
        }
        items.append(RubbishPickupItem(date: date, type: .plastic))
        let schedule = RubbishReminderSchedule(items: items, hour: 20, minute: 0)
        let requests = schedule.requests(now: date, otherPending: 0)
        XCTAssertEqual(requests.count, 1)
        let body = try XCTUnwrap(requests.first?.content.body)
        for type in [RubbishWasteType.organic, .paper, .cuttings] {
            XCTAssertEqual(body.components(separatedBy: type.title).count, 2)
        }
        let fireDate = try XCTUnwrap(calendar.date(bySettingHour: 20, minute: 0, second: 0, of: date))
        XCTAssertTrue(schedule.requests(now: fireDate, otherPending: 0).isEmpty)
    }

    func testNearestDatesFirstWithRoomForOtherFeaturesAndReplenishment() async throws {
        let start = try date(2027, 1, 1)
        let items = try (1...95).reversed().map { offset in
            let day = try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: start))
            return RubbishPickupItem(date: day, type: .residual)
        }
        let schedule = RubbishReminderSchedule(items: items, hour: 20, minute: 0)
        let requests = schedule.requests(now: start, otherPending: 0)
        XCTAssertEqual(requests.count, 60)
        XCTAssertEqual(Set(requests.map(\.identifier)).count, 60)
        XCTAssertEqual(requests.last?.identifier, RubbishReminderSchedule.refillIdentifier)
        let limited = schedule.requests(now: start, otherPending: 62)
        XCTAssertEqual(limited.map(\.identifier), [requests[0].identifier, RubbishReminderSchedule.refillIdentifier])
        XCTAssertEqual(schedule.requests(now: start, otherPending: 63).map(\.identifier), [requests[0].identifier])
        XCTAssertTrue(schedule.requests(now: start, otherPending: 64).isEmpty)
        XCTAssertTrue(schedule.requests(now: start, otherPending: 65).isEmpty)
        let trigger = try XCTUnwrap(limited.first?.trigger as? UNCalendarNotificationTrigger)
        let first = try XCTUnwrap(calendar.date(from: trigger.dateComponents))
        XCTAssertEqual(calendar.startOfDay(for: first), start)
        let nextDay = try date(2027, 1, 2)
        let refreshed = schedule.requests(now: nextDay, otherPending: 0)
        XCTAssertEqual(refreshed.count, 60)
        XCTAssertEqual(refreshed.first?.identifier, requests[1].identifier)
        XCTAssertEqual(refreshed.last?.identifier, requests.last?.identifier)
        XCTAssertGreaterThan(try fireDate(refreshed[59]), try fireDate(requests[59]))
        let last = try fireDate(requests[58])
        XCTAssertGreaterThan(try fireDate(requests[59]), last)
        XCTAssertLessThan(try fireDate(requests[59]), try fireDate(refreshed[58]))
    }

    func testRefillOnlyWhenAnotherFutureDayWouldBeLost() async throws {
        let start = try date(2027, 1, 1)
        let items = try (1...61).map { offset in
            let day = try XCTUnwrap(calendar.date(byAdding: .day, value: 3 * offset, to: start))
            return RubbishPickupItem(date: day, type: .paper)
        }
        let schedule = RubbishReminderSchedule(items: items + [items[0]], hour: 18, minute: 37)
        let plan = schedule.requests(now: start, otherPending: 4)
        let refill = try XCTUnwrap(plan.last)
        XCTAssertEqual(refill.identifier, RubbishReminderSchedule.refillIdentifier)
        XCTAssertTrue(refill.content.body.contains("Mein Moers"))
        let dayBeforeMissingReminder = try XCTUnwrap(calendar.date(byAdding: .day, value: -2, to: items[59].date))
        let expected = try XCTUnwrap(calendar.date(bySettingHour: 18, minute: 37, second: 0, of: dayBeforeMissingReminder))
        XCTAssertEqual(try fireDate(refill), expected)

        let full = schedule.requests(now: try fireDate(plan[0]), otherPending: 4)
        XCTAssertEqual(full.count, 60)
        XCTAssertFalse(full.contains { $0.identifier == RubbishReminderSchedule.refillIdentifier })
        XCTAssertTrue(schedule.requests(now: try date(2028, 1, 1), otherPending: 0).isEmpty)
    }

    func testRefillRespectsBerlinDayAcrossClockChanges() async throws {
        for (month, changeDay, hours) in [(3, 28, 23), (10, 31, 25)] {
            let change = try date(2027, month, changeDay)
            let dates = try [-2, 1, 2].map {
                let pickup = try XCTUnwrap(calendar.date(byAdding: .day, value: $0, to: change))
                return RubbishPickupItem(date: pickup, type: .organic)
            }
            let schedule = RubbishReminderSchedule(items: dates, hour: 20, minute: 15)
            let plan = schedule.requests(now: try date(2027, month, 1), otherPending: 62)
            let warning = try fireDate(XCTUnwrap(plan.last))
            let parts = calendar.dateComponents([.month, .day, .hour, .minute], from: warning)
            let missing = try XCTUnwrap(calendar.date(bySettingHour: 20, minute: 15, second: 0, of: change))
            XCTAssertEqual(missing.timeIntervalSince(warning), TimeInterval(hours * 3600))
            XCTAssertEqual(parts.day, changeDay - 1)
            XCTAssertEqual(parts.month, month)
            XCTAssertEqual(parts.hour, 20)
            XCTAssertEqual(parts.minute, 15)
        }
    }

    private func fireDate(_ request: UNNotificationRequest) throws -> Date {
        let trigger = try XCTUnwrap(request.trigger as? UNCalendarNotificationTrigger)
        XCTAssertFalse(trigger.repeats)
        XCTAssertEqual(trigger.dateComponents.timeZone?.identifier, "Europe/Berlin")
        return try XCTUnwrap(calendar.date(from: trigger.dateComponents))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day)))
    }
}
