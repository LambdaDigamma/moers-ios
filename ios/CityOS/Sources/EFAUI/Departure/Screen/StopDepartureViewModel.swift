import EFAAPI
import Foundation

@MainActor
final class StopDepartureViewModel {
    let service: TransitService
    let stop: TransitLocation
    private(set) var departures: [DepartureRow.ID: DepartureRow] = [:]
    private(set) var orderedIDs: [DepartureRow.ID] = []
    private(set) var updatedAt: Date?
    private(set) var failed = false
    private var lineIdentifiers: [String: Set<String>] = [:]
    var lineFilter: Set<String>

    init(service: TransitService, stop: TransitLocation = TransitStops.moers, lineFilter: Set<String> = []) {
        self.service = service
        self.stop = stop
        self.lineFilter = lineFilter
    }

    var availableLines: [String] {
        let symbols = lineFilter.union(lineIdentifiers.keys).union(departures.values.map(\.line))
        return symbols.filter { !$0.isEmpty }.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    var visibleIDs: [DepartureRow.ID] {
        guard !lineFilter.isEmpty else { return orderedIDs }
        return orderedIDs.filter { id in
            guard let row = departures[id] else { return false }
            return lineFilter.contains(row.line)
        }
    }

    var filterDescription: String? {
        guard !lineFilter.isEmpty else { return nil }
        return availableLines.filter(lineFilter.contains).joined(separator: ", ")
    }

    private func identifiers(for filter: Set<String>) -> [String] {
        Set(filter.flatMap { lineIdentifiers[$0] ?? [] }).sorted()
    }

    func refresh() async {
        guard let id = stop.stationID else { return }
        let filter = lineFilter
        do {
            // Resolve line symbols from the current schedule. Matching only the first
            // 40 results would hide infrequent services, particularly night buses.
            let lines = identifiers(for: filter)
            var board = try await service.departureMonitor(id: id, lines: lines)
            guard !Task.isCancelled, filter == lineFilter else { return }
            if lines.isEmpty {
                lineIdentifiers = board.lineIdentifiers
                let resolved = identifiers(for: filter)
                if !resolved.isEmpty {
                    board = try await service.departureMonitor(id: id, lines: resolved)
                    guard !Task.isCancelled, filter == lineFilter else { return }
                }
            }
            lineIdentifiers.merge(board.lineIdentifiers) { _, latest in latest }
            var lookup: [DepartureRow.ID: DepartureRow] = [:]
            var order: [DepartureRow.ID] = []
            for departure in board.departures {
                let row = DepartureRow(departure: departure, now: board.date)
                if lookup.updateValue(row, forKey: row.id) == nil { order.append(row.id) }
            }
            departures = lookup
            orderedIDs = order
            updatedAt = board.date
            failed = false
        } catch {
            guard !Task.isCancelled, filter == lineFilter else { return }
            failed = true
        }
    }

    nonisolated deinit {}
}
