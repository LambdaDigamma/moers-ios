import AppIntents
import Combine
import Core
import Foundation

struct RadioBroadcastQuery: CityEntityQuery, EnumerableEntityQuery {
    typealias Entity = RadioBroadcastEntity

    @MainActor
    func load() async throws -> [RadioBroadcastEntity] {
        try await CityIntentError.loading {
            for try await broadcasts in RadioService.shared.load().values {
                return Self.upcoming(broadcasts, now: Date())
            }
            return []
        }
    }

    @MainActor
    static func upcoming(_ broadcasts: [RadioBroadcast], now: Date) -> [RadioBroadcastEntity] {
        var seen = Set<Int>()
        return broadcasts.compactMap { RadioBroadcastEntity($0, now: now) }
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.start < $1.start }
    }

    func matches(_ entity: RadioBroadcastEntity, text: String) -> Bool {
        entity.title.localizedStandardContains(text)
    }
}
