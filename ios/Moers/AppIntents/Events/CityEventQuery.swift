import AppIntents
import Events
import FactoryKit
import Foundation

struct CityEventQuery: CityEntityQuery {
    typealias Entity = CityEventEntity

    // The event index is paged. Reuse a complete response for picker searches and ID resolution.
    @MainActor private static var recent: (loaded: Date, events: [Event])?

    @MainActor
    static func update(_ events: [Event]) {
        recent = (Date(), events)
        if #available(iOS 18, *) {
            CitySpotlight.publish(upcoming(events, now: Date()))
        }
    }

    @MainActor
    func load() async throws -> [CityEventEntity] {
        if let recent = Self.recent, Date().timeIntervalSince(recent.loaded) < 60 {
            return Self.upcoming(recent.events, now: Date())
        }
        guard let service = Container.shared.eventService() else { throw CityIntentError.unavailable }
        let events = try await CityIntentError.loading {
            try await service.index(cacheMode: .revalidate, withPages: false).data
        }
        Self.recent = (Date(), events)
        return Self.upcoming(events, now: Date())
    }

    static func upcoming(_ events: [Event], now: Date) -> [CityEventEntity] {
        let today = Calendar.moers.startOfDay(for: now)
        return Event.unique(events).filter { event in
            guard event.cancelledAt == nil, event.archivedAt == nil, event.deletedAt == nil,
                  let start = event.startDate else { return false }
            return start >= today || (event.endDate ?? start) > today
        }.sorted {
            if $0.startDate == $1.startDate { return $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            return ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture)
        }.map(CityEventEntity.init)
    }

    func matches(_ entity: CityEventEntity, text: String) -> Bool {
        let search = EventFormatter.searchableText(for: entity.event)
        let terms = EventSearchTextNormalizer().normalize(text).split(separator: " ")
        return terms.allSatisfy { search.contains($0) }
    }
}
