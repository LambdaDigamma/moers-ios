//
//  WatchEventDetailView.swift
//  moers festival Watch App
//
//  Created by Lennart Fischer on 22.03.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import SwiftUI

struct WatchEventDetailView: View {

    let event: WatchEvent

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 8) {

                Text(event.name)
                    .font(.headline)

                if event.isActive {
                    WatchLiveBadge()
                }

                // Time
                if event.showsTime, let startDate = event.startDate {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                        if let endDate = event.endDate, endDate >= startDate, !event.isOpenEnd {
                            Text(startDate...endDate)
                        } else {
                            Text(startDate, style: .time)
                            if event.isOpenEnd {
                                Text("(open end)")
                            }
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                // Date
                if event.programEvent.scheduleDisplay != .hidden, let startDate = event.startDate {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                        Text(startDate, style: .date)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                // Venue
                if let location = event.locationName {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.circle")
                        Text(location)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                // Description
                if !event.description.isEmpty {
                    Divider()
                    Text(event.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Detail")
        .navigationBarTitleDisplayMode(.inline)
    }
}
