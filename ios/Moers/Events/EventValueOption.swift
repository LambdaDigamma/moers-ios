//
//  EventValueOption.swift
//  Moers
//

import Foundation
import Events

/// One value in a set of the filter, such as a single category or venue.
nonisolated struct EventValueOption: EventFilterOption {
    let title: String
    let value: String
    let values: WritableKeyPath<EventFilter, Set<String>> & Sendable

    func isSelected(in filter: EventFilter) -> Bool {
        filter[keyPath: values].contains(value)
    }

    func toggle(in filter: inout EventFilter) {
        filter[keyPath: values].toggle(value)
    }
}

nonisolated extension EventValueOption {
    static func category(_ name: String) -> EventValueOption {
        EventValueOption(title: name, value: name, values: \.categories)
    }

    static func venue(_ name: String) -> EventValueOption {
        EventValueOption(title: name, value: name, values: \.venues)
    }

    static func organizer(_ name: String) -> EventValueOption {
        EventValueOption(title: name, value: name, values: \.organizers)
    }

    static func attendanceMode(_ mode: String) -> EventValueOption {
        EventValueOption(title: EventAttendanceMode.title(for: mode), value: mode, values: \.attendanceModes)
    }
}
