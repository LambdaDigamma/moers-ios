import AppIntents
import EFAAPI
import EFAUI
import FactoryKit
import Foundation

struct TransitStopQuery: EntityStringQuery {
    @MainActor
    func suggestedEntities() async throws -> [TransitStopEntity] {
        let saved = SavedDepartureBoards(service: Container.shared.transitService())
        return saved.suggestedStops.compactMap(TransitStopEntity.init)
    }

    @MainActor
    func entities(matching string: String) async throws -> [TransitStopEntity] {
        let term = string.trimmingCharacters(in: .whitespacesAndNewlines)
        let suggestions = try await suggestedEntities()
        guard !term.isEmpty else { return suggestions }
        let local = suggestions.filter {
            $0.name.localizedStandardContains(term) || $0.locality?.localizedStandardContains(term) == true
        }
        guard term.count >= 2 else { return local }
        do {
            let stops = try await CityIntentError.loading {
                try await Container.shared.transitService().findTransitLocation(for: term, filtering: .stops)
            }
            var seen = Set<Int>()
            return (local + stops.compactMap(TransitStopEntity.init)).filter { seen.insert($0.id).inserted }
        } catch CityIntentError.unavailable where !local.isEmpty {
            return local
        }
    }

    @MainActor
    func entities(for identifiers: [Int]) async throws -> [TransitStopEntity] {
        guard !identifiers.isEmpty else { return [] }
        let saved = try await suggestedEntities()
        var stops = Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0) })
        // VRR resolves individual station IDs through the departure monitor. A saved shortcut
        // still works after its board has been removed or on another device.
        for id in Set(identifiers) where id > 0 && stops[id] == nil {
            let board = try await CityIntentError.loading {
                try await Container.shared.transitService().departureMonitor(id: id)
            }
            let stop = board.stop ?? TransitLocation(
                stationID: id, statelessIdentifier: String(id), locationType: .stop, name: board.name, description: ""
            )
            if stop.stationID == id { stops[id] = TransitStopEntity(stop) }
        }
        return identifiers.compactMap { stops[$0] }
    }
}
