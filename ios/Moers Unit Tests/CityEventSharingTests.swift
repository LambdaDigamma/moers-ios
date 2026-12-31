import AppIntents
import Events
import FactoryKit
import UIKit
import XCTest
@testable import Moers

@MainActor
final class CityEventSharingTests: XCTestCase {
    func testUniversalLinkAndSystemURLReferToTheSameEventDetail() async throws {
        guard #available(iOS 18.4, *) else { throw XCTSkip("Requires UIKit App Intents support") }
        let event = Event(id: 76, name: "Lesung", url: "https://moers.de/lesung", startDate: Date())
        let entity = CityEventEntity(event)
        let url = try XCTUnwrap(entity.link)
        let represented = await entity.urlRepresentation
        XCTAssertEqual(represented, url)
        XCTAssertEqual(url.absoluteString, "https://moers.app/events/76")
        XCTAssertEqual(entity.website?.host(), "moers.de")
        XCTAssertNil(CityEventEntity.eventID(in: url.appending(path: "edit")))
        XCTAssertNil(CityEventEntity.eventID(in: try XCTUnwrap(URL(string: "https://example.org/events/76"))))

        let original = Container.shared.eventService()
        defer { Container.shared.eventService.register { original } }
        let service = StaticEventService(events: .success([event]))
        Container.shared.eventService.register { service }
        let coordinator = ApplicationCoordinator()
        let activity = NSUserActivity(activityType: NSUserActivityTypeBrowsingWeb)
        activity.webpageURL = url
        coordinator.handle(userActivity: activity)
        let navigation = coordinator.currentEvents.navigationController
        for _ in 0..<40 where navigation.viewControllers.count == 1 {
            try await Task.sleep(for: .milliseconds(25))
        }
        let detail = try XCTUnwrap(navigation.topViewController as? EventDetailViewController)
        XCTAssertEqual(detail.view.appEntityIdentifier, EntityIdentifier(for: CityEventEntity.self, identifier: event.id))
    }

    func testCalendarFilePreservesThePublishedBytesAndHidesPrivateTimes() async throws {
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: "2027-01-03T11:00:00Z"))
        let calendar = [
            "BEGIN:VCALENDAR", "VERSION:2.0", "BEGIN:VEVENT", "UID:76@moers.app",
            "DTSTART:20270103T110000Z", "DTEND:20270103T120000Z", "SUMMARY:Lesung",
            "END:VEVENT", "END:VCALENDAR", ""
        ].joined(separator: "\r\n")
        let data = Data(calendar.utf8)
        let inline = "data:text/calendar;charset=utf8;base64," + data.base64EncodedString()
        var event = Event(id: 76, name: "Lesung", calendarURL: inline, startDate: start, endDate: start.addingTimeInterval(3600))
        let action = GetEventCalendarFileIntent()
        action.event = CityEventEntity(event)
        XCTAssertNil(action.event.calendarLink)
        let result = try await action.perform()
        let file = try XCTUnwrap(result.value)
        XCTAssertEqual(file.data, data)
        XCTAssertEqual(file.filename, "Mein-Moers-76.ics")
        event.extras = EventExtras(scheduleDisplay: .date)
        XCTAssertNil(CityEventEntity(event).calendarFileData)
        event.extras = EventExtras(scheduleDisplay: .hidden)
        action.event = CityEventEntity(event)
        do {
            _ = try await action.perform()
            XCTFail("An attachment must not reveal a hidden date")
        } catch CityIntentError.noCalendarFile {}
        event.extras = nil
        event.calendarURL = "data:text/calendar;base64,AAAA"
        XCTAssertNil(CityEventEntity(event).calendarFileData)
        event.calendarURL = "data:text/plain;base64," + data.base64EncodedString()
        XCTAssertNil(CityEventEntity(event).calendarFileData)
    }
}
