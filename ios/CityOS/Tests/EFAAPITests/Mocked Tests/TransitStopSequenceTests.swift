import XCTest
@testable import EFAAPI

@MainActor
final class TransitStopSequenceTests: XCTestCase {
    func testLineMapCollapsesAdjacentStationAndPlatformVariantsButKeepsLoops() throws {
        let millingen = try point(id: 20037031)
        let moers = try point(id: 20036308)
        let terminus = try point(id: 20036264, platform: "2")
        let map = [
            try point(id: 20037031, platform: "DB2"), millingen, millingen, moers, moers, moers, moers, moers,
            try point(id: 20016537), terminus, try point(id: 20036264, platform: "1"), moers
        ]
        XCTAssertEqual(map.stationVisits.map(\.stopID), [20037031, 20036308, 20016537, 20036264, 20036308])
    }

    func testSeparateEntrancesAndDifferentScheduledVisitsSurvive() throws {
        let points = [
            try point(id: 20016078), try point(id: 20016032), try point(id: 20016256),
            try point(id: 20036264, minute: 24), try point(id: 20036264, minute: 29)
        ]
        XCTAssertEqual(points.stationVisits, points)
    }

    func testStopSequenceCarriesTimesAndTheShapeStartingAtBoarding() throws {
        let xml = """
        <itdRequest><itdStopSeqCoordRequest>
          <stopSeq>\(pointXML(id: 20036296, platform: "4", minute: 4))\(pointXML(id: 20036264, platform: "2", minute: 24))</stopSeq>
          <itdPathCoordinates><itdCoordinateString>6.620500,51.452715 6.529038,51.436506</itdCoordinateString></itdPathCoordinates>
        </itdStopSeqCoordRequest></itdRequest>
        """
        let data = try DefaultTransitService.defaultDecoder().decode(StopSequenceResponse.self, from: Data(xml.utf8))
        XCTAssertEqual(data.sequence.stops.map(\.stopID), [20036296, 20036264])
        XCTAssertEqual(data.sequence.stops.last?.platform, "2")
        XCTAssertEqual(data.sequence.stops.last?.estimatedArrival, try Date("2026-12-31T10:24:00Z", strategy: .iso8601))
        XCTAssertEqual(data.sequence.coordinates.count, 2)
        XCTAssertEqual(data.sequence.coordinates.last?.latitude, 51.436506)
    }

    func testShortTurnRetainsFinalArrivalAndCancelsOnlyTheOnwardDeparture() throws {
        let xml = pointXML(id: 20016533, platform: "1", minute: 38)
            .replacingOccurrences(of: "usage=\"\"", with: "usage=\"\" arrDelay=\"36\" depDelay=\"-9999\" realtimeStatus=\"DEPARTURE_CANCELLED\"")
        let call = try DefaultTransitService.defaultDecoder().decode(ITDPoint.self, from: Data(xml.utf8))
        XCTAssertFalse(call.isArrivalCancelled)
        XCTAssertTrue(call.isDepartureCancelled)
        XCTAssertEqual(call.estimatedArrival, try Date("2026-12-31T11:14:00Z", strategy: .iso8601))
        let cancelled = pointXML(id: 20016032, platform: "8", minute: 46)
            .replacingOccurrences(of: "usage=\"\"", with: "usage=\"\" realtimeStatus=\"ARRIVAL_CANCELLED\"")
        let last = try DefaultTransitService.defaultDecoder().decode(ITDPoint.self, from: Data(cancelled.utf8))
        XCTAssertTrue(last.isArrivalCancelled)
        XCTAssertNil(last.estimatedArrival)
    }

    func testRepeatedCityIsRemovedInOlderResultsAndAddressesRemainIntact() {
        XCTAssertEqual(TransitName.display("Duisburg, Duisburg Hbf"), "Duisburg Hbf")
        XCTAssertEqual(TransitName.display("Moers, Moerser Straße"), "Moers, Moerser Straße")
        XCTAssertEqual(TransitName.display("Moers, Rathausplatz 1"), "Moers, Rathausplatz 1")
    }

    private func point(id: Int, platform: String = "", minute: Int = 0) throws -> ITDPoint {
        let xml = pointXML(id: id, platform: platform, minute: minute)
        return try DefaultTransitService.defaultDecoder().decode(ITDPoint.self, from: Data(xml.utf8))
    }

    private func pointXML(id: Int, platform: String, minute: Int) -> String {
        """
        <itdPoint stopID="\(id)" area="0" name="Stop" nameWO="Stop" place="Moers" platform="\(platform)" platformName="\(platform)"
                  usage="" x="6.64" y="51.45" mapName="WGS84[DD.DDDDD]" omc="5170024" placeID="21">
          <itdDateTime><itdDate year="2026" month="12" day="31" weekday="5"/><itdTime hour="11" minute="\(minute)"/></itdDateTime>
        </itdPoint>
        """
    }
}
