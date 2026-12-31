import XCTest
@testable import EFAAPI
@testable import EFAUI

@MainActor
final class TransitLegTests: XCTestCase {
    private func decode(_ xml: String) throws -> ITDPartialRoute {
        try DefaultTransitService.defaultDecoder().decode(ITDPartialRoute.self, from: Data(xml.utf8))
    }

    private func toggle(_ state: TransitLeg, using service: RecordingTransitService) async {
        guard state.canExpand else { return XCTFail("This row cannot be selected") }
        await withCheckedContinuation { done in
            state.toggleStops(service: service) {
                if !state.stops.loading { done.resume() }
            }
        }
    }

    func testStopsCanRetryWithoutOpeningOtherRidesAndReuseTheFirstSuccessfulResponse() async throws {
        let first = try decode(TransitTripFixture.leg(from: (1, 0), to: (3, 10)))
        let next = try decode(TransitTripFixture.leg(from: (3, 12), to: (4, 25)))
        let via = try decode(TransitTripFixture.leg(from: (2, 5), to: (3, 10)))
        let rides = TransitLeg.grouped([first, next])
        let leg = try XCTUnwrap(rides.first)
        let service = RecordingTransitService()
        service.failure = URLError(.notConnectedToInternet)
        await toggle(leg, using: service)
        XCTAssertNotNil(leg.stops.error)
        XCTAssertFalse(leg.expanded)
        service.failure = nil
        service.stopPoints = first.points.prefix(1) + via.points + next.points
        await toggle(leg, using: service)
        XCTAssertEqual(leg.stops.value?.map(\.stopID), [2])
        XCTAssertTrue(leg.expanded)
        XCTAssertEqual(rides.last?.expanded, false)
        await toggle(leg, using: service)
        XCTAssertFalse(leg.expanded)
        await toggle(leg, using: service)
        XCTAssertTrue(leg.expanded)
        XCTAssertEqual(service.stopRequests, 2)
    }

    func testNoDisclosureForWalkCancelledTripOrKnownNonstopRide() async throws {
        let service = RecordingTransitService()
        let normal = TransitTripFixture.leg()
        let value = try decode(normal)
        service.stopPoints = value.points
        let direct = TransitLeg(value: value, previous: nil)
        await toggle(direct, using: service)
        XCTAssertFalse(direct.expanded)
        XCTAssertFalse(direct.canExpand)
        let cancelled = normal.replacingOccurrences(of: "active=\"1\"", with: "active=\"1\" realtimeStatus=\"TRIP_CANCELLED\"")
        for xml in [cancelled, TransitTripFixture.leg(walk: true)] {
            let item = try TransitLeg(value: decode(xml), previous: nil)
            XCTAssertFalse(item.hasStopsControl)
            item.toggleStops(service: service) { XCTFail("A disabled row cannot load any stops") }
        }
        XCTAssertEqual(service.stopRequests, 1)
    }

    func testOnlyConnectedWalkingLegsBetweenRidesBecomeTransfers() async throws {
        let train = try decode(TransitTripFixture.leg(from: (1, 2), to: (2, 8)))
        let walk = try decode(TransitTripFixture.leg(from: (2, 8), to: (3, 13), walk: true))
        let bus = try decode(TransitTripFixture.leg(from: (3, 14), to: (4, 19)))
        let rides = TransitLeg.grouped([train, walk, bus])
        XCTAssertEqual(rides.map(\.value), [train, bus])
        let change = try XCTUnwrap(rides.last?.transfer)
        XCTAssertEqual(change.minutes, 6)
        XCTAssertEqual(change.walk, 5)
        XCTAssertEqual(change.distance, 155)
        XCTAssertFalse(change.atRisk)
        XCTAssertEqual(TransitLeg.grouped([walk, bus]).map(\.value), [walk, bus])
        XCTAssertEqual(TransitLeg.grouped([train, walk]).map(\.value), [train, walk])
        XCTAssertEqual(TransitLeg.grouped([bus, walk, train]).map(\.value), [bus, walk, train])
    }

    func testSameBayRequiresTheSameStopAreaAndVehicleCategory() async throws {
        let arriving = TransitTripFixture.leg(from: (1, 0), to: (2, 8))
        let boarding = TransitTripFixture.leg(from: (2, 12), to: (3, 17))
        func bus(_ xml: String) -> String {
            xml.replacingOccurrences(of: "motType=\"13\"", with: "motType=\"5\"")
                .replacingOccurrences(of: "platformName=\"1\"", with: "platformName=\"\" platform=\"H.2\"")
        }
        let first = try decode(bus(arriving))
        let next = try decode(bus(boarding))
        XCTAssertEqual(first.endPoint?.displayPlatform(for: .cityBus), "H.2")
        XCTAssertEqual(TransitLeg.grouped([first, next]).last?.transfer?.samePlatform, .cityBus)
        let rail = try decode(arriving)
        XCTAssertEqual(try TransitLeg.grouped([rail, decode(boarding)]).last?.transfer?.samePlatform, .regionalTrain)
        for different in [
            bus(boarding).replacingOccurrences(of: "area=\"0\"", with: "area=\"1\""),
            bus(boarding).replacingOccurrences(of: "stopID=\"2\"", with: "stopID=\"4\""),
            bus(boarding).replacingOccurrences(of: "H.2", with: "H.1"),
            bus(boarding).replacingOccurrences(of: "H.2", with: ""),
            bus(boarding).replacingOccurrences(of: "motType=\"5\"", with: "motType=\"13\"")
                .replacingOccurrences(of: "platformName=\"\"", with: "platformName=\"H.2\"")
        ] {
            let other = try decode(different)
            let transfer = try XCTUnwrap(TransitLeg.grouped([first, other]).last?.transfer)
            XCTAssertNil(transfer.samePlatform)
        }
    }

    func testWalkingTimeTakesPriorityOverMatchingPlatformNumbers() async throws {
        let xml = TransitTripFixture.leg(from: (1, 0), to: (2, 8)).replacingOccurrences(of: "</itdPartialRoute>", with: """
            <itdFootPathInfo position="AFTER" duration="7" dTM="70"/>
            </itdPartialRoute>
            """)
        let arriving = try decode(xml)
        let boarding = try decode(TransitTripFixture.leg(from: (2, 12), to: (3, 30)))
        let transfer = try XCTUnwrap(TransitLeg.grouped([arriving, boarding]).last?.transfer)
        XCTAssertTrue(transfer.atRisk)
        XCTAssertEqual(transfer.walk, 7)
        XCTAssertNil(transfer.samePlatform)
    }

    func testTravelInformationKeepsMeaningfulMessagesWithoutRepeatingTheLineName() async throws {
        let xml = TransitTripFixture.leg().replacingOccurrences(of: "</itdPartialRoute>", with: """
          <itdInfoTextList>
            <infoTextListElem type="N">Linie RB31: Rampe im Zug</infoTextListElem>
            <infoTextListElem type="N">Linie RB31: "</infoTextListElem>
            <infoTextListElem type="N">Gleis 3 gesperrt</infoTextListElem>
          </itdInfoTextList>
        </itdPartialRoute>
        """)
        let ride = try TransitLeg(value: decode(xml), previous: nil)
        XCTAssertEqual(ride.messages, ["Rampe im Zug", "Gleis 3 gesperrt"])
    }
}
