import AppIntents
import Core
import FactoryKit
import Foundation

struct CityPlaceQuery: CityEntityQuery {
    typealias Entity = CityPlaceEntity

    // A parameter picker asks once per keystroke. Reuse a complete map response for five minutes.
    @MainActor private static var snapshot: (date: Date, places: [CityPlaceEntity])?

    @MainActor
    static func update(_ entries: [Entry]) -> [CityPlaceEntity] {
        var seen = Set<String>()
        let places = entries.compactMap(CityPlaceEntity.init).filter { seen.insert($0.id).inserted }
        let ordered = places.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        snapshot = (Date(), ordered)
        return ordered
    }

    @MainActor
    func load() async throws -> [CityPlaceEntity] {
        if let snapshot = Self.snapshot, Date().timeIntervalSince(snapshot.date) < 300 { return snapshot.places }
        let entries = try await CityIntentError.loading { try await Container.shared.entryManager().mapEntries() }
        return Self.update(entries)
    }

    func matches(_ entity: CityPlaceEntity, text: String) -> Bool {
        let fields = [entity.name, entity.address] + entity.tags
        return text.split(whereSeparator: \.isWhitespace).allSatisfy { term in
            fields.contains { $0.localizedStandardContains(String(term)) }
        }
    }
}
