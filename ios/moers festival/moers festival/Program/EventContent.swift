//
//  EventContent.swift
//  moers festival
//

import Events
import Foundation
import MediaLibraryKit
import OSLog

/// The part of a festival event that the shared `Event` type has no place for: its body. The
/// picture travels with the event itself (`Event.headerMedia`).
nonisolated struct EventContent: Codable, Equatable, Sendable {

    var body: [ContentBlock]

}

/// Keeps the content of the festival's events on disk, written with each program refresh next
/// to the events in the database, so event details show it without a connection. The file is
/// read once and kept in memory.
actor EventContentStore {

    let fileURL: URL
    private var contents: [Event.ID: EventContent]?

    private let logger = Logger(subsystem: "de.okfn.niederrhein.moers-festival", category: "EventContent")

    init(fileURL: URL = URL.applicationSupportDirectory.appending(path: "event-content.json")) {
        self.fileURL = fileURL
    }

    func content(of eventID: Event.ID) -> EventContent? {
        allContent()[eventID]
    }

    /// Replaces the content of every event.
    func save(_ contents: [Event.ID: EventContent]) {
        self.contents = contents
        write(contents)
    }

    /// Replaces the content of one event and keeps the others.
    func save(_ content: EventContent, of eventID: Event.ID) {
        var contents = allContent()
        contents[eventID] = content
        save(contents)
    }

    /// Empty when nothing was saved yet or the file is from an incompatible app version.
    func allContent() -> [Event.ID: EventContent] {
        if let contents { return contents }
        var loaded: [Event.ID: EventContent] = [:]
        if let data = try? Data(contentsOf: fileURL) {
            do {
                loaded = try JSONDecoder().decode([Event.ID: EventContent].self, from: data)
            } catch {
                logger.error("Stored event content could not be read: \(error.localizedDescription)")
            }
        }
        contents = loaded
        return loaded
    }

    private func write(_ contents: [Event.ID: EventContent]) {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(contents).write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Event content could not be saved: \(error.localizedDescription)")
        }
    }

}

nonisolated extension ContentImage {

    /// The picture of an event as the event store keeps it.
    init?(_ media: Media) {
        guard let url = media.fullURL.flatMap(URL.init(string:)) else { return nil }
        self.init(url: url, width: media.responsiveWidth, height: media.responsiveHeight, alt: media.alt, credits: media.credits)
    }

}
