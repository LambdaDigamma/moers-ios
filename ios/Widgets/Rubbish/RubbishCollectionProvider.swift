//
//  RubbishCollectionProvider.swift
//  WidgetsExtension
//
//  Created by Lennart Fischer on 21.12.21.
//  Copyright © 2021 Lennart Fischer. All rights reserved.
//

import Foundation
import WidgetKit
import RubbishFeature
import UserNotifications
import FactoryKit

class RubbishCollectionProvider: TimelineProvider {
    
    typealias Entry = RubbishCollectionEntry
    
    private let rubbishService: RubbishService
    
    @MainActor
    public init() {
        
        NetworkingConfiguration().executeInExtension()
        ServiceConfiguration().executeInExtension()
        
        self.rubbishService = Container.shared.rubbishService()
    }
    
    func placeholder(in context: Context) -> RubbishCollectionEntry {
        return placeholderEntry()
    }
    
    func getSnapshot(in context: Context, completion: @escaping (RubbishCollectionEntry) -> Void) {
        completion(placeholderEntry())
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<RubbishCollectionEntry>) -> Void) {
        
        let calendar = RubbishPickupItem.collectionCalendar
        let now = Date()
        let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
        let isAccessory = context.family == .accessoryInline || context.family == .accessoryRectangular
        let chooseStreet = isAccessory ? String(localized: "Select street") : String(localized: "Select your street in Mein Moers.")
        Task {
            var entry = RubbishCollectionEntry(date: now, rubbishPickupItems: [])
            var refresh = nextDay
            if rubbishService.isEnabled, let street = rubbishService.rubbishStreet {
                do {
                    entry.rubbishPickupItems = try await rubbishService.loadRubbishPickupItems(for: street)
                } catch RubbishLoadingError.noStreetConfigured {
                    entry.notice = chooseStreet
                } catch {
                    entry.notice = isAccessory
                        ? String(localized: "Dates unavailable")
                        : String(localized: "Collection dates are unavailable.")
                    refresh = min(nextDay, now.addingTimeInterval(30 * 60))
                }
            } else {
                entry.notice = chooseStreet
            }
            completion(.init(entries: [entry], policy: .after(refresh)))
        }
    }

    func placeholderEntry() -> RubbishCollectionEntry {
        
        return RubbishCollectionEntry(
            date: Date(),
            streetName: "Musterstraße",
            rubbishPickupItems: RubbishPickupItem.placeholder
        )
        
    }
    
}
