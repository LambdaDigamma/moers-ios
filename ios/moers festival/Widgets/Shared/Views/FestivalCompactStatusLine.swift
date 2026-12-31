//
//  FestivalCompactStatusLine.swift
//  moers festival
//
//  Created by Lennart Fischer on 05.04.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

struct FestivalCompactStatusLine: View {
    let event: FestivalWidgetDisplayEvent
    let date: Date

    var body: some View {
        HStack(spacing: 5) {
            if event.status == .live {
                Text("LIVE").bold()
            } else if let start = event.accessoryStart(relativeTo: date) {
                Text(start).bold().monospacedDigit().layoutPriority(1)
            }
            if let venue = event.event.place?.name {
                Text(venue)
            }
        }
        .font(.caption)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}
