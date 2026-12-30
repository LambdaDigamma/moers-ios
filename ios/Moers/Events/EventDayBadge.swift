import Events
import Foundation

nonisolated struct EventDayBadge {
    let weekday: String
    let day: String
    let month: String

    init?(event: Event, calendar: Calendar) {
        guard event.showsDateComponent, let start = event.startDate else { return nil }
        weekday = EventPresentation.dateString(start, template: "EEE", calendar: calendar)
        day = EventPresentation.dateString(start, template: "d", calendar: calendar)
        month = EventPresentation.dateString(start, template: "MMM", calendar: calendar)
    }
}
