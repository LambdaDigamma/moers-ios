import AppIntents
import Foundation

/// The city APIs return collections. Resolve a batch with one load, even for multiple IDs.
nonisolated protocol CityEntityQuery: EntityStringQuery {
    @MainActor func load() async throws -> [Entity]
    func matches(_ entity: Entity, text: String) -> Bool
}

extension CityEntityQuery {
    func entities(for identifiers: [Entity.ID]) async throws -> [Entity] {
        guard !identifiers.isEmpty else { return [] }
        let ids = Set(identifiers)
        let values = try await load().filter { ids.contains($0.id) }
        let byID = Dictionary(values.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return identifiers.compactMap { byID[$0] }
    }

    func suggestedEntities() async throws -> [Entity] {
        Array(try await load().prefix(12))
    }

    func entities(matching string: String) async throws -> [Entity] {
        let term = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return try await suggestedEntities() }
        return try await load().filter { matches($0, text: term) }
    }
}

// Only small, complete feeds can be enumerated. Shortcuts supplies filters for these
// collections and Siri can resolve their content without indexing short-lived values.
extension CityEntityQuery where Self: EnumerableEntityQuery {
    func allEntities() async throws -> [Entity] {
        try await load()
    }

    func suggestedEntities() async throws -> [Entity] {
        Array(try await allEntities().prefix(12))
    }
}
