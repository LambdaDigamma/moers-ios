import AppIntents
import FactoryKit
import Foundation
import ParkingFeature

struct ParkingAreaQuery: CityEntityQuery, EnumerableEntityQuery {
    typealias Entity = ParkingAreaEntity

    @MainActor
    func load() async throws -> [ParkingAreaEntity] {
        try await CityIntentError.loading {
            try await Container.shared.parkingService().loadParkingAreas().map { ParkingAreaEntity($0) }
        }
    }

    func matches(_ entity: ParkingAreaEntity, text: String) -> Bool {
        entity.name.localizedStandardContains(text)
    }
}
