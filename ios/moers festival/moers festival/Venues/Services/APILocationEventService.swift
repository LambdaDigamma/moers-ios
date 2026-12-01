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
/// (FGDArchive.File) are downloaded; a failed download keeps the previous file.
final class APILocationEventService: LocationEventService {

    private let api: FestivalAPI
    private let logger = Logger(subsystem: "de.okfn.niederrhein.moers-festival", category: "Map")

    init(api: FestivalAPI) {
        self.api = api
    }

    func showVenue(id: Place.ID) async throws -> Place {
        Place(try await api.client.festival_v2_venues_show(path: .init(venue: id)).ok.body.json.data)
    }

    func updateLocalFestivalArchive(force: Bool) async {
        do {
            let layers = try await api.client.festival_v2_map_layers_index().ok.body.json.data
            let files: [(key: String, source: URL, file: URL)] = await MainActor.run {
                LocalFGDStore.createDirectoryIfNeeded()
                let knownKeys = Set(FGDArchive.File.allCases.map { "\($0)" })
                return layers.compactMap { layer in
                    guard knownKeys.contains(layer.key), let source = URL(string: layer.url), let file = LocalFGDStore.getFileUrl(key: layer.key) else { return nil }
                    return (layer.key, source, file)
                }
            }
            await withTaskGroup(of: Void.self) { group in
                for layer in files {
                    group.addTask { await self.download(layer.source, to: layer.file, key: layer.key, force: force) }
                }
            }
        } catch {
            logger.error("Loading the map layers failed: \(error.localizedDescription)")
        }
        await MainActor.run {
            NotificationCenter.default.post(name: .updateFestivalGeoData, object: nil)
        }
    }

    private func download(_ source: URL, to file: URL, key: String, force: Bool) async {
        let lastUpdate = LastUpdate(key: "fgd-\(key)")
        guard force || lastUpdate.shouldReload(ttl: .minutes(120)) else { return }
        do {
            let (data, response) = try await URLSession.shared.data(from: source)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                logger.error("Map layer \(key) answered \((response as? HTTPURLResponse)?.statusCode ?? 0)")
                return
            }
            try data.write(to: file, options: .atomic)
            lastUpdate.setNow()
        } catch {
            logger.error("Downloading map layer \(key) failed: \(error.localizedDescription)")
        }
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
