import CoreLocation
import XCTest
@testable import EFAAPI

@MainActor
final class DefaultTransitServiceTests: IntegrationTestCase {
    func testNearbyStopAndTextSearchProduceRoutableIdentifiers() async throws {
        let service = service
        let nearby = try await service.findTransitLocation(
            for: CLLocationCoordinate2D(latitude: 51.45003, longitude: 6.64181),
            filtering: .stops,
            maxNumberOfResults: 3
        )
        XCTAssertLessThanOrEqual(nearby.count, 3)
        let origin = try XCTUnwrap(nearby.first { $0.stationID == 20036308 })
        XCTAssertEqual(origin.statelessIdentifier, "20036308")
        let results = try await service.findTransitLocation(for: "Duisburg Hbf", filtering: .stops)
        let destination = try XCTUnwrap(results.first { $0.stationID == 20016032 })
        XCTAssertEqual(destination.name, "Duisburg Hbf")
        let date = try tomorrowAtNoon()
        let trip = try await service.sendTripRequest(
            origin: origin.statelessIdentifier, destination: destination.statelessIdentifier, tripDate: .departure(date)
        )
        XCTAssertEqual(trip.tripRequest.tripDateTime.depArrType, .departure)
        let routes = trip.tripRequest.itinerary.safeRoutes
        let first = try XCTUnwrap(routes.first)
        XCTAssertGreaterThanOrEqual(try XCTUnwrap(first.realtimeStartDate), date)
        XCTAssertTrue(first.partialRouteList.partialRoutes.contains { $0.pathCoordinates.count > 2 })
    }

    func testArrivalSearchHonorsTheDirectBusFilter() async throws {
        let arrival = try tomorrowAtNoon()
        var config = TripRequest.Configuration()
        config.maxChanges = 0
        config.includedMeans = [.cityBus]
        let response = try await service.sendTripRequest(
            origin: "20036308", destination: "20016032", config: config, tripDate: .arrival(arrival)
        )
        XCTAssertEqual(response.tripRequest.tripDateTime.depArrType, .arrival)
        let routes = response.tripRequest.itinerary.safeRoutes
        XCTAssertFalse(routes.isEmpty)
        for route in routes {
            XCTAssertEqual(route.numberOfChanges, 0)
            XCTAssertLessThanOrEqual(try XCTUnwrap(route.realtimeEndDate), arrival)
            let legs = route.partialRouteList.partialRoutes.filter { $0.type == "PT" }
            XCTAssertEqual(legs.map(\.meansOfTransport.motType), [.cityBus])
        }
    }

    func testStreetSearchAndWalkingLeg() async throws {
        let service = service
        let results = try await service.findTransitLocation(for: "Moers Rathausplatz 1", filtering: .noFilter)
        let address = try XCTUnwrap(results.first { $0.name.contains("Rathausplatz 1") })
        XCTAssertNil(address.stationID)
        let response = try await service.sendTripRequest(
            origin: address.statelessIdentifier, destination: "20016032", tripDate: .departure(try tomorrowAtNoon())
        )
        XCTAssertTrue(response.tripRequest.origin.contains("Rathausplatz"))
        let legs = response.tripRequest.itinerary.safeRoutes.flatMap { $0.partialRouteList.partialRoutes }
        XCTAssertTrue(legs.contains { $0.type != "PT" && $0.pathCoordinates.count > 1 })
        XCTAssertTrue(legs.contains { $0.type == "PT" })
    }
}
