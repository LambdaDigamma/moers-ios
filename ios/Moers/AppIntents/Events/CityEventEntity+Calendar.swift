import Foundation

extension CityEventEntity {
    /// The public feed can include an inline iCalendar attachment instead of an HTTPS link.
    /// Keep the publisher's bytes, including time zone information. Do not expose hidden times.
    var calendarFileData: Data? {
        guard start != nil, let url = event.calendarURL, let comma = url.firstIndex(of: ",") else { return nil }
        let components = url[..<comma].lowercased().split(separator: ";")
        guard components.first == "data:text/calendar", components.last == "base64",
              let data = Data(base64Encoded: String(url[url.index(after: comma)...])),
              let calendar = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              calendar.hasPrefix("BEGIN:VCALENDAR"), calendar.hasSuffix("END:VCALENDAR"),
              calendar.contains("BEGIN:VEVENT"), calendar.contains("END:VEVENT"),
              !event.isOpenEnd || !calendar.contains("\nDTEND") else { return nil }
        return data
    }
}
