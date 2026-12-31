import Core
import CoreLocation
import XCTest
@testable import EFAAPI
@testable import EFAUI

@MainActor
final class TransitLocationHistoryTests: XCTestCase {
    func testStopPickerDeduplicatesIdentifiersAndPreservesAddressHistoryOnRemoval() async throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let store = RecentTransitLocations(file: file)
        let model = TransitLocationSearchViewModel(service: StaticTransitService(), stopsOnly: true, recentStore: store)
        let address = TransitLocation(statelessIdentifier: "street:11", locationType: .street, name: "Rathausplatz", description: "")
        let legacy = TransitLocation(
            stationID: 20036308, statelessIdentifier: "20036308:Moers Bahnhof", locationType: .stop, name: "Bahnhof", description: ""
        )
        try await store.write([address, legacy, TransitStops.moers])
        let loaded = expectation(description: "Read stored locations")
        model.onChange = { loaded.fulfill() }
        model.loadRecentSearches()
        await fulfillment(of: [loaded], timeout: 1)
        model.onChange = nil
        XCTAssertEqual(model.recentSearches.map(\.name), ["Bahnhof"])
        XCTAssertEqual(legacy.routingIdentifier, "20036308")
        model.removeRecentSearch(id: legacy.transitID)
        XCTAssertTrue(model.recentSearches.isEmpty)

        let restored = TransitLocationSearchViewModel(service: StaticTransitService(), stopsOnly: false, recentStore: store)
        let reloaded = expectation(description: "Read saved locations in the journey picker")
        restored.onChange = { reloaded.fulfill() }
        restored.loadRecentSearches()
        await fulfillment(of: [reloaded], timeout: 1)
        XCTAssertEqual(restored.recentSearches, [address])
    }

    func testNearbyStopsAreOnlyRequestedAfterConsentAndClearOnExit() async {
        let service = StaticTransitService()
        let stop = TransitStops.moers
        var requests = 0
        service.loadStations = {
            requests += 1
            return [stop, stop, .init(name: "Town", description: "")]
        }
        let model = TransitLocationSearchViewModel(service: service)
        let denied = expectation(description: "Location access denied")
        model.onChange = { [weak model] in
            if model?.state.error != nil { denied.fulfill() }
        }
        model.findNearby(using: StaticLocationService(authorizationStatus: .denied))
        await fulfillment(of: [denied], timeout: 1)
        XCTAssertEqual(requests, 0)
        XCTAssertEqual((model.state.error as? CLError)?.code, .denied)
        let located = expectation(description: "Found a nearby stop")
        model.onChange = { [weak model] in
            if model?.state.value != nil { located.fulfill() }
        }
        model.findNearby(using: StaticLocationService(authorizationStatus: .notDetermined))
        await fulfillment(of: [located], timeout: 1)
        XCTAssertEqual(requests, 1)
        XCTAssertEqual(model.transitLocations, [stop])
        model.endNearbySearch()
        XCTAssertTrue(model.transitLocations.isEmpty)
        XCTAssertFalse(model.searchActive)
    }
}
