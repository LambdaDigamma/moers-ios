import AppIntents
import CoreSpotlight
import Foundation
import OSLog

/// Each successful full response replaces only its own public collection.
/// Partial pages, failed requests and screenshot fixtures must never erase the index.
@available(iOS 18, *)
enum CitySpotlight {
    static func publish<Entity: CityIndexedEntity>(_ entities: [Entity]) {
        guard !LaunchArgumentsHandler.usesStaticServices, CSSearchableIndex.isIndexingAvailable() else { return }
        Task(priority: .utility) {
            do {
                try await replace(entities)
            } catch {
                Logger(subsystem: "de.okfn.niederrhein.Moers", category: "Spotlight")
                    .error("Could not index \(String(describing: Entity.self)): \(error.localizedDescription)")
            }
        }
    }

    @concurrent
    nonisolated static func replace<Entity: CityIndexedEntity>(
        _ entities: [Entity], requestedIDs: [Entity.ID]? = nil,
        indexName name: String = "city.spotlight.\(String(describing: Entity.self))"
    ) async throws {
        let index = CSSearchableIndex(name: name)
        let previous = Set(UserDefaults.standard.array(forKey: name) as? [Entity.ID] ?? [])
        let current = Set(entities.map(\.id))
        let obsolete = (requestedIDs.map(Set.init) ?? previous).subtracting(current)

        if !entities.isEmpty {
            try await index.indexSearchableItems(entities.map(\.searchableItem))
        }
        if !obsolete.isEmpty {
            try await index.deleteAppEntities(identifiedBy: Array(obsolete), ofType: Entity.self)
        }
        let retained = requestedIDs == nil ? current : previous.subtracting(obsolete).union(current)
        UserDefaults.standard.set(Array(retained), forKey: name)
    }
}
