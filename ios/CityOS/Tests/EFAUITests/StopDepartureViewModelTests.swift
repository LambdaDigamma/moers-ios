import XCTest
@testable import EFAAPI
@testable import EFAUI

@MainActor
final class StopDepartureViewModelTests: XCTestCase {
    func testRefreshKeepsDelayedServiceIdentityAndRemovesDuplicate() async throws {
        let service = RecordingTransitService()
        let model = StopDepartureViewModel(service: service)
        var departure = ITDDeparture.stub()
        let scheduled = try XCTUnwrap(departure.regularDateTime.parsedDate)
        service.board = [departure, departure]
        await model.refresh()
        XCTAssertEqual(model.orderedIDs.count, 1)
        let id = try XCTUnwrap(model.orderedIDs.first)
        departure.actualDateTime = .stub(date: scheduled.addingTimeInterval(300))
        departure.platformName = "12a"
        departure.plannedPlatformName = "5"
        service.board = [departure]
        await model.refresh()
        XCTAssertEqual(model.orderedIDs, [id])
        let updated = try XCTUnwrap(model.departures[id])
        XCTAssertTrue(updated.isDelayed)
        XCTAssertEqual(updated.scheduled, scheduled)
        XCTAssertEqual(updated.delayMinutes, 5)
        XCTAssertTrue(updated.platformChanged)
        XCTAssertTrue(updated.spoken().contains("12a"))
        XCTAssertTrue(updated.spoken().contains(TransitFormat.time(scheduled)))
        XCTAssertEqual(updated.time, TransitFormat.time(scheduled.addingTimeInterval(300)))
    }

    func testCancellationNeverAppearsAsARealTimeDelay() async throws {
        var departure = ITDDeparture.stub()
        let scheduled = try XCTUnwrap(departure.regularDateTime.parsedDate)
        departure.realtimeTripStatus = "TRIP_CANCELLED|MONITORED"
        departure.actualDateTime = .stub(date: scheduled.addingTimeInterval(-9999 * 60))
        let row = DepartureRow(departure: DepartureViewModel(departure: departure), now: scheduled)
        XCTAssertTrue(row.isCancelled)
        XCTAssertNil(row.delayMinutes)
        XCTAssertFalse(row.isDelayed)
        XCTAssertEqual(row.time, TransitFormat.time(scheduled))
        XCTAssertFalse(row.spoken().contains("9999"))
    }

    func testStaleBoardDoesNotAnnounceARealTimeCountdown() async throws {
        var departure = ITDDeparture.stub()
        let scheduled = try XCTUnwrap(departure.regularDateTime.parsedDate)
        departure.actualDateTime = departure.regularDateTime
        let row = DepartureRow(departure: DepartureViewModel(departure: departure), now: scheduled.addingTimeInterval(-120))
        let status = try XCTUnwrap(row.displayStatus(stale: false))
        XCTAssertTrue(row.spoken().contains(status))
        XCTAssertFalse(row.spoken(stale: true).contains(status))
        XCTAssertTrue(row.spoken(stale: true).contains(row.time))
    }

    func testFailedReloadKeepsLastBoardAndOtherStopsStartIndependently() async {
        let service = RecordingTransitService()
        let model = StopDepartureViewModel(service: service)
        service.board = [.stub()]
        await model.refresh()
        let ids = model.orderedIDs
        service.failure = URLError(.notConnectedToInternet)
        await model.refresh()
        XCTAssertTrue(model.failed)
        XCTAssertEqual(ids, model.orderedIDs)
        let other = StopDepartureViewModel(service: service, stop: TransitStops.suggestions[1])
        XCTAssertNil(other.updatedAt)
        XCTAssertTrue(other.orderedIDs.isEmpty)
        service.failure = nil
        await other.refresh()
        XCTAssertFalse(other.failed)
        XCTAssertTrue(model.failed)
        XCTAssertEqual(service.requestedStops, [20036308, 20036308, 20036298])
    }

    func testNightServiceOutsideInitialBoardIsFetchedWithResolvedLine() async {
        let service = RecordingTransitService()
        var night = ITDServingLine.stub()
        night.symbol = "NE6"
        night.stateless = "swk:02152:p:R:j26"
        service.servingLines = [night]
        let board = StopDepartureViewModel(service: service, lineFilter: ["NE6"])
        service.board = [.stub()]
        await board.refresh()
        XCTAssertEqual(service.requestedLines, [[], ["swk:02152:p:"]])
        XCTAssertTrue(board.visibleIDs.isEmpty)
        XCTAssertTrue(board.availableLines.contains("NE6"))
        var departure = ITDDeparture.stub()
        departure.servingLine = night
        service.board = [departure, .stub()]
        await board.refresh()
        XCTAssertEqual(service.requestedLines, [[], ["swk:02152:p:"], ["swk:02152:p:"]])
        XCTAssertEqual(board.visibleIDs.compactMap { board.departures[$0]?.line }, ["NE6"])
        board.lineFilter = []
        await board.refresh()
        XCTAssertEqual(service.requestedLines.last, [])
        XCTAssertEqual(board.visibleIDs.count, 2)
    }
}
