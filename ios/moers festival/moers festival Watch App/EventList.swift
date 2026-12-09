//
//  EventList.swift
//  moers festival Watch App
//
//  Created by Lennart Fischer on 14.04.23.
//  Copyright © 2023 Code for Niederrhein. All rights reserved.
//

import SwiftUI

struct EventList: View {

    @StateObject private var viewModel = WatchTimetableViewModel()

    var body: some View {

        NavigationStack {

            VStack(spacing: 0) {

                if viewModel.isLoading && viewModel.dates.isEmpty {
                    Spacer()
                    ProgressView("Loading...")
                    Spacer()
                } else if let errorMessage = viewModel.errorMessage, viewModel.dates.isEmpty {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.title3)
                        Text(errorMessage)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundColor(.secondary)
                    Spacer()
                } else if viewModel.dates.isEmpty {
                    Spacer()
                    Text("No events")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {

                    WatchDaySelector(
                        selectedDate: viewModel.selectedDate,
                        dates: viewModel.dates,
                        onSelectDate: { viewModel.selectDate($0) }
                    )
                    .padding(.bottom, 4)

                    let events = viewModel.eventsForSelectedDay

                    if events.isEmpty {
                        Spacer()
                        Text("No events on this day")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    } else {
                        List(events, id: \.id) { event in
                            NavigationLink(value: event) {
                                WatchEventRow(event: event)
                            }
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("Events")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: WatchEvent.self) { event in
                WatchEventDetailView(event: event)
            }
        }
        .task {
            await viewModel.load()
        }
        .refreshable {
            await viewModel.load(revalidating: true)
        }
    }
}
