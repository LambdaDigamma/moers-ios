import Foundation
import UserNotifications
import XCTest
@testable import Core

nonisolated final class RadioScheduleTests: XCTestCase {
    @MainActor
    func testDecodesCityScheduleWithAndWithoutFractionalSeconds() async throws {
        let response = """
        {"message":"OK","data":[{
            "id":182,"uid":"example","title":"Bürgerfunk",
            "starts_at":"2026-12-31T19:04:00.000000Z","ends_at":"2026-12-31T19:56:00Z",
            "created_at":"2026-12-01T13:50:03.050000Z","updated_at":null
        }]}
        """
        let show = try XCTUnwrap(RadioService.decodeSchedule(Data(response.utf8)).first)
        XCTAssertEqual(show.startsAt, Date(timeIntervalSince1970: 1_798_743_840))
        XCTAssertEqual(show.endsAt, Date(timeIntervalSince1970: 1_798_746_960))
        XCTAssertNil(show.updatedAt)
        XCTAssertThrowsError(try RadioService.decodeSchedule(Data("{}".utf8)))
    }

    @MainActor
    func testReminderUsesExactInstantAndRejectsLateOrUndatedShows() async throws {
        // A broadcast just after midnight UTC must trigger on the preceding day.
        let start = try Date("2031-01-01T00:02:00Z", strategy: .iso8601)
        let reminder = start.addingTimeInterval(-300)
        var show = RadioBroadcast(id: 1, uid: "1", title: "Test", startsAt: start)
        let service = RadioService()
        let trigger = try XCTUnwrap(service.reminderTrigger(for: show, now: reminder.addingTimeInterval(-1)))
        XCTAssertFalse(trigger.repeats)
        XCTAssertEqual(Calendar(identifier: .gregorian).date(from: trigger.dateComponents), reminder)
        XCTAssertNil(service.reminderTrigger(for: show, now: reminder))
        XCTAssertNil(service.reminderTrigger(for: show, now: start))
        show.startsAt = nil
        XCTAssertNil(service.reminderTrigger(for: show, now: reminder.addingTimeInterval(-1)))
    }
}
