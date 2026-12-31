import XCTest
@testable import EFAAPI

@MainActor
final class DefaultGeoobjectTests: IntegrationTestCase {
    func testCurrentLineHasGeometryAndIntermediateStops() async throws {
        let service = service
        // A line identifier includes the timetable year. Obtain it from an active journey.
        let trip = try await service.sendTripRequest(
            origin: 20036308, destination: 20016032, tripDate: .departure(try tomorrowAtNoon())
        )
        let legs = trip.tripRequest.itinerary.safeRoutes.flatMap { $0.partialRouteList.partialRoutes }
        let leg = try XCTUnwrap(legs.first {
            $0.type == "PT" && !$0.isCancelled
                && $0.points.usageDeparture?.stopID == 20036308 && $0.points.usageArrival?.stopID == 20016032
        })
        let response = try await service.geoObject(lines: [leg.meansOfTransport])
        let lines = response.geoObjectRequest.geoObject.geoObjectLineResponse.lineItemList.lineItems
        let line = try XCTUnwrap(lines.first)
        XCTAssertFalse(line.points.isEmpty)
        XCTAssertTrue(line.pathCoordinates.contains { $0.coordinateBaseElemList.coordinates.count > 1 })

        let stops = try await service.intermediateStops(for: leg)
        XCTAssertFalse(stops.isEmpty)
        XCTAssertTrue(stops.allSatisfy { $0.stopID != 20036308 && $0.stopID != 20016032 && !$0.name.isEmpty })
        XCTAssertTrue(stops.contains { $0.estimatedArrival != nil })
    }
}
