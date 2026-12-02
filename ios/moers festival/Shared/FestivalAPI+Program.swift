//
//  FestivalAPI+Program.swift
//  moers festival
//
//  Shared by the app and tvOS: the festival API of the server chosen at launch, and how its
//  events and venues become the shared Event and Place types.
//

import Events
import FactoryKit
import FestivalAPI
import Foundation
import MediaLibraryKit

extension Container {

    /// The festival API of the server chosen at launch, with its own HTTP cache.
    @MainActor
    var festivalAPI: Factory<FestivalAPI> {
        self {
            guard let apiURL = NetworkingConfiguration.apiURL else {
                preconditionFailure("The server is chosen at launch (NetworkingConfiguration) before the festival API is used.")
            }
            let cache = URLCache(memoryCapacity: 4_000_000, diskCapacity: 50_000_000, directory: URL.cachesDirectory.appending(path: "festival-api"))
            return FestivalAPI(serverURL: apiURL, cache: cache)
        }
        .cached
    }

}

nonisolated extension Event {

    init(_ event: Components.Schemas.Event, place: Place?) {
        let scheduleDisplay: EventScheduleDisplayMode = switch event.scheduleDisplay {
            case .dateTime: .dateTime
            case .date: .date
            case .hidden: .hidden
        }
        var extras = EventExtras(scheduleDisplay: scheduleDisplay)
        extras.openEnd = event.openEnd
        self.init(
            id: event.id,
            name: event.title,
            url: event.url,
            startDate: event.startDate,
            endDate: event.endDate,
            extras: extras,
            artists: event.artists,
            placeID: event.venueId,
            createdAt: nil,
            updatedAt: nil,
            mediaCollections: MediaCollectionsContainer(collections: event.image.map { ["header": [Media(eventImage: $0, eventID: event.id)]] } ?? [:])
        )
        self.place = place
    }

}

nonisolated extension Media {

    /// The event picture as the shared timetable reads it (`Event.headerMedia`, the only picture
    /// the event store keeps). Fields v2 does not send are left empty; no timestamps, so mapping
    /// the same event twice gives equal values and the store skips unchanged refreshes.
    init(eventImage image: Components.Schemas.Image, eventID: Event.ID) {
        self.init(
            id: eventID,
            modelType: "event",
            modelID: eventID,
            uuid: nil,
            collectionName: "header",
            fullURL: image.url,
            name: image.alt ?? "",
            fileName: URL(string: image.url)?.lastPathComponent ?? "",
            size: 0,
            alt: image.alt,
            caption: nil,
            credits: image.credits,
            createdAt: nil,
            updatedAt: nil
        )
        responsiveWidth = image.width
        responsiveHeight = image.height
    }

}

nonisolated extension Place {

    init(_ venue: Components.Schemas.Venue) {
        self.init(
            id: venue.id,
            lat: venue.coordinate.latitude,
            lng: venue.coordinate.longitude,
            name: venue.name,
            streetName: venue.streetName,
            streetNumber: venue.streetNumber,
            streetAddition: venue.addressAddition,
            postalCode: venue.postalCode,
            postalTown: venue.postalTown,
            countryCode: nil,
            tags: "",
            url: nil,
            phone: nil,
            validatedAt: nil,
            createdAt: nil,
            updatedAt: nil,
            deletedAt: nil
        )
    }

}
