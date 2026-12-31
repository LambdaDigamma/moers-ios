import CoreLocation
import ModernNetworking
import XCTest
@testable import EFAAPI

@MainActor
final class TransitServiceRegressionTests: XCTestCase {
    func testNearbyStopsAreSortedLimitedAndRoutable() async throws {
        let loader = FileLoader(resource: "Data/TransitNearby", fileExtension: "xml")
        let service = DefaultTransitService(loader: loader)
        let results = try await service.findTransitLocation(
            for: CLLocationCoordinate2D(latitude: 51.45003, longitude: 6.64181),
            filtering: .stops,
            maxNumberOfResults: 1
        )

        XCTAssertEqual(loader.queryValue("name_sf"), "6.64181:51.45003:WGS84[DD.DDDDD]")
        XCTAssertEqual(results.count, 1)
        let stop = try XCTUnwrap(results.first)
        XCTAssertEqual(stop.name, "Moers Bahnhof")
        XCTAssertEqual(stop.stationID, 20036308)
        XCTAssertEqual(stop.statelessIdentifier, "20036308")
        XCTAssertEqual(stop.coordinates?.latitude, 51.45007)
    }

    func testUnmatchedSearchIgnoresIncompleteInputEcho() async throws {
        let xml = #"<itdOdvName state="notidentified"><odvNameElem>Unbekannt</odvNameElem></itdOdvName>"#
        let name = try DefaultTransitService.defaultDecoder().decode(ODVName.self, from: Data(xml.utf8))
        XCTAssertTrue(try XCTUnwrap(name.elements).isEmpty)
    }

    func testRecentAddressHasNoBoardAndNeedsNoCoordinates() async throws {
        let xml = """
        <odvNameElem id="91" anyType="singlehouse" matchQuality="100000" stateless="address:91" locality="Moers">
            Moers, Rathausplatz 1
        </odvNameElem>
        """
        let element = try DefaultTransitService.defaultDecoder().decode(ODVNameElement.self, from: Data(xml.utf8))
        let address = TransitLocation(odvNameElement: element)
        XCTAssertNil(address.stationID)
        XCTAssertEqual(address.name, "Moers, Rathausplatz 1")
        let data = try JSONEncoder().encode(address)
        XCTAssertEqual(try JSONDecoder().decode(TransitLocation.self, from: data), address)
    }

    func testDepartureMonitorUsesExpectedOrderAndKeepsPlatformChangesAndCancellations() async throws {
        let loader = FileLoader(resource: "Data/TransitBoard", fileExtension: "xml")
        let board = try await DefaultTransitService(loader: loader).departureMonitor(id: 20036308)
        XCTAssertEqual(board.name, "Moers Bahnhof")
        XCTAssertEqual(board.stop?.stationID, 20036308)
        XCTAssertEqual(board.stop?.name, "Moers Bahnhof")
        XCTAssertEqual(board.departures.map(\.symbol), ["921", "913", "929"])
        XCTAssertEqual(board.departures.map(\.isCancelled), [false, false, true])
        let delayed = try XCTUnwrap(board.departures.first { $0.symbol == "913" })
        XCTAssertEqual(delayed.tripCode, 101)
        XCTAssertEqual(delayed.sanitizedPlatform, "12A")
        XCTAssertEqual(delayed.plannedPlatform, "7")
        XCTAssertEqual(board.departures.first?.platform, "1")
        XCTAssertEqual(try XCTUnwrap(delayed.actual).timeIntervalSince(XCTUnwrap(delayed.time)), 600)
    }

    func testLineFilterKeepsVariantsAndCombinesDirectionsAcrossTimetableChanges() async throws {
        var outbound = ITDServingLine.stub()
        outbound.stateless = "ddb:90RE4:2:R:j27"
        outbound.symbol = "RE42"
        var inbound = outbound
        inbound.stateless = "ddb:90RE4:2:H:j26"
        let board = DepartureMonitorData(date: .now, name: "Duisburg Hbf", departures: [], servingLines: [outbound, inbound])
        XCTAssertEqual(board.lineIdentifiers["RE42"], ["ddb:90RE4:2:"])
        let loader = FileLoader(resource: "Data/TransitBoard", fileExtension: "xml")
        _ = try await DefaultTransitService(loader: loader).departureMonitor(id: 20016032, lines: ["ddb:90RE4:2:"])
        XCTAssertEqual(loader.queryValue("line"), "ddb:90RE4:2:")
        XCTAssertEqual(loader.queryValue("lsShowTrainsExplicit"), "1")
    }

    func testCompactTrainNamesPreserveServiceNumbersAndFilterKeys() async {
        var train = ITDServingLine.stub()
        train.symbol = "ICE 1748 InterCityExpress"
        train.stateless = "ddb:12345: :H:j27"
        let board = DepartureMonitorData(date: .now, name: "Duisburg Hbf", departures: [], servingLines: [train])
        XCTAssertEqual(board.lineIdentifiers["ICE 1748"], ["ddb:12345::"])
        XCTAssertEqual(TransitName.line("FLX 1339 FlixTrain"), "FLX 1339")
        XCTAssertEqual(TransitName.line("IC 2009 InterCity"), "IC 2009")
        XCTAssertEqual(TransitName.line("Bus 3 Express"), "Bus 3 Express")
    }

    func testTrainWithoutNoTrainElementCanAppearInTheServingLineList() async throws {
        let xml = """
        <itdServingLine code="1" number="RB31" symbol="RB31" motType="13" direction="Xanten Bahnhof"
            realtime="0" destID="3" stateless="ddb:90E31: :H:j27"/>
        """
        let train = try DefaultTransitService.defaultDecoder().decode(ITDServingLine.self, from: Data(xml.utf8))
        XCTAssertNil(train.noTrain)
        XCTAssertEqual(train.monitorLine, "ddb:90E31::")
    }

    func testDepartureCanBeCancelledAtOneStopOrForTheEntireTrip() async {
        var departure = ITDDeparture.stub()
        departure.realtimeStatus = "DEPARTURE_CANCELLED"
        XCTAssertTrue(departure.isCancelled)
        departure.realtimeStatus = nil
        departure.realtimeTripStatus = "TRIP_CANCELLED|MONITORED"
        XCTAssertTrue(departure.isCancelled)
        departure.realtimeTripStatus = nil
        departure.servingLine.noTrain = ITDNoTrain(name: nil, fullName: nil, delay: -9999)
        XCTAssertTrue(departure.isCancelled)
    }

    func testSearchUsesBerlinDatesAndForwardsTheSelectedOptions() async throws {
        let loader = FileLoader(resource: "Data/TransitTrip", fileExtension: "xml")
        let service = DefaultTransitService(loader: loader)
        var options = TripRequest.Configuration()
        options.maxChanges = 0
        options.routeType = .leastInterchange
        options.useRealtime = false
        options.wheelchair = true
        options.changeSpeed = .slow
        options.includedMeans = [.cityBus, .regionalTrain]
        let date = try Date("2026-07-14T22:05:00Z", strategy: .iso8601)
        _ = try await service.sendTripRequest(
            origin: "20036308", destination: "20016032", config: options, tripDate: .arrival(date)
        )

        XCTAssertEqual(loader.queryValue("itdDateDayMonthYear"), "15072026")
        XCTAssertEqual(loader.queryValue("itdTime"), "0005")
        XCTAssertEqual(loader.queryValue("itdTripDateTimeDepArr"), "arr")
        XCTAssertEqual(loader.queryValue("maxChanges"), "0")
        XCTAssertEqual(loader.queryValue("routeType"), "LEASTINTERCHANGE")
        XCTAssertEqual(loader.queryValue("useRealtime"), "0")
        XCTAssertEqual(loader.queryValue("changeSpeed"), "slow")
        XCTAssertEqual(loader.queryValue("imparedOptionsActive"), "1")
        XCTAssertEqual(loader.queryValue("wheelchair"), "1")
        XCTAssertEqual(loader.queryValue("includedMeans"), "checkbox")
        XCTAssertEqual(loader.queryValue("inclMOT_5"), "1")
        XCTAssertEqual(loader.queryValue("inclMOT_13"), "1")
        XCTAssertNil(loader.queryValue("inclMOT_0"))
    }

    func testJourneyHasUnambiguousNamesLocalTimesAndWGS84Path() async throws {
        let loader = FileLoader(resource: "Data/TransitTrip", fileExtension: "xml")
        let service = DefaultTransitService(loader: loader)
        let response = try await service.sendTripRequest(
            origin: 20036308, destination: 20016032, tripDate: .departure(.now)
        )
        XCTAssertNil(loader.queryValue("includedMeans"))
        XCTAssertNil(loader.queryValue("imparedOptionsActive"))
        XCTAssertEqual(response.tripRequest.origin, "Moers Bahnhof")
        XCTAssertEqual(response.tripRequest.destination, "Duisburg Hbf")
        XCTAssertEqual(response.now, try Date("2026-12-31T09:19:00Z", strategy: .iso8601))
        let route = try XCTUnwrap(response.tripRequest.itinerary.safeRoutes.first)
        XCTAssertFalse(route.isCancelled)
        XCTAssertEqual(route.targetStartDate, try Date("2026-12-31T09:28:00Z", strategy: .iso8601))
        XCTAssertEqual(route.realtimeStartDate, try Date("2026-12-31T09:46:00Z", strategy: .iso8601))
        let leg = try XCTUnwrap(route.partialRouteList.partialRoutes.first)
        XCTAssertEqual(leg.pathCoordinates.count, 3)
        XCTAssertEqual(leg.pathCoordinates.first?.latitude, 51.45003)
        XCTAssertEqual(leg.pathCoordinates.first?.longitude, 6.64181)
    }

    func testCancelledLegCancelsTheRoute() async throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "Data/TransitTrip", withExtension: "xml"))
        let xml = try String(contentsOf: url, encoding: .utf8)
            .replacingOccurrences(of: "MONITORED", with: "TRIP_CANCELLED|MONITORED")
        let response = try DefaultTransitService.defaultDecoder().decode(TripResponse.self, from: Data(xml.utf8))
        let route = try XCTUnwrap(response.tripRequest.itinerary.safeRoutes.first)
        XCTAssertTrue(try XCTUnwrap(route.partialRouteList.partialRoutes.first).isCancelled)
        XCTAssertTrue(route.isCancelled)
    }

    func testStopTimesUseScheduledBoardingAndOnlyIncludeStopsBeforeAlighting() async throws {
        let journey = DefaultTransitService(loader: FileLoader(resource: "Data/TransitTrip", fileExtension: "xml"))
        let response = try await journey.sendTripRequest(
            origin: 20036308, destination: 20016032, tripDate: .departure(.now)
        )
        let route = try XCTUnwrap(response.tripRequest.itinerary.safeRoutes.first)
        let leg = try XCTUnwrap(route.partialRouteList.partialRoutes.first)
        let loader = FileLoader(resource: "Data/TransitTripStopTimes", fileExtension: "xml")
        let stops = try await DefaultTransitService(loader: loader).intermediateStops(for: leg)

        XCTAssertEqual(loader.queryValue("line"), "ddb:90E31: :R:j27")
        XCTAssertEqual(loader.queryValue("tripCode"), "183")
        XCTAssertEqual(loader.queryValue("stopID"), "20036308")
        XCTAssertEqual(loader.queryValue("date"), "20261231")
        XCTAssertEqual(loader.queryValue("time"), "1028")
        XCTAssertEqual(stops.map(\.stopID), [20016537])
        XCTAssertEqual(stops.first?.estimatedArrival, try Date("2026-12-31T09:50:00Z", strategy: .iso8601))
    }

    func testBoardStopTimesBeginAtBoardingAndIncludeTheTerminus() async throws {
        let loader = FileLoader(resource: "Data/TransitTripStopTimes", fileExtension: "xml")
        let calls = try await DefaultTransitService(loader: loader).stopTimes(
            line: "ddb:90E31: :R:j27", tripCode: 183, stop: 20016537,
            scheduled: try Date("2026-12-31T09:32:00Z", strategy: .iso8601)
        )
        XCTAssertEqual(calls.map(\.stopID), [20016537, 20016032, 20016078])
        XCTAssertEqual(loader.queryValue("time"), "1032")
        XCTAssertEqual(loader.queryValue("stopID"), "20016537")
    }

    func testUnavailableTimetableReturnsSpecificErrorInsteadOfEmptyRoutes() async throws {
        let loader = FileLoader(resource: "Data/TransitOutsideSchedule", fileExtension: "xml")
        let service = DefaultTransitService(loader: loader)
        do {
            _ = try await service.sendTripRequest(origin: 20036308, destination: 20016032, tripDate: .departure(.now))
            XCTFail("Expected a schedule error")
        } catch let error as DateError {
            XCTAssertEqual(error, .dateOutsideOfSchedulePeriod)
        }
    }

    func testTransportAndHTTPFailuresRemainDistinct() async throws {
        let serverError = FileLoader(statusCode: .internalServerError, resource: "Data/TransitBoard", fileExtension: "xml")
        let cases: [(HTTPLoader, HTTPError.Code)] = [(MockLoader(), .cannotConnect), (serverError, .invalidResponse)]
        for (loader, expectedCode) in cases {
            do {
                _ = try await DefaultTransitService(loader: loader).departureMonitor(id: 20036308)
                XCTFail("Expected a transport or HTTP error")
            } catch let error as HTTPError {
                XCTAssertEqual(error.code, expectedCode)
            }
        }
    }
}
