import XCTest
@testable import EFAAPI
@testable import EFAUI

@MainActor
final class TripSearchViewModelTests: XCTestCase {
    func testLeaveNowUsesSearchTimeAndRefreshUsesNewTime() async throws {
        let service = RecordingTransitService()
        let model = TripSearchViewModel(transitService: service, origin: TransitStops.moers, destination: TransitStops.suggestions.last)
        let now = Date(timeIntervalSince1970: 1_798_500_000)
        await model.search(now: now)
        await model.search(now: now.addingTimeInterval(60))
        XCTAssertEqual(service.queries.map(\.date.date), [now, now.addingTimeInterval(60)])
        XCTAssertEqual(service.queries.map { $0.date.toRaw() }, [.departure, .departure])
    }

    func testArrivalSearchUsesSwappedIdentifiersAndPreferences() async throws {
        let service = RecordingTransitService()
        let address = TransitLocation(statelessIdentifier: "streetID:example", locationType: .street, name: "Street", description: "")
        let model = TripSearchViewModel(transitService: service, origin: TransitStops.moers, destination: address)
        model.options.date = .arrival(Date(timeIntervalSince1970: 1_798_500_000))
        model.options.configuration.routeType = .leastWalking
        model.options.configuration.maxChanges = 1
        model.options.configuration.includedMeans = [.regionalTrain]
        model.swapOriginDestination()
        await model.search()
        let query = try XCTUnwrap(service.queries.first)
        XCTAssertEqual(query.origin, "streetID:example")
        XCTAssertEqual(query.destination, "20036308")
        XCTAssertEqual(query.date.toRaw(), .arrival)
        XCTAssertEqual(query.date.date, model.options.date?.date)
        XCTAssertEqual(query.configuration.routeType, .leastWalking)
        XCTAssertEqual(query.configuration.maxChanges, 1)
        XCTAssertEqual(query.configuration.includedMeans, [.regionalTrain])
    }

    func testMovingASavedStopToTheOtherFieldPreservesTheRouteAndClearingOnlyAffectsOneEnd() async throws {
        let service = RecordingTransitService()
        let model = TripSearchViewModel(transitService: service, origin: TransitStops.moers, destination: TransitStops.suggestions.last)
        model.setEndpoint(TransitStops.moers, asOrigin: false)
        await model.search()
        let query = try XCTUnwrap(service.queries.first)
        XCTAssertEqual(query.origin, "20016032")
        XCTAssertEqual(query.destination, "20036308")

        model.setEndpoint(nil, asOrigin: true)
        XCTAssertNil(model.origin)
        XCTAssertEqual(model.destination?.routingIdentifier, "20036308")
        XCTAssertFalse(model.canSearch)
        model.setEndpoint(TransitStops.moers, asOrigin: true)
        XCTAssertNil(model.destination)
        XCTAssertEqual(model.origin?.routingIdentifier, "20036308")
    }

    func testIncompleteOrDuplicateEndpointsDoNotStartRequest() async {
        let service = RecordingTransitService()
        let model = TripSearchViewModel(transitService: service, origin: TransitStops.moers)
        await model.search()
        model.destination = TransitLocation(stationID: 20036308, statelessIdentifier: "20036308", locationType: .stop, name: "Bahnhof", description: "")
        await model.search()
        XCTAssertTrue(service.queries.isEmpty)
        XCTAssertTrue(model.result.empty)
    }

    func testActivityRestoresBothNamesAndIDs() async {
        let activity = TripSearchActivityData(origin: "A", destination: "B", originID: "streetID:123", destinationID: "20036308")
        let model = TripSearchViewModel(activity: activity)
        XCTAssertEqual(model.origin?.name, "A")
        XCTAssertEqual(model.destination?.name, "B")
        XCTAssertEqual(model.origin?.statelessIdentifier, "streetID:123")
        XCTAssertEqual(model.destination?.statelessIdentifier, "20036308")
    }

    func testFailureCanBeRetriedWithoutClearingTheQuery() async {
        let service = RecordingTransitService()
        let model = TripSearchViewModel(transitService: service, origin: TransitStops.moers, destination: TransitStops.suggestions.last)
        service.failure = URLError(.notConnectedToInternet)
        await model.search()
        XCTAssertNotNil(model.result.error)
        service.failure = nil
        await model.search()
        XCTAssertEqual(service.queries.count, 2)
        XCTAssertNil(model.result.error)
        XCTAssertNotNil(model.result.value)
    }

    func testAllModeGroupsAreDisjointAndCoverEverySupportedMode() async {
        let modes = TripTransportGroup.allCases.flatMap(\.modes)
        XCTAssertEqual(Set(modes), Set(TransportType.allCases))
        XCTAssertEqual(modes.count, Set(modes).count)
    }
}
