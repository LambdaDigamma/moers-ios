import Core
import Foundation

/// A contributor can enter text such as “by appointment”. A missing day has no published hours.
nonisolated public struct PlaceOpeningHours: Sendable {
    public let weekday: Int?
    public let day: String
    public let hours: String
}

nonisolated public extension Entry {
    var publishedOpeningHours: [PlaceOpeningHours] {
        func row(_ weekday: Int?, _ value: String?, _ day: @autoclosure () -> String) -> PlaceOpeningHours? {
            guard let hours = value?.trimmingCharacters(in: .whitespacesAndNewlines), !hours.isEmpty else { return nil }
            return PlaceOpeningHours(weekday: weekday, day: day(), hours: hours)
        }
        // Gregorian weekday numbers start with Sunday. The map shows Monday first.
        return [
            row(2, monday, String(localized: "Monday", bundle: .module)),
            row(3, tuesday, String(localized: "Tuesday", bundle: .module)),
            row(4, wednesday, String(localized: "Wednesday", bundle: .module)),
            row(5, thursday, String(localized: "Thursday", bundle: .module)),
            row(6, friday, String(localized: "Friday", bundle: .module)),
            row(7, saturday, String(localized: "Saturday", bundle: .module)),
            row(1, sunday, String(localized: "Sunday", bundle: .module)),
            row(nil, other, String(localized: "Sunday and Holidays", bundle: .module)),
            row(nil, openingHoursNote, String(localized: "Other", bundle: .module))
        ].compactMap { $0 }
    }
}
