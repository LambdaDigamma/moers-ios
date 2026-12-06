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
        self { APIProgramService(api: self.festivalAPI(), contentStore: self.eventContentStore(), venuePictures: self.venuePictureStore()) }
            .cached
    }

    /// One store for the app: it keeps the content in memory.
    @MainActor
    var eventContentStore: Factory<EventContentStore> {
        self { EventContentStore(fileURL: URL.applicationSupportDirectory.appending(path: "event-content.json")) }
            .singleton
    }

    /// One store for the app: it keeps the pictures in memory.
    @MainActor
    var venuePictureStore: Factory<VenuePictureStore> {
        self { VenuePictureStore(fileURL: URL.applicationSupportDirectory.appending(path: "venue-pictures.json")) }
            .singleton
    }

}
