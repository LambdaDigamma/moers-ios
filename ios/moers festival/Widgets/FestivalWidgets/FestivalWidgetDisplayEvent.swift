//
//  FestivalWidgetDisplayEvent.swift
//  moers festival
//
//  Created by Lennart Fischer on 05.04.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation
import SwiftUI
import WidgetKit

struct FestivalWidgetDisplayEvent: Identifiable, Hashable, Sendable {

    let event: FestivalWidgetEvent
    let status: FestivalWidgetStatus

    var id: Int { event.id }

    /// Avoid displaying a midnight start for a date-only programme announcement.
    func accessoryStart(relativeTo date: Date, compact: Bool = false) -> String? {
        guard let start = event.startDate, event.extras?.scheduleDisplay != .hidden else { return nil }
        let sameDay = Calendar.current.isDate(start, inSameDayAs: date)
        if !event.showsTimeComponent || (compact && !sameDay) {
            return start.formatted(.dateTime.day().month(.abbreviated))
        }
        if sameDay {
            return start.formatted(.dateTime.hour().minute())
        }
        let day = start.formatted(.dateTime.day().month(.defaultDigits))
        return "\(day) \(start.formatted(.dateTime.hour().minute()))"
    }
}
