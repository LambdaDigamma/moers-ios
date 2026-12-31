import XCTest
@testable import EFAAPI
@testable import EFAUI

@MainActor
final class TripPagingTests: XCTestCase {
    func testExtendingBothEndsKeepsTheQueryAndUpdatesOverlappingDelayedTripsInPlace() async throws {
        let service = RecordingTransitService()
        let model = TripSearchViewModel(transitService: service, origin: TransitStops.moers, destination: TransitStops.suggestions.last)
        model.options.configuration.maxChanges = 1
        service.tripResponse = try page(hours: [11, 12, 13], delay: 2)
        await model.search()
        XCTAssertEqual(model.initialExtension, .later)
        let original = model.routeIDs
        let last = try XCTUnwrap(original.last)
        let next = try XCTUnwrap(model.routes[last]?.realtimeStartDate).addingTimeInterval(60)
        let previous = try XCTUnwrap(model.routes[original[0]]?.realtimeEndDate).addingTimeInterval(-60)

        service.tripResponse = try page(hours: [13, 14, 15], delay: 4)
        try await model.loadMore(.later)
        XCTAssertEqual(model.routeIDs.count, 5)
        XCTAssertEqual(Array(model.routeIDs.prefix(3)), original)
        let updated = try XCTUnwrap(model.routes[last])
        XCTAssertEqual(updated.realtimeStartDate, next.addingTimeInterval(60))
        XCTAssertEqual(model.cachedTrip(for: updated)?.response.updatedAt, service.tripResponse?.now)
        service.tripResponse = try page(hours: [9, 10, 11], delay: 2)
        try await model.loadMore(.earlier)
        XCTAssertEqual(model.routeIDs.count, 7)
        XCTAssertEqual(Array(model.routeIDs.dropFirst(2).prefix(3)), original)
        XCTAssertEqual(service.queries.dropFirst().map(\.date.date), [next, previous])
        XCTAssertEqual(service.queries.map { $0.date.toRaw() }, [.departure, .departure, .arrival])
        XCTAssertEqual(service.queries.map(\.configuration.maxChanges), [1, 1, 1])
        XCTAssertNil(model.options.date)
        XCTAssertNotNil(model.cachedTrip(for: try XCTUnwrap(model.routes[model.routeIDs[0]])))
    }

    func testArrivalSearchCanRetryAndStopsAtARepeatedPageUntilANewSearch() async throws {
        let service = RecordingTransitService()
        let model = TripSearchViewModel(transitService: service, origin: TransitStops.moers, destination: TransitStops.suggestions.last)
        model.options.date = .arrival(.now)
        service.tripResponse = try page(hours: [11, 12])
        await model.search()
        XCTAssertEqual(model.initialExtension, .earlier)
        let original = model.routeIDs
        service.failure = URLError(.notConnectedToInternet)
        do {
            try await model.loadMore(.earlier)
            XCTFail("Expected a failed request")
        } catch {
            XCTAssertEqual((error as? URLError)?.code, .notConnectedToInternet)
        }
        XCTAssertEqual(model.routeIDs, original)
        XCTAssertNotNil(model.nextDate(for: .earlier))
        XCTAssertNil(model.result.error)
        service.failure = nil
        try await model.loadMore(.earlier)
        XCTAssertEqual(model.routeIDs, original)
        XCTAssertNil(model.nextDate(for: .earlier))
        XCTAssertNotNil(model.nextDate(for: .later))
        service.tripResponse = try page(hours: [9])
        await model.search()
        XCTAssertEqual(model.routeIDs.count, 1)
        XCTAssertNotNil(model.nextDate(for: .earlier))
        XCTAssertTrue(Set(model.routeIDs).isDisjoint(with: original))
    }

    private func page(hours: [Int], delay: Int = 0) throws -> TripResponse {
        let routes = try hours.map { hour in
            let xml = """
            <itdRoute idx="1" active="1" selected="1" changes="0" distance="0" routeIndex="1" searchMode="0"
                      cTime="1" vehicleTime="17" publicDuration="00:17" alternative="0">
              <itdPartialRouteList>
                <itdPartialRoute type="PT" active="1" timeMinute="17" bookingCode="S0" partialRouteType="normal" bufBef="-1" bufAft="-1">
                  \(point(hour: hour, minute: 28, delay: delay, usage: "departure", stop: 20036308))
                  \(point(hour: hour, minute: 45, delay: delay, usage: "arrival", stop: 20016032))
                  <itdMeansOfTransport name="RB 31" shortname="RB 31" symbol="RB31" type="6" motType="13" destination="Duisburg Hbf"
                                       network="ddb" TTB="0" STT="0" ROP="0" stateless="ddb:90E31" tC="1" lineDisplay="line">
                    <motDivaParams line="90E31" project="j27" direction="R" supplement=" " network="ddb"/>
                  </itdMeansOfTransport>
                </itdPartialRoute>
              </itdPartialRouteList>
              <itdFare cFEPR="1"/><itdInfoTextList/>
            </itdRoute>
            """
            return try DefaultTransitService.defaultDecoder().decode(ITDRoute.self, from: Data(xml.utf8))
        }
        let date = Date(timeIntervalSince1970: 1_798_500_000 + Double(delay * 60))
        let request = TripRequest(
            requestID: 0, odv: [],
            tripDateTime: .init(depArrType: .departure, dateTime: .stub(date: date), dateRange: .init(dates: [])),
            itinerary: .init(routeList: .init(routes: routes)), tripOptions: .init(userDefined: true)
        )
        return TripResponse(language: "de", sessionID: "0", now: date, tripRequest: request)
    }

    private func point(hour: Int, minute: Int, delay: Int, usage: String, stop: Int) -> String {
        """
        <itdPoint stopID="\(stop)" usage="\(usage)" area="0" name="Stop" nameWO="Stop" place="Moers" platformName="1"
                  x="6.64" y="51.45" mapName="WGS84" omc="1" placeID="1">
          <itdDateTime><itdDate year="2026" month="12" day="31" weekday="5"/><itdTime hour="\(hour)" minute="\(minute + delay)"/></itdDateTime>
          <itdDateTimeTarget><itdDate year="2026" month="12" day="31" weekday="5"/><itdTime hour="\(hour)" minute="\(minute)"/></itdDateTimeTarget>
        </itdPoint>
        """
    }
}
