import XCTest
@testable import EFAAPI

@MainActor
final class SavedTripTests: XCTestCase {
    func testSaveAndRemovePreserveTheSelectedRouteUntilRemoval() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let center = NotificationCenter()
        let service = DefaultTripService(notificationCenter: center, directory: directory)
        let activated = XCTNSNotificationExpectation(name: .activatedTrip, object: nil, notificationCenter: center)
        let deactivated = XCTNSNotificationExpectation(name: .deactivatedTrip, object: nil, notificationCenter: center)
        let trip = try await exampleTrip()

        try service.update(trip)
        let freshReader = DefaultTripService(directory: directory)
        let saved = try XCTUnwrap(freshReader.currentTrip)
        let route = try XCTUnwrap(saved.response.route)
        let leg = try XCTUnwrap(route.partialRouteList.partialRoutes.first)
        XCTAssertEqual(saved.request.origin.name, "Moers Bahnhof")
        XCTAssertEqual(saved.response.updatedAt, try Date("2026-12-31T09:19:00Z", strategy: .iso8601))
        XCTAssertEqual(saved.response.lines.first?.plannedDeparture, route.targetStartDate)
        XCTAssertEqual(saved.response.lines.first?.plannedArrival, route.targetEndDate)
        XCTAssertEqual(route.realtimeEndDate, try Date("2026-12-31T10:03:00Z", strategy: .iso8601))
        XCTAssertEqual(leg.meansOfTransport.lineIdentifier, "ddb:90E31: :R:j27")
        XCTAssertEqual(leg.pathCoordinates.count, 3)
        XCTAssertEqual(leg.pathCoordinates.last?.latitude, 51.43040)
        XCTAssertEqual(leg.pathCoordinates.last?.longitude, 6.77656)

        try service.update(nil)
        XCTAssertNil(freshReader.currentTrip)
        await fulfillment(of: [activated, deactivated], timeout: 1, enforceOrder: true)
    }

    func testLegacySummaryRemainsReadableWithoutARoute() async throws {
        let data = Data(#"{"lines":[]}"#.utf8)
        let oldResponse = try JSONDecoder().decode(CachedEfaTripResponse.self, from: data)
        XCTAssertNil(oldResponse.route)
        XCTAssertTrue(oldResponse.lines.isEmpty)
    }

    func testFailedSaveDoesNotAnnounceActivation() async throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try Data().write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let center = NotificationCenter()
        let service = DefaultTripService(notificationCenter: center, directory: file)
        let activation = XCTNSNotificationExpectation(name: .activatedTrip, object: nil, notificationCenter: center)
        activation.isInverted = true
        let trip = try await exampleTrip()

        XCTAssertThrowsError(try service.update(trip))
        await fulfillment(of: [activation], timeout: 0.05)
    }

    private func exampleTrip() async throws -> CachedEFATrip {
        let service = DefaultTransitService(loader: FileLoader(resource: "Data/TransitTrip", fileExtension: "xml"))
        let response = try await service.sendTripRequest(
            origin: 20036308, destination: 20016032, tripDate: .departure(.now)
        )
        let route = try XCTUnwrap(response.tripRequest.itinerary.safeRoutes.first)
        let leg = try XCTUnwrap(route.partialRouteList.partialRoutes.first)
        let departure = try XCTUnwrap(route.targetStartDate)
        let origin = CachedEFAStation(id: "20036308", name: response.tripRequest.origin)
        let destination = CachedEFAStation(id: "20016032", name: response.tripRequest.destination)
        let line = CachedPartialLine(
            id: leg.meansOfTransport.lineIdentifier,
            origin: origin,
            destination: destination,
            plannedDeparture: departure,
            plannedArrival: try XCTUnwrap(route.targetEndDate)
        )
        return CachedEFATrip(
            request: .init(tripDate: .departure(departure), origin: origin, destination: destination),
            response: .init(lines: [line], route: route, updatedAt: response.now)
        )
    }
}
