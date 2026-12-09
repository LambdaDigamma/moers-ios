//
//  EventFlagOption.swift
//  Moers
//

import Foundation

/// An on/off switch of the filter.
nonisolated struct EventFlagOption: EventFilterOption {
    let title: String
    let flag: WritableKeyPath<EventFilter, Bool> & Sendable

    func isSelected(in filter: EventFilter) -> Bool {
        filter[keyPath: flag]
    }

    func toggle(in filter: inout EventFilter) {
        filter[keyPath: flag].toggle()
    }
}

nonisolated extension EventFlagOption {
    static let favorites = EventFlagOption(title: String(localized: "Favorites"), flag: \.onlyFavorites)
    static let withImages = EventFlagOption(title: String(localized: "With Images"), flag: \.onlyWithImages)
    static let free = EventFlagOption(title: String(localized: "Free"), flag: \.onlyFree)
}
