import AppIntents
import CoreSpotlight

@available(iOS 27, *)
extension CityEntityQuery where Entity: CityIndexedEntity {
    nonisolated func reindexEntities(for identifiers: [Entity.ID], indexDescription: CSSearchableIndexDescription) async throws {
        guard !identifiers.isEmpty, await !LaunchArgumentsHandler.usesStaticServices else { return }
        let entities = try await entities(for: identifiers)
        try await CitySpotlight.replace(entities, requestedIDs: identifiers)
    }

    nonisolated func reindexAllEntities(indexDescription: CSSearchableIndexDescription) async throws {
        guard await !LaunchArgumentsHandler.usesStaticServices else { return }
        try await CitySpotlight.replace(load())
    }
}

@available(iOS 27, *)
extension CityEventQuery: IndexedEntityQuery {}

@available(iOS 27, *)
extension CityPlaceQuery: IndexedEntityQuery {}
