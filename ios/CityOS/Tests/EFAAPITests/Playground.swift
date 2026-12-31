import XCTest
@testable import EFAAPI

@MainActor
final class Playground: IntegrationTestCase {
    func testExactMatchWithEmbeddedStationMap() async throws {
        let locations = try await service.findTransitLocation(for: "Moers Königlicher Hof", filtering: .stops)
        let station = try XCTUnwrap(locations.first { $0.stationID == 20036298 })
        XCTAssertTrue(station.name.contains("Königlicher Hof"))
    }
}
