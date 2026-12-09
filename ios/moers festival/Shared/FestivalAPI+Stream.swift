//
//  FestivalAPI+Stream.swift
//  moers festival
//

import Events
import FestivalAPI
import Foundation

extension FestivalAPI {

    /// The livestream with the events it shows, in order. Always asks the server, as the
    /// stream changes during the festival.
    func streamConfig() async throws -> StreamConfig {
        let client = client(revalidating: true)
        async let loadedStream = client.festival_v2_stream_show().ok.body.json.data
        async let loadedEvents = client.festival_v2_events_index().ok.body.json.data
        let (stream, events) = try await (loadedStream, loadedEvents)

        let eventsByID = Dictionary(events.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        return StreamConfig(
            streamURL: stream.url,
            startDate: stream.startsAt,
            events: stream.eventIds.compactMap { eventsByID[$0].map { Event($0, place: nil) } }
        )
    }

}
