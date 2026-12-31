import EFAAPI
import Foundation

struct TripSearchOptions {
    /// Resolve "now" each time the passenger searches or pulls to refresh.
    var date: TripDate?
    var configuration = TripRequest.Configuration()

    var title: String {
        guard let date else { return String(localized: "Leave now", bundle: .module) }
        let time = TransitFormat.time(date.date)
        let when = TransitFormat.calendar.isDateInToday(date.date) ? time : "\(TransitFormat.day(date.date)) · \(time)"
        switch date {
        case .departure: return String(localized: "Leave at \(when)", bundle: .module)
        case .arrival: return String(localized: "Arrive by \(when)", bundle: .module)
        }
    }

    var hasFilters: Bool { configuration != .init() }
}
