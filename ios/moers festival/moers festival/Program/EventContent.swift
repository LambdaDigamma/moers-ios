//
//  EventContent.swift
//  moers festival
//

import Events
import Foundation
import OSLog

/// The parts of a festival event that the shared `Event` type has no place for: the picture
/// with its size and credits, and the body.
nonisolated struct EventContent: Codable, Equatable, Sendable {

    var image: ContentImage?
    var body: [ContentBlock]

}

/// Keeps the content of the festival's events on disk, written with each program refresh next
/// to the events in the database, so event details show it without a connection.
nonisolated struct EventContentStore: Sendable {

    var fileURL: URL = URL.applicationSupportDirectory.appending(path: "event-content.json")

    private var logger: Logger { Logger(subsystem: "de.okfn.niederrhein.moers-festival", category: "EventContent") }

    /// Empty when nothing was saved yet or the file is from an incompatible app version.
    @concurrent
    func load() async -> [Event.ID: EventContent] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        do {
            return try JSONDecoder().decode([Event.ID: EventContent].self, from: data)
        } catch {
            logger.error("Stored event content could not be read: \(error.localizedDescription)")
            return [:]
        }
    }

    @concurrent
    func save(_ content: [Event.ID: EventContent]) async {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(content).write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Event content could not be saved: \(error.localizedDescription)")
        }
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
