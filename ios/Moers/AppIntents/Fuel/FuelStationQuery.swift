import AppIntents
import Core
import FactoryKit
import Foundation
import FuelFeature

struct FuelStationQuery: CityEntityQuery, EnumerableEntityQuery {
    typealias Entity = FuelStationEntity

    @MainActor
    func load() async throws -> [FuelStationEntity] {
        try await CityIntentError.loading {
            do {
                return try await Container.shared.petrolService().loadCityPrices().map(FuelStationEntity.init)
            } catch APIError.noToken {
                throw CityIntentError.fuelUnavailable
            }
        }
    }

    func matches(_ entity: FuelStationEntity, text: String) -> Bool {
        entity.name.localizedStandardContains(text) || entity.address.localizedStandardContains(text)
    }
}
