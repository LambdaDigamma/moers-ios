//
//  FestivalWidgetDataStore.swift
//  moers festival
//
//  Created by Lennart Fischer on 05.04.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import FestivalAPI
import Foundation

/// Events and venues for the widgets, from the festival API. The last loaded copy stays in the
/// app group and is used while there is no connection.
enum FestivalWidgetDataStore {

    private static let api = FestivalAPI(
        serverURL: FestivalAppGroup.apiURL,
        cache: URLCache(memoryCapacity: 1_000_000, diskCapacity: 10_000_000, directory: URL.cachesDirectory.appending(path: "festival-api"))
    )

    static func loadEvents() async throws -> [FestivalWidgetEvent] {
        do {
            async let loadedEvents = api.client.festival_v2_events_index().ok.body.json.data
            async let loadedVenues = loadVenues()
            let (events, venues) = try await (loadedEvents, loadedVenues)
            let venuesByID = Dictionary(venues.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
            let mapped = events.map { FestivalWidgetEvent($0, venue: $0.venueId.flatMap { venuesByID[$0] }) }
            try storeCache(mapped, named: WidgetConstants.eventsCacheFilename)
            return mapped
        } catch {
            if let cached: [FestivalWidgetEvent] = try loadCache(named: WidgetConstants.eventsCacheFilename) {
                return cached
            }
            throw error
        }
    }

    static func loadVenues() async throws -> [FestivalWidgetVenue] {
        do {
            let venues = try await api.client.festival_v2_venues_index().ok.body.json.data
                .map(FestivalWidgetVenue.init)
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            try storeCache(venues, named: WidgetConstants.venuesCacheFilename)
            return venues
        } catch {
            if let cached: [FestivalWidgetVenue] = try loadCache(named: WidgetConstants.venuesCacheFilename) {
                return cached
            }
            throw error
        }
    }

    static func loadFavoriteEventIDs() -> Set<Int> {
        let ids = FestivalAppGroup.defaults?.array(forKey: FestivalAppGroup.favoriteEventIDsKey) as? [Int] ?? []
        return Set(ids)
    }

    private static func storeCache<T: Encodable>(_ value: T, named filename: String) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(value).write(to: try cacheFileURL(named: filename), options: [.atomic])
    }

    /// Nil when nothing was cached yet or the file is from an incompatible app version.
    private static func loadCache<T: Decodable>(named filename: String) throws -> T? {
        let cacheURL = try cacheFileURL(named: filename)
        guard let data = try? Data(contentsOf: cacheURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(T.self, from: data)
    }

    private static func cacheFileURL(named filename: String) throws -> URL {
        if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: FestivalAppGroup.identifier) {
            return containerURL.appendingPathComponent(filename, isDirectory: false)
        }
        return FileManager.default.temporaryDirectory.appendingPathComponent(filename, isDirectory: false)
    }

}

// MARK: - Mapping

extension FestivalWidgetEvent {

    init(_ event: Components.Schemas.Event, venue: FestivalWidgetVenue?) {
        let scheduleDisplay: FestivalWidgetScheduleDisplayMode = switch event.scheduleDisplay {
            case .dateTime: .dateTime
            case .date: .date
            case .hidden: .hidden
        }
        self.init(
            id: event.id,
            name: event.title,
            startDate: event.startDate,
            endDate: event.endDate,
            placeID: event.venueId,
            place: venue,
            extras: FestivalWidgetEventExtras(openEnd: event.openEnd, scheduleDisplay: scheduleDisplay)
        )
    }

}

extension FestivalWidgetVenue {

    init(_ venue: Components.Schemas.Venue) {
        self.init(id: venue.id, name: venue.name, streetName: venue.streetName, streetNumber: venue.streetNumber)
    }

}
