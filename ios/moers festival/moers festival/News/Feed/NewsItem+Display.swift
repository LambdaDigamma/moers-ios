//
//  NewsItem+Display.swift
//  moers festival
//

import Foundation

nonisolated extension NewsItem {

    /// The line below a title: when the item was published and where it comes from.
    var metaText: String {
        var parts: [String] = []
        if let publishedAt {
            parts.append(Self.dateText(for: publishedAt))
        }
        if kind == .instagram {
            parts.append("Instagram")
        }
        return parts.joined(separator: " · ")
    }

    /// A relative date within the last week, the day and month after that.
    static func dateText(for date: Date, now: Date = .now) -> String {
        let age = now.timeIntervalSince(date)
        if age >= 0, age < 7 * 24 * 60 * 60 {
            return date.formatted(.relative(presentation: .named))
        }
        if Calendar.current.isDate(date, equalTo: now, toGranularity: .year) {
            return date.formatted(.dateTime.day().month(.wide))
        }
        return date.formatted(.dateTime.day().month(.abbreviated).year())
    }

    /// The length of the clip, such as 0:34.
    var durationText: String? {
        guard let duration = video?.duration, duration > 0 else { return nil }
        return Duration.seconds(duration).formatted(.time(pattern: .minuteSecond))
    }

    var accessibilityText: String {
        [title.isEmpty ? image?.alt : title, metaText]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

}
