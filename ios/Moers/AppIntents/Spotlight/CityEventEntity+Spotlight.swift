import AppIntents
import CoreSpotlight
import Foundation

@available(iOS 18, *)
extension CityEventEntity: CityIndexedEntity {
    var spotlightExpiration: Date? {
        guard let lastDay = event.endDate ?? event.startDate else { return nil }
        let calendar = Calendar.moers
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: lastDay))
    }

    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.title = name
        attributes.contentURL = link
        attributes.contentDescription = [summary, overview].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        attributes.keywords = [venue, organizer, category].compactMap { $0 }
        attributes.startDate = start ?? date
        attributes.endDate = end
        return attributes
    }
}

@available(iOS 27, *)
extension CityEventEntity: OwnershipProvidingEntity {
    var ownership: EntityOwnership { .public }
}
