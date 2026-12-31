import Foundation
@testable import EFAAPI

@MainActor
final class RecordingTransitService: StaticTransitService {
    var queries: [RecordedTransitQuery] = []
    var tripResponse: TripResponse?
    var requestedStops: [Station.ID] = []
    var board: [ITDDeparture] = []
    var servingLines: [ITDServingLine] = []
    var requestedLines: [[String]] = []
    var failure: Error?
    var stopPoints: [ITDPoint] = []
    private(set) var stopRequests = 0

    override func stopTimes(line: String, tripCode: Int, stop: Stop.ID, scheduled: Date) async throws -> [ITDPoint] {
        stopRequests += 1
        if let failure { throw failure }
        return stopPoints
    }

    override func sendTripRequest(
        origin: String, destination: String, config: TripRequest.Configuration, tripDate: TripDate
    ) async throws -> TripResponse {
        queries.append(.init(origin: origin, destination: destination, configuration: config, date: tripDate))
        if let failure { throw failure }
        if let tripResponse { return tripResponse }
        return try await super.sendTripRequest(origin: origin, destination: destination, config: config, tripDate: tripDate)
    }

    override func departureMonitor(id: Station.ID, lines: [String]) async throws -> DepartureMonitorData {
        requestedStops.append(id)
        requestedLines.append(lines)
        if let failure { throw failure }
        return DepartureMonitorData(date: .now, name: "Test", departures: board.map(DepartureViewModel.init(departure:)),
                                    servingLines: servingLines + board.map(\.servingLine))
    }

    nonisolated deinit {}
}
