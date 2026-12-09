//
//  EventQuickFilter.swift
//  Moers
//
//  Created by Codex on 28.06.26.
//

import Foundation
import Events

/// A filter option offered as a chip above the event list.
nonisolated struct EventQuickFilter: Identifiable {
    /// Stable name; the chip's accessibility identifier ends with it.
    let id: String
    let systemImageName: String
    let option: any EventFilterOption

    var title: String { option.title }
}

nonisolated extension EventQuickFilter: Hashable {
    static func == (lhs: EventQuickFilter, rhs: EventQuickFilter) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

nonisolated extension EventQuickFilter {
    static let today = date(.today, id: "today", systemImageName: "sun.max")
    static let tomorrow = date(.tomorrow, id: "tomorrow", systemImageName: "calendar")
    static let nextSevenDays = date(.nextSevenDays, id: "nextSevenDays", systemImageName: "calendar.badge.clock")
    static let weekend = date(.weekend, id: "weekend", systemImageName: "sparkles")
    static let withImages = EventQuickFilter(id: "withImages", systemImageName: "photo", option: EventFlagOption.withImages)
    static let favorites = EventQuickFilter(id: "favorites", systemImageName: "heart", option: EventFlagOption.favorites)
    static let free = EventQuickFilter(id: "free", systemImageName: "tag", option: EventFlagOption.free)
    static let online = EventQuickFilter(
        id: "online",
        systemImageName: "video",
        option: EventValueOption(
            title: String(localized: "Online"),
            value: EventAttendanceMode.online.rawValue,
            values: \.attendanceModes
        )
    )

    static let all = [today, tomorrow, nextSevenDays, weekend, withImages, favorites, free, online]

    private static func date(_ scope: EventDateScope, id: String, systemImageName: String) -> EventQuickFilter {
        EventQuickFilter(
            id: id,
            systemImageName: systemImageName,
            option: EventDateScopeOption(scope: scope, clearsWhenSelected: true)
        )
    }
}
