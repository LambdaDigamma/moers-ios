//
//  WatchDaySelector.swift
//  moers festival Watch App
//
//  Created by Lennart Fischer on 22.03.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import SwiftUI

struct WatchDaySelector: View {

    let selectedDate: Date
    let dates: [Date]
    let onSelectDate: (Date) -> Void

    var body: some View {

        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(dates, id: \.self) { date in
                        let isSelected = Calendar.autoupdatingCurrent.isDate(date, inSameDayAs: selectedDate)

                        Button {
                            onSelectDate(date)
                        } label: {
                            VStack(spacing: 2) {
                                Text(date, format: .dateTime.weekday(.abbreviated))
                                    .font(.system(size: 10))
                                    .textCase(.uppercase)
                                Text(date, format: .dateTime.day())
                                    .font(.system(size: 14, weight: .bold))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(isSelected ? Color.accentColor.opacity(0.3) : Color.clear)
                            )
                        }
                        .buttonStyle(.plain)
                        .id(date)
                    }
                }
                .padding(.horizontal, 4)
            }
            .onChange(of: selectedDate) { _, newValue in
                withAnimation {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }
}
