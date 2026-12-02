//
//  ProgramContentStore.swift
//  moers festival
//

import Events
import Foundation
import OSLog

/// The event bodies; `Event` has no place for them.
typealias EventContentStore = ProgramContentStore<Event.ID, EventContent>

/// The venue pictures; `Place` has no place for them.
typealias VenuePictureStore = ProgramContentStore<Place.ID, ContentImage>

/// Keeps what the shared event and place types cannot hold on disk, written with each program
/// refresh next to the database, so details show it without a connection. The file is read
/// once and kept in memory.
actor ProgramContentStore<Key: Codable & Hashable & Sendable, Value: Codable & Sendable> {

    let fileURL: URL
    private var contents: [Key: Value]?

    private let logger = Logger(subsystem: "de.okfn.niederrhein.moers-festival", category: "ProgramContent")

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    func content(of key: Key) -> Value? {
        allContent()[key]
    }

    /// Replaces everything.
    func save(_ contents: [Key: Value]) {
        self.contents = contents
        write(contents)
    }

    /// Replaces or removes the content of one key and keeps the others.
    func save(_ content: Value?, of key: Key) {
        var contents = allContent()
        contents[key] = content
        save(contents)
    }

    /// Empty when nothing was saved yet or the file is from an incompatible app version.
    func allContent() -> [Key: Value] {
        if let contents { return contents }
        var loaded: [Key: Value] = [:]
        if let data = try? Data(contentsOf: fileURL) {
            do {
                loaded = try JSONDecoder().decode([Key: Value].self, from: data)
            } catch {
                logger.error("Stored content could not be read (\(self.fileURL.lastPathComponent)): \(error.localizedDescription)")
            }
        }
        contents = loaded
        return loaded
    }

    private func write(_ contents: [Key: Value]) {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(contents).write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Content could not be saved (\(self.fileURL.lastPathComponent)): \(error.localizedDescription)")
        }
    }

}
