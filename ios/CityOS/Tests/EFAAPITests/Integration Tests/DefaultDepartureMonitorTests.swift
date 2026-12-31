import XCTest
@testable import EFAAPI

@MainActor
final class DefaultDepartureMonitorTests: IntegrationTestCase {
    func testDepartureReturnsItsOwnStopsFromTheSelectedStation() async throws {
        let board = try await service.departureMonitor(id: 20036298)
        let departure = try XCTUnwrap(board.departures.first { !$0.isCancelled && !$0.lineIdentifier.isEmpty && $0.tripCode != nil })
        let sequence = try await service.stopSequence(
            line: departure.lineIdentifier, tripCode: try XCTUnwrap(departure.tripCode),
            stop: 20036298, scheduled: try XCTUnwrap(departure.time)
        )
        let calls = sequence.stops
        XCTAssertGreaterThan(sequence.coordinates.count, 1)
        XCTAssertEqual(calls.first?.stopID, 20036298)
        XCTAssertGreaterThan(calls.count, 1)
        XCTAssertNotNil(calls.last?.estimatedArrival)
    }

    func testFilteredBoardIncludesRegionalTrainsAndUsesBothDirections() async throws {
        let board = try await service.departureMonitor(id: 20036308)
        let line = try XCTUnwrap(board.lineIdentifiers["RB31"])
        let filtered = try await service.departureMonitor(id: 20036308, lines: line.sorted())
        XCTAssertFalse(filtered.departures.isEmpty)
        XCTAssertTrue(filtered.departures.allSatisfy { $0.symbol == "RB31" })
        XCTAssertTrue(filtered.lineIdentifiers.keys.contains("929"))
    }

    func testBoardsHaveUsableDeparturesInExpectedTimeOrder() async throws {
        let service = service
        for (id, name) in [(20036308, "Moers Bahnhof"), (20016032, "Duisburg Hbf")] {
            let board = try await service.departureMonitor(id: id)
            XCTAssertEqual(board.name, name)
            XCTAssertFalse(board.departures.isEmpty, name)
            XCTAssertTrue(board.departures.contains { !$0.symbol.isEmpty && !$0.direction.isEmpty })
            let times = board.departures.compactMap { $0.actual ?? $0.time }
            XCTAssertEqual(times.count, board.departures.count)
            XCTAssertEqual(times, times.sorted())
        }
    }
}
