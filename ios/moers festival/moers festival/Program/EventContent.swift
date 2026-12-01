//
//  EventContent.swift
//  moers festival
//

import Events
import Foundation

/// The parts of a festival event that the shared `Event` type has no place for: the picture
/// with its size and credits, and the body.
nonisolated struct EventContent: Codable, Equatable, Sendable {

    var image: ContentImage?
    var body: [ContentBlock]

}

/// Keeps the content of the festival's events on disk, written with each program refresh, so
/// event details show it without a connection.
nonisolated struct EventContentStore: Sendable {

    var fileURL: URL = URL.cachesDirectory.appending(path: "event-content.json")

    /// Empty when nothing was saved yet or the file is from an incompatible app version.
    @concurrent
    func load() async -> [Event.ID: EventContent] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? JSONDecoder().decode([Event.ID: EventContent].self, from: data)) ?? [:]
    }

    /// Content that cannot be written is simply not available offline next time.
    @concurrent
    func save(_ content: [Event.ID: EventContent]) async {
        try? JSONEncoder().encode(content).write(to: fileURL, options: .atomic)
    }

    func content(of eventID: Event.ID) async -> EventContent? {
        await load()[eventID]
    }

    /// Replaces the content of one event and keeps the others.
    func save(_ content: EventContent, of eventID: Event.ID) async {
        var all = await load()
        all[eventID] = content
        await save(all)
    }

}
