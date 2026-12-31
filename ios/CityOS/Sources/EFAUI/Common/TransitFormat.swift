import EFAAPI
import Foundation

/// Timetables and user-entered times refer to the VRR service area.
enum TransitFormat {
    static let timeZone = ITDDateTime.timeZone
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    static func time(_ date: Date?) -> String {
        guard let date else { return "–" }
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = timeZone
        return date.formatted(style)
    }

    static func day(_ date: Date) -> String {
        var style = Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated)
        style.timeZone = timeZone
        return date.formatted(style)
    }

    static func duration(_ minutes: Int) -> String {
        Duration.seconds(max(0, minutes) * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    static func compactDuration(_ minutes: Int) -> String {
        guard minutes >= 60 else { return duration(minutes) }
        return Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }

    static func walkingDistance(_ meters: Int?) -> String? {
        guard let meters, meters > 0 else { return nil }
        return Measurement(value: Double(meters), unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .road))
    }

    static func changes(_ count: Int) -> String {
        switch count {
        case 0: String(localized: "Direct", bundle: .module)
        case 1: String(localized: "1 transfer", bundle: .module)
        default: String(localized: "\(count) transfers", bundle: .module)
        }
    }

    static func platform(_ name: String?, type: TransportType?) -> String? {
        guard let name = name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
        if name.count > 6 { return name }
        if type?.isBus == true {
            return String(localized: "Bay \(name)", bundle: .module)
        }
        return String(localized: "Platform \(name)", bundle: .module)
    }

    static func shortPlatform(_ name: String?, type: TransportType?) -> String? {
        guard let type, let number = name?.trimmingCharacters(in: .whitespacesAndNewlines),
              !number.isEmpty, number.count <= 6 else { return nil }
        return type.isBus ? String(localized: "Bay #\(number)", bundle: .module)
            : String(localized: "Plat. \(number)", bundle: .module)
    }

    static func delayMinutes(planned: Date?, expected: Date?) -> Int {
        guard let planned, let expected else { return 0 }
        return Int((expected.timeIntervalSince(planned) / 60).rounded())
    }

    static func delay(planned: Date?, expected: Date?) -> String? {
        let minutes = delayMinutes(planned: planned, expected: expected)
        guard minutes != 0 else { return nil }
        return minutes > 0 ? "+\(duration(minutes))" : "−\(duration(-minutes))"
    }
}
