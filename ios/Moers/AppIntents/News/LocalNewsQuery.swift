import AppIntents
import FactoryKit
import Foundation
import NewsFeature

struct LocalNewsQuery: CityEntityQuery, EnumerableEntityQuery {
    typealias Entity = LocalNewsEntity

    @MainActor
    func load() async throws -> [LocalNewsEntity] {
        try await CityIntentError.loading {
            let items = try await Container.shared.newsService().loadNewsItems()
            var seen = Set<String>()
            return items.compactMap(LocalNewsEntity.init).filter { seen.insert($0.id).inserted }
        }
    }

    func matches(_ entity: LocalNewsEntity, text: String) -> Bool {
        entity.headline.localizedStandardContains(text) || entity.publisher?.localizedStandardContains(text) == true
    }
}
