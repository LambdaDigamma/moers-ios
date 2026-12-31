import XCTest
@testable import EFAAPI

@MainActor
final class DefaultServiceMockedTests: XCTestCase {
    func test_has_17_query_endpoints() async {
        XCTAssertEqual(QueryEndpoints.allCases.count, 17)
    }

    func test_execute_stop_finder_request_list() async throws {
        let loader = FileLoader(resource: "Data/StopFinder_List", fileExtension: "xml")
        let service = DefaultTransitService(loader: loader)
        let response = try await service.sendRawStopFinderRequest(searchText: "König")
        XCTAssertEqual(response.language.count, 2)
        XCTAssertEqual(response.stopFinderRequest.odv.name?.elements?.count, 268)
        let expected = ITDDateTime(
            ttpFrom: "20211101", ttpTo: "20220430",
            date: ITDDate(weekday: 6, year: 2021, month: 12, day: 10),
            time: ITDTime(hour: 0, minute: 31)
        )
        XCTAssertEqual(response.stopFinderRequest.dateTime, expected)
        XCTAssertEqual(response.stopFinderRequest.odv.usage, ODVUsageType.sf)
        XCTAssertEqual(response.stopFinderRequest.odv.name?.input?.name, "König")
    }

    func test_execute_stop_finder_request_list_objectfilter() async throws {
        let loader = FileLoader(resource: "Data/StopFinder_List_ObjectFilter", fileExtension: "xml")
        let service = DefaultTransitService(loader: loader)
        let response = try await service.sendRawStopFinderRequest(searchText: "Duisburg Hbf", objectFilter: [.stops])
        XCTAssertEqual(response.language.count, 2)
        XCTAssertEqual(response.stopFinderRequest.odv.objectFilter, [.stops])
        XCTAssertEqual(response.stopFinderRequest.odv.name?.elements?.count, 3)
    }

    func testDecodeIdentifiedTripRequest() async throws {
        let response = try load(TripResponse.self, resource: "TripRequest")
        XCTAssertEqual(response.sessionID, "EFAOPENSERVICE2_1730994392")
        XCTAssertEqual(response.tripRequest.itinerary.safeRoutes.count, 4)
        XCTAssertEqual(response.tripRequest.origin, "Moers Bahnhof")
        XCTAssertEqual(response.tripRequest.destination, "Duisburg Hbf")
    }

    func testEmptyViaLocationHasNoCandidates() async throws {
        let via = try load(ODV.self, resource: "TripODVs")
        XCTAssertEqual(via.usage, .via)
        XCTAssertTrue(try XCTUnwrap(via.name?.elements).isEmpty)
    }

    func testOlderRouteResponsesWithoutPathData() async throws {
        let samples = [
            ("RouteList", 5),
            ("TripRequest1", 6),
            ("TripRequest2", 6),
            ("TripRequest3", 4),
            ("TripRequest4", 4)
        ]
        for (resource, expectedCount) in samples {
            let response = try load(TripResponse.self, resource: resource)
            let routes = response.tripRequest.itinerary.safeRoutes
            XCTAssertEqual(routes.count, expectedCount, resource)
            let first = try XCTUnwrap(routes.first?.partialRouteList.partialRoutes.first)
            XCTAssertTrue(first.pathCoordinates.isEmpty, resource)
            XCTAssertNotNil(first.points.usageDeparture?.dateTime.parsedDate, resource)
        }
    }

    func testStreetOriginIsNotReplacedByANearbyStop() async throws {
        let response = try load(TripResponse.self, resource: "TripRequestFromStreet")
        XCTAssertNotNil(response.tripRequest.odv.origin?.assignedStops)
        XCTAssertEqual(response.tripRequest.origin, "Moers, Adlerstraße")
        XCTAssertEqual(response.tripRequest.destination, "Aachen, Hbf")
        XCTAssertEqual(response.tripRequest.itinerary.safeRoutes.count, 7)
    }

    func testGeoObjectProvidesLineShapeWithoutInventingTripTimes() async throws {
        let response = try load(GeoITDRequest.self, resource: "GeoobjectRequest")
        XCTAssertEqual(response.sessionID, "EFAOPENSERVICE1_694578156")
        let lines = response.geoObjectRequest.geoObject.geoObjectLineResponse.lineItemList.lineItems
        let line = try XCTUnwrap(lines.first)
        XCTAssertEqual(line.points.count, 13)
        XCTAssertEqual(line.pathCoordinates.flatMap(\.coordinateBaseElemList.coordinates).count, 543)
        XCTAssertNil(line.points.first?.dateTime.parsedDate)
    }

    private func load<T: Decodable>(_ type: T.Type, resource: String) throws -> T {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "Data/\(resource)", withExtension: "xml"))
        return try DefaultTransitService.defaultDecoder().decode(type, from: Data(contentsOf: url))
    }
}
