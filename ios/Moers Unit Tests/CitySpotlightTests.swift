import AppIntents
import Core
import CoreSpotlight
import Foundation
import XCTest
@testable import Moers

@MainActor
final class CitySpotlightTests: XCTestCase {
    func testReplacingThenRemovingPublicPlacesInAnIsolatedIndex() async throws {
        guard #available(iOS 18, *) else { throw XCTSkip("Requires indexed entities") }
        try XCTSkipUnless(CSSearchableIndex.isIndexingAvailable(), "Requires Spotlight")
        let token = "MoersTest" + UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let name = "test.spotlight.\(token)"
        defer { UserDefaults.standard.removeObject(forKey: name) }
        let startID = Int.random(in: 1_000_000_000...2_000_000_000)
        let places = try (1...2).map { number in
            let entry = Entry(
                id: startID + number, name: "\(token)\(number)",
                street: "Markt", houseNumber: "1", postcode: "47441", place: "Moers", lat: 51.45, lng: 6.62
            )
            return try XCTUnwrap(CityPlaceEntity(entry))
        }
        do {
            try await CitySpotlight.replace(places, indexName: name)
            try await expectResults(for: token, titles: Set(places.map(\.name)))
            // A missing requested ID affects only that place.
            try await CitySpotlight.replace([CityPlaceEntity](), requestedIDs: [places[0].id], indexName: name)
            try await expectResults(for: token, titles: [places[1].name])
            // An empty complete response also removes the remaining item.
            try await CitySpotlight.replace([CityPlaceEntity](), indexName: name)
            try await expectResults(for: token, titles: [])
        } catch {
            try? await CSSearchableIndex(name: name).deleteAppEntities(identifiedBy: places.map(\.id), ofType: CityPlaceEntity.self)
            throw error
        }
    }

    private func expectResults(for token: String, titles: Set<String>) async throws {
        // The system can acknowledge a write before the change appears in queries.
        let context = CSSearchQueryContext()
        context.fetchAttributes = ["title"]
        var actual = Set<String>()
        for _ in 0..<25 {
            let query = CSSearchQuery(queryString: "title == \"\(token)*\"cd", queryContext: context)
            actual.removeAll()
            for try await match in query.results {
                if let title = match.item.attributeSet.title { actual.insert(title) }
            }
            if actual == titles { return }
            try await Task.sleep(for: .milliseconds(200))
        }
        XCTAssertEqual(actual, titles)
    }
}
