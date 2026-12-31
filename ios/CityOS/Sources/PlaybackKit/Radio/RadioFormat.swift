import Core
import Foundation

enum RadioFormat {
    static func schedule(_ show: RadioBroadcast, now: Date = .now) -> String {
        guard let start = show.startsAt else { return AppStrings.Buergerfunk.unknownTime }
        let time: String
        if let end = show.endsAt, end > start {
            time = (start..<end).formatted(.interval.hour().minute())
        } else {
            time = start.formatted(date: .omitted, time: .shortened)
        }
        let calendar = Calendar.autoupdatingCurrent
        if calendar.isDate(start, inSameDayAs: now) {
            return String(localized: "Today, \(time)", bundle: .module)
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(start, inSameDayAs: tomorrow) {
            return String(localized: "Tomorrow, \(time)", bundle: .module)
        }
        return [start.formatted(.dateTime.weekday().day().month(.abbreviated)), time].joined(separator: " · ")
    }

    static func episode(_ episode: RadioEpisode) -> String {
        let date = episode.published?.formatted(date: .abbreviated, time: .omitted)
        let duration = episode.duration.map {
            Duration.seconds($0).formatted(.units(allowed: [.minutes], width: .abbreviated))
        }
        return [date, duration].compactMap { $0 }.joined(separator: " · ")
    }

    static func clock(_ seconds: TimeInterval) -> String {
        Duration.seconds(seconds.rounded(.down)).formatted(.time(pattern: seconds >= 3600 ? .hourMinuteSecond : .minuteSecond))
    }

    static func programmeURL(_ value: String?) -> URL? {
        guard let value, var parts = URLComponents(string: value),
              let host = parts.host?.lowercased() else { return nil }
        if parts.scheme == "http" && (host == "www.buergerfunk-moers.de" || host == "buergerfunk-moers.de") {
            parts.scheme = "https"
        }
        return parts.scheme == "https" ? parts.url : nil
    }
}
