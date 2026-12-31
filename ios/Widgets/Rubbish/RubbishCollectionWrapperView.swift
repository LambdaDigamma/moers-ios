//
//  RubbishCollectionWrapperView.swift
//  WidgetsExtension
//
//  Created by Lennart Fischer on 21.12.21.
//  Copyright © 2021 Lennart Fischer. All rights reserved.
//

import SwiftUI
import WidgetKit
import RubbishFeature

struct RubbishCollectionWrapperView: View {
    
    @Environment(\.widgetFamily) private var widgetFamily
    let entry: RubbishCollectionEntry

    var body: some View {
        switch widgetFamily {
        case .accessoryInline, .accessoryRectangular:
            accessory
        default:
            if let notice = entry.notice {
                Text(notice)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .padding(8)
            } else if widgetFamily == .systemSmall {
                small()
            } else {
                medium()
            }
        }
    }

    @ViewBuilder
    private var accessory: some View {
        if let notice = entry.notice {
            Label(notice, systemImage: "trash")
        } else if let next = RubbishCollectionDay.upcoming(in: entry.rubbishPickupItems, from: entry.date).first {
            let day = title(for: next.date)
            let bins = next.types.map(\.shortName).joined(separator: ", ")
            if widgetFamily == .accessoryInline {
                RubbishAccessoryInline(day: day, bins: bins)
            } else {
                RubbishAccessoryRectangle(day: day, bins: bins)
            }
        } else {
            Label("No upcoming pickups", systemImage: "trash")
        }
    }

    @ViewBuilder
    private func small() -> some View {
        
        let tomorrow = Self.calendar.date(byAdding: .day, value: 1, to: entry.date) ?? entry.date
        let tomorrowItems = items(for: tomorrow)
        
        RubbishDayPanel(date: title(for: tomorrow), items: tomorrowItems)
            .cornerRadius(16)
            .padding(8)
        
    }
    
    @ViewBuilder
    private func medium() -> some View {
        
        HStack(spacing: 8) {
            
            ForEach(days, id: \.self) { day in
                
                RubbishDayPanel(
                    date: title(for: day),
                    items: items(for: day)
                )
                    .frame(maxWidth: .infinity)
                    .cornerRadius(16)
                    
            }
                
        }
        .padding(8)
        
    }
    
    private var days: [Date] {
        let today = Self.calendar.startOfDay(for: entry.date)
        return (0...2).compactMap { Self.calendar.date(byAdding: .day, value: $0, to: today) }
    }
    
    private func items(for day: Date) -> [RubbishPickupItem] {
        return entry.rubbishPickupItems.filter({ Self.calendar.isDate($0.date, inSameDayAs: day )})
    }
    
    private func title(for day: Date) -> String {
        return Self.shortRubbishDateFormatter.string(from: day)
    }
    
}

internal extension RubbishCollectionWrapperView {
    
    static let shortRubbishDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeZone = calendar.timeZone
        formatter.doesRelativeDateFormatting = true
        formatter.timeStyle = .none
        formatter.dateStyle = .short
        return formatter
    }()
    
    static let calendar = RubbishPickupItem.collectionCalendar
    
}

#Preview("Tomorrow", as: .systemSmall) {
    RubbishWidget()
} timeline: {
    RubbishCollectionEntry(date: .now, rubbishPickupItems: RubbishPickupItem.placeholder)
}

#Preview("Three days", as: .systemMedium) {
    RubbishWidget()
} timeline: {
    RubbishCollectionEntry(date: .now, rubbishPickupItems: RubbishPickupItem.placeholder)
}
