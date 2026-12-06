//
//  APILocationEventService.swift
//  moers festival
//

import Core
import Events
import FestivalAPI
import Foundation
import OSLog

/// Venues and map layers from the festival API. Only layers the map knows how to draw
/// (FGDArchive.File) are downloaded; a failed download keeps the previous file, and a layer
/// the server no longer offers is removed.
///
/// Freshness comes from HTTP caching: an ordinary update may answer from the cache, a forced
/// one (a "maps" push) revalidates the layer list and every file with the server.
final class APILocationEventService: LocationEventService {

    private let api: FestivalAPI
    private let venuePictures: VenuePictureStore?
    private let session: URLSession
    private let directory: URL?
    private let logger = Logger(subsystem: "de.okfn.niederrhein.moers-festival", category: "Map")

    init(api: FestivalAPI, venuePictures: VenuePictureStore? = nil, session: URLSession = .shared, directory: URL? = LocalFGDStore.directory()) {
        self.api = api
        self.venuePictures = venuePictures
        self.session = session
        self.directory = directory
    }

    func showVenue(id: Place.ID) async throws -> Place {
        let venue = try await api.client.festival_v2_venues_show(path: .init(venue: id)).ok.body.json.data
        await venuePictures?.save(venue.picture, of: venue.id)
        return Place(venue)
    }

    func updateLocalFestivalArchive(force: Bool) async {
        do {
            guard let directory else { return }
            let layers = try await api.client(revalidating: force).festival_v2_map_layers_index().ok.body.json.data
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let archive = FGDArchive(directory: directory)
            let files = layers.compactMap { layer -> (file: FGDArchive.File, source: URL)? in
                guard let file = FGDArchive.File(rawValue: layer.key), let source = URL(string: layer.url) else { return nil }
                return (file, source)
            }
            let offered = Set(layers.compactMap { FGDArchive.File(rawValue: $0.key) })
            for file in FGDArchive.File.allCases where !offered.contains(file) {
                try? FileManager.default.removeItem(at: archive.fileURL(for: file))
            }
            await withTaskGroup(of: Void.self) { group in
                for layer in files {
                    group.addTask { await self.download(layer.source, to: archive.fileURL(for: layer.file), force: force) }
                }
            }
        } catch {
            logger.error("Loading the map layers failed: \(error.localizedDescription)")
        }
        await MainActor.run {
            NotificationCenter.default.post(name: .updateFestivalGeoData, object: nil)
        }
    }

    private func download(_ source: URL, to file: URL, force: Bool) async {
        var request = URLRequest(url: source)
        request.cachePolicy = force ? .reloadRevalidatingCacheData : .useProtocolCachePolicy
        do {
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                logger.error("Map layer \(file.lastPathComponent) answered \((response as? HTTPURLResponse)?.statusCode ?? 0)")
                return
            }
            try data.write(to: file, options: .atomic)
        } catch {
            logger.error("Downloading map layer \(file.lastPathComponent) failed: \(error.localizedDescription)")
        }
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
