import Foundation
import XCTest
@testable import Core

@MainActor
final class PublicMapLocationTests: XCTestCase {
    func testReadOnlyMapUsesPublishedIDsAddressesAndDates() async throws {
        let client = MapLocationHTTPClient(json: """
        [
            {"id": 5, "name": "  Markt  ", "street_name": "Markt", "street_number": "2",
             "postalcode": "47441", "postal_town": "Moers", "lat": 51.45, "lng": 6.62,
             "tags": null, "validated_at": null, "opening_hours": null, "updated_at": "2026-12-01T10:00:00.000000Z"},
            {"id": 6, "name": "Bücherei", "lat": 51.46, "lng": 6.63, "tags": ["Lesen"], "opening_hours": "Auf Anfrage"},
            {"id": 7, "name": "No coordinates", "lat": 0, "lng": 0},
            {"id": 8, "name": "No location", "lat": null, "lng": null},
            {"id": 9, "name": "Removed", "lat": 51.4, "lng": 6.6, "deleted_at": "2026-12-01T10:00:00Z"}
        ]
        """)
        let entries = try await EntryManager(client: client).mapEntries()
        let paths = await client.paths
        XCTAssertEqual(paths, ["locations"])
        XCTAssertEqual(entries.map(\.mapIdentifier), ["location:5", "location:6"])
        let market = try XCTUnwrap(entries.first)
        XCTAssertTrue(market.isPublishedLocation)
        XCTAssertTrue(market.isPublicOnMap)
        XCTAssertFalse(market.isValidated)
        XCTAssertEqual(market.name, "Markt")
        XCTAssertEqual(market.houseNumber, "2")
        XCTAssertEqual(market.postcode, "47441")
        XCTAssertEqual(market.place, "Moers")
        XCTAssertEqual(market.updatedAt, ISO8601DateFormatter().date(from: "2026-12-01T10:00:00Z"))
        XCTAssertNil(market.createdAt)
        XCTAssertEqual(entries.last?.tags, ["Lesen"])
        XCTAssertEqual(entries.last?.openingHoursNote, "Auf Anfrage")
        XCTAssertNil(entries.last?.updatedAt)
    }

    func testOlderServerExcludesDraftsAndKeepsSeparateEntryIDs() async throws {
        let fields = """
        "name":"Bücherei","street_name":"Markt","postcode":"47441","place":"Moers","url":null,"phone":null,
        "monday":"10–16 Uhr","tuesday":null,"wednesday":null,"thursday":null,"friday":null,"saturday":null,
        "sunday":null,"other":null,"lat":51.45,"lng":6.62,"created_at":"2026-12-01T10:00:00Z"
        """
        let client = MapLocationHTTPClient(status: 404, json: """
        [{"id":5,"is_validated":true,\(fields)},{"id":6,"is_validated":false,\(fields)}]
        """)
        let entries = try await EntryManager(client: client).mapEntries()
        let paths = await client.paths
        XCTAssertEqual(paths, ["locations", "/api/v2/entries"])
        XCTAssertEqual(entries.map(\.mapIdentifier), ["entry:5"])
        XCTAssertEqual(entries.first?.monday, "10–16 Uhr")
        XCTAssertEqual(entries.first?.createdAt, ISO8601DateFormatter().date(from: "2026-12-01T10:00:00Z"))
        XCTAssertNil(entries.first?.updatedAt)
    }

    func testUnavailableFeedIsNotAnEmptyOrOlderMap() async throws {
        let client = MapLocationHTTPClient(status: 503, json: "[]")
        do {
            _ = try await EntryManager(client: client).mapEntries()
            XCTFail("An unavailable map must preserve the Spotlight index")
        } catch {
            let paths = await client.paths
            XCTAssertEqual(paths, ["locations"])
        }
    }
}
