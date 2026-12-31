import AppIntents
import FactoryKit
import Foundation
import MapFeature

struct CityPanoramaQuery: CityEntityQuery, EnumerableEntityQuery {
    typealias Entity = CityPanoramaEntity

    @MainActor
    func load() async throws -> [CityPanoramaEntity] {
        try await CityIntentError.loading {
            let cameras = try await Container.shared.cameraManager().getCameras(shouldReload: false)
            return cameras.compactMap(CityPanoramaEntity.init)
        }
    }

    func matches(_ entity: CityPanoramaEntity, text: String) -> Bool {
        entity.name.localizedStandardContains(text)
    }
}
