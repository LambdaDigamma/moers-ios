//
//  APIProgramService.swift
//  moers festival
//

import Events
import FestivalAPI
import Foundation
import MediaLibraryKit
import ModernNetworking

/// Loads the festival program from the festival API for the shared event and place stores.
///
/// Event lists carry every event's body; it goes to `EventContentStore`, as `Event` cannot
/// hold it.
final class APIProgramService: EventService, PlaceService {

    private let api: FestivalAPI
    private let contentStore: EventContentStore

    init(api: FestivalAPI, contentStore: EventContentStore) {
        self.api = api
        self.contentStore = contentStore
    }

    /// All events of the festival with their venues. Bodies are always included, so
    /// `withPages` makes no difference.
    func index(cacheMode: CacheMode, withPages: Bool) async throws -> ResourceCollection<Event> {
        let client = api.client(revalidating: cacheMode != .cached)
        async let loadedEvents = client.festival_v2_events_index().ok.body.json.data
        async let loadedVenues = client.festival_v2_venues_index().ok.body.json.data
        let (events, venues) = try await (loadedEvents, loadedVenues)

        let places = Dictionary(venues.map { ($0.id, Place($0)) }, uniquingKeysWith: { _, last in last })
        await contentStore.save(Dictionary(events.map { ($0.id, EventContent($0)) }, uniquingKeysWith: { _, last in last }))

        return ResourceCollection(events.map { Event($0, place: $0.venueId.flatMap { places[$0] }) })
    }

    func show(event eventID: Event.ID, cacheMode: CacheMode) async throws -> Resource<Event> {
        let client = api.client(revalidating: cacheMode != .cached)
        let event = try await client.festival_v2_events_show(path: .init(event: eventID)).ok.body.json.data
        var place: Place?
        if let venueID = event.venueId {
            place = Place(try await client.festival_v2_venues_show(path: .init(venue: venueID)).ok.body.json.data)
        }
        await contentStore.save(EventContent(event), of: event.id)
        return Resource(data: Event(event, place: place))
    }

    func getPlaces() async throws -> ResourceCollection<Place> {
        ResourceCollection(try await api.client.festival_v2_venues_index().ok.body.json.data.map(Place.init))
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

// MARK: - Mapping

nonisolated extension ResourceCollection {

    /// A collection without pages.
    init(_ data: [T]) {
        self.init(data: data, links: ResourceLinks(), meta: ResourceMeta(currentPage: 1, from: 1, lastPage: 1, perPage: data.count, to: data.count, total: data.count))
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
            image: event.image.flatMap { URL(string: $0.url) },
            extras: extras,
            artists: event.artists,
            placeID: event.venueId,
            mediaCollections: MediaCollectionsContainer(collections: event.image.map { ["header": [Media(eventImage: $0, eventID: event.id)]] } ?? [:])
        )
        self.place = place
    }

}

nonisolated extension Media {

    /// The event picture as the shared timetable reads it (`Event.headerMedia`, the only picture
    /// the event store keeps). Fields v2 does not send are left empty.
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
            credits: image.credits
        )
        responsiveWidth = image.width
        responsiveHeight = image.height
    }

}

nonisolated extension EventContent {

    init(_ event: Components.Schemas.Event) {
        self.init(image: event.image.flatMap(ContentImage.init), body: event.body.compactMap(ContentBlock.init))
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
