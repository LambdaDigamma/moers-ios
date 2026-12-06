//
//  APIProgramService.swift
//  moers festival
//

import Events
import FestivalAPI
import Foundation
import ModernNetworking

/// Loads the festival program from the festival API for the shared event and place stores.
///
/// Event lists carry every event's body and venues their picture; they go to
/// `EventContentStore` and `VenuePictureStore`, as `Event` and `Place` cannot hold them.
final class APIProgramService: EventService, PlaceService {

    private let api: FestivalAPI
    private let contentStore: EventContentStore
    private let venuePictures: VenuePictureStore

    init(api: FestivalAPI, contentStore: EventContentStore, venuePictures: VenuePictureStore) {
        self.api = api
        self.contentStore = contentStore
        self.venuePictures = venuePictures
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
        await savePictures(of: venues)

        return ResourceCollection(events.map { Event($0, place: $0.venueId.flatMap { places[$0] }) })
    }

    func show(event eventID: Event.ID, cacheMode: CacheMode) async throws -> Resource<Event> {
        let client = api.client(revalidating: cacheMode != .cached)
        let event = try await client.festival_v2_events_show(path: .init(event: eventID)).ok.body.json.data
        var place: Place?
        if let venueID = event.venueId {
            let venue = try await client.festival_v2_venues_show(path: .init(venue: venueID)).ok.body.json.data
            await venuePictures.save(venue.picture, of: venue.id)
            place = Place(venue)
        }
        await contentStore.save(EventContent(event), of: event.id)
        return Resource(data: Event(event, place: place))
    }

    func getPlaces() async throws -> ResourceCollection<Place> {
        let venues = try await api.client.festival_v2_venues_index().ok.body.json.data
        await savePictures(of: venues)
        return ResourceCollection(venues.map(Place.init))
    }

    /// The pictures of all venues; a venue without one has none stored.
    private func savePictures(of venues: [Components.Schemas.Venue]) async {
        await venuePictures.save(Dictionary(venues.compactMap { venue in venue.picture.map { (venue.id, $0) } }, uniquingKeysWith: { _, last in last }))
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

nonisolated extension Components.Schemas.Venue {

    var picture: ContentImage? {
        image.flatMap(ContentImage.init)
    }

}

nonisolated extension EventContent {

    init(_ event: Components.Schemas.Event) {
        self.init(body: event.body.compactMap(ContentBlock.init))
    }

}
