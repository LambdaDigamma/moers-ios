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
    
    @Environment(\.widgetFamily) var widgetFamily
    
    public let items: [RubbishPickupItem]
    let notice: String?
    
    public init(items: [RubbishPickupItem], notice: String? = nil) {
        self.items = items
        self.notice = notice
    }
    
    public var body: some View {
        
        ZStack {
            
//            if ![WidgetFamily.accessoryInline, .accessoryRectangular].contains(widgetFamily) {
//                Color(UIColor.systemBackground)
//            } else {
////                AccessoryWidgetBackground()
////                    .clipShape(RoundedRectangle(cornerRadius: 10))
//            }
            
            if let notice {
                Text(notice)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .padding(8)
            } else if widgetFamily == .systemSmall {
                small()
            } else if widgetFamily == .systemMedium {
                medium()
            }
            
//            if #available(iOSApplicationExtension 16.0, *) {
//                if widgetFamily == .accessoryRectangular {
//                    RubbishAccessoryRectangle(items: items)
//                } else if widgetFamily == .accessoryInline {
//                    RubbishAccessoryInline(items: items)
//                }
//            }
            
        }
        
    }
    
    @ViewBuilder
    private func small() -> some View {
        
        let tomorrow = Self.calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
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
        let today = Self.calendar.startOfDay(for: Date())
        return (0...2).compactMap { Self.calendar.date(byAdding: .day, value: $0, to: today) }
    }
    
    private func items(for day: Date) -> [RubbishPickupItem] {
        return items.filter({ Self.calendar.isDate($0.date, inSameDayAs: day )})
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

struct RubbishCollectionWrapperView_Previews: PreviewProvider {
    static var previews: some View {
        RubbishCollectionWrapperView(items: [], notice: String(localized: "Select your street in Mein Moers."))
            .previewContext(WidgetPreviewContext(family: .systemSmall))
        
//        RubbishCollectionWrapperView(items: RubbishPickupItem.placeholder)
//            .previewContext(WidgetPreviewContext(family: .accessoryRectangular))
        
        RubbishCollectionWrapperView(items: RubbishPickupItem.placeholder)
            .previewContext(WidgetPreviewContext(family: .systemMedium))
        
        RubbishCollectionWrapperView(items: RubbishPickupItem.placeholder)
            .previewContext(WidgetPreviewContext(family: .systemMedium))
            .preferredColorScheme(.dark)
            .environment(\.colorScheme, .dark)
        
    }
}
