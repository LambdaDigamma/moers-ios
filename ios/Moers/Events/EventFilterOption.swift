//
//  EventFilterOption.swift
//  Moers
//
//  Created by Codex on 28.06.26.
//

import Foundation

/// One choice in an `EventFilter` that a person switches on or off.
nonisolated protocol EventFilterOption: Sendable {
    var title: String { get }

    func isSelected(in filter: EventFilter) -> Bool
    func toggle(in filter: inout EventFilter)
}
