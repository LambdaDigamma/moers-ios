import EFAAPI
import XCTest
@testable import Moers

@MainActor
final class CityTransitConnectionTests: XCTestCase {
    func testConnectionKeepsBothStopIdentitiesAndActualTimesAndSkipsCancelledTrips() async throws {
        let stops = try await TransitStopEntity.defaultQuery.entities(for: [20_036_308, 20_016_032])
        let from = try XCTUnwrap(stops.first)
        let to = try XCTUnwrap(stops.last)
        let trip = try XCTUnwrap(TransitConnectionEntity(route(), from: from, to: to))
        XCTAssertEqual(trip.origin.id, 20_036_308)
        XCTAssertEqual(trip.destination.id, 20_016_032)
        XCTAssertEqual(trip.lines, ["RB31"])
        XCTAssertEqual(trip.transfers, 0)
        XCTAssertEqual(Calendar.moers.component(.minute, from: trip.departure), 33)
        XCTAssertEqual(Calendar.moers.component(.minute, from: trip.arrival), 49)
        XCTAssertEqual(trip.arrival.timeIntervalSince(trip.departure), 16 * 60)
        let cancelled = try route(status: "TRIP_CANCELLED")
        XCTAssertNil(TransitConnectionEntity(cancelled, from: from, to: to))
    }

    private func route(status: String = "") throws -> ITDRoute {
        let xml = """
        <itdRoute idx="1" active="1" selected="1" changes="0" distance="0" routeIndex="1" searchMode="0"
                  cTime="1" vehicleTime="17" publicDuration="00:17" alternative="0">
          <itdPartialRouteList>
            <itdPartialRoute type="PT" active="1" timeMinute="17" bookingCode="S0" partialRouteType="normal"
                             bufBef="-1" bufAft="-1" realtimeStatus="\(status)">
              \(point("departure", id: 20_036_308, scheduled: 28, expected: 33))
              \(point("arrival", id: 20_016_032, scheduled: 45, expected: 49))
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

    private func point(_ usage: String, id: Int, scheduled: Int, expected: Int) -> String {
        let date = #"<itdDate year="2026" month="12" day="31" weekday="5"/>"#
        return """
        <itdPoint stopID="\(id)" usage="\(usage)" area="0" name="Stop" nameWO="Stop" place="Moers" platformName="1"
                  x="6.64" y="51.45" mapName="WGS84" omc="1" placeID="1">
          <itdDateTime>\(date)<itdTime hour="12" minute="\(expected)"/></itdDateTime>
          <itdDateTimeTarget>\(date)<itdTime hour="12" minute="\(scheduled)"/></itdDateTimeTarget>
        </itdPoint>
        """
    }
}
