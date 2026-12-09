//
//  EventDateScopeOption.swift
//  Moers
//

import Foundation

nonisolated struct EventDateScopeOption: EventFilterOption {
    let scope: EventDateScope
    /// Whether choosing the selected scope again returns to all dates.
    var clearsWhenSelected = false

    var title: String { scope.title }

    func isSelected(in filter: EventFilter) -> Bool {
        filter.dateScope == scope
    }

    func toggle(in filter: inout EventFilter) {
        filter.dateScope = clearsWhenSelected && isSelected(in: filter) ? .all : scope
    }
}
