//
//  WatchEventRow.swift
//  moers festival Watch App
//
//  Created by Lennart Fischer on 22.03.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import SwiftUI

struct WatchEventRow: View {

    let event: WatchEvent

    var body: some View {

        VStack(alignment: .leading, spacing: 4) {

            Text(event.name)
                .font(.headline)
                .lineLimit(2)

            HStack(spacing: 4) {

                if event.isActive {
                    WatchLiveBadge()
                }

                if event.showsTime, let startDate = event.startDate {
                    if let endDate = event.endDate, endDate >= startDate, !event.isOpenEnd {
                        Text(startDate...endDate)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    } else {
                        Text(startDate, style: .time)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                if let location = event.locationName {
                    if event.showsTime && event.startDate != nil {
                        Text("·")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Text(location)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }
}
