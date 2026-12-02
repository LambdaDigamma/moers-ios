//
//  Container+FestivalAPI.swift
//  moers festival
//

import FactoryKit
import Foundation

extension Container {

    /// The festival program from the festival API, for the shared event and place stores.
    @MainActor
    var programService: Factory<APIProgramService> {
        self { APIProgramService(api: self.festivalAPI(), contentStore: self.eventContentStore()) }
            .cached
    }

    /// One store for the app: it keeps the content in memory.
    @MainActor
    var eventContentStore: Factory<EventContentStore> {
        self { EventContentStore() }
            .singleton
    }

}
