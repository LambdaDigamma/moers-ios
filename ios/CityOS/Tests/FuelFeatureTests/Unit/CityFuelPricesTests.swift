import Core
import CoreLocation
import XCTest
@testable import FuelFeature

nonisolated final class CityFuelPricesTests: XCTestCase {
    @MainActor
    func testCityPricesLoadAllGradesOnceAndPreserveDashboardLocation() async throws {
        let suite = "CityFuelPricesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [CityFuelPricesProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        let service = DefaultPetrolService(userDefaults: defaults, session: session, apiKey: "fixture")
        service.lastLoadLocation = CLLocation(latitude: 51.1, longitude: 6.1)

        let prices = try await service.loadCityPrices()
        let cached = try await service.loadCityPrices()
        let first = try XCTUnwrap(prices.first)
        XCTAssertTrue(first === cached.first)
        XCTAssertEqual(first.diesel, 1.509)
        XCTAssertEqual(first.e5, 1.699)
        XCTAssertEqual(first.e10, 1.649)
        XCTAssertEqual(first.lat, CoreSettings.regionCenter.latitude)
        XCTAssertEqual(first.lng, CoreSettings.regionCenter.longitude)
        XCTAssertEqual(service.lastLoadLocation?.coordinate.latitude, 51.1)
        XCTAssertEqual(service.lastLoadLocation?.coordinate.longitude, 6.1)
    }
}
