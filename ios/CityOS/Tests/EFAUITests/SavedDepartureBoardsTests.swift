import XCTest
@testable import EFAAPI
@testable import EFAUI

@MainActor
final class SavedDepartureBoardsTests: XCTestCase {
    func testFilterIsLocalToOneBoardAndSurvivesReopeningAndDuplicateSelection() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let service = RecordingTransitService()
        let store = SavedDepartureBoards(service: service, defaults: defaults)
        let hof = TransitStops.suggestions[1]
        store.add(hof)
        let board = try XCTUnwrap(store.board(for: hof.transitID))
        store.setLines(["929", "SB30"], for: board)
        store.add(TransitStops.moers)
        store.add(TransitLocation(stationID: hof.stationID, statelessIdentifier: "legacy", locationType: .stop,
                                  name: "Königlicher Hof", description: "Moers"))
        store.add(TransitLocation(stationID: 1, locationType: .street, name: "Straße", description: ""))
        let restored = SavedDepartureBoards(service: service, defaults: defaults)
        XCTAssertEqual(restored.boards.map(\.stop.stationID), [20036298, 20036308])
        XCTAssertEqual(restored.boards.first?.lineFilter, ["929", "SB30"])
        XCTAssertEqual(restored.boards.last?.lineFilter, [])
        XCTAssertNil(restored.boards.first?.updatedAt)
        XCTAssertTrue(restored.boards.first?.orderedIDs.isEmpty == true)
    }

    func testRemovingLastBoardDoesNotRestoreTheDefaultStation() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let service = RecordingTransitService()
        let store = SavedDepartureBoards(service: service, defaults: defaults)
        let first = try XCTUnwrap(store.boards.first)
        XCTAssertEqual(first.stop, TransitStops.moers)
        store.remove(first)
        let restored = SavedDepartureBoards(service: service, defaults: defaults)
        XCTAssertTrue(restored.boards.isEmpty)
        XCTAssertTrue(restored.savedStops.isEmpty)
        XCTAssertTrue(restored.suggestedStops.contains(TransitStops.moers))
    }
}
