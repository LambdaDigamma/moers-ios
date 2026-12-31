import EFAAPI
import Foundation

/// Only user choices persist. Each screen reads departures from the current VRR timetable.
public final class SavedDepartureBoards {
    private struct Selection: Codable {
        let stop: TransitLocation
        let lines: Set<String>
    }

    private static let key = "transit.departureBoards"
    private let defaults: UserDefaults
    private let service: TransitService
    private(set) var boards: [StopDepartureViewModel]

    public init(service: TransitService, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.service = service
        if let data = defaults.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode([Selection].self, from: data) {
            boards = saved.map { StopDepartureViewModel(service: service, stop: $0.stop, lineFilter: $0.lines) }
        } else {
            boards = [StopDepartureViewModel(service: service)]
        }
    }

    public var savedStops: [TransitLocation] { boards.map(\.stop) }

    public var suggestedStops: [TransitLocation] {
        TransitStops.distinct(savedStops + TransitStops.suggestions, stopsOnly: true)
    }

    /// Use the same line filters, cancellation status and real-time updates as the visible board.
    public func departures(at stop: TransitLocation) async throws -> [DepartureRow] {
        let board = board(at: stop)
        await board.refresh()
        try Task.checkCancellation()
        guard !board.failed else { throw URLError(.cannotLoadFromNetwork) }
        return board.visibleIDs.compactMap { board.departures[$0] }
    }

    func board(at stop: TransitLocation) -> StopDepartureViewModel {
        board(for: stop.transitID) ?? StopDepartureViewModel(service: service, stop: stop)
    }

    func board(for id: String) -> StopDepartureViewModel? {
        boards.first { $0.stop.transitID == id }
    }

    func add(_ stop: TransitLocation) {
        guard stop.locationType == .stop, let id = stop.stationID, id > 0 else { return }
        let existing = board(for: stop.transitID)
        boards.removeAll { $0.stop.stationID == id }
        boards.insert(existing ?? StopDepartureViewModel(service: service, stop: stop), at: 0)
        save()
    }

    func remove(_ board: StopDepartureViewModel) {
        boards.removeAll { $0 === board }
        save()
    }

    func setLines(_ lines: Set<String>, for board: StopDepartureViewModel) {
        board.lineFilter = lines
        save()
    }

    private func save() {
        let values = boards.map { Selection(stop: $0.stop, lines: $0.lineFilter) }
        if let data = try? JSONEncoder().encode(values) { defaults.set(data, forKey: Self.key) }
    }

    nonisolated deinit {}
}
