import AppIntents
import CoreSpotlight
import Foundation

@available(iOS 18, *)
extension CityPlaceEntity: CityIndexedEntity {
    var spotlightExpiration: Date? { nil }

    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.title = name
        attributes.contentModificationDate = updatedAt
        attributes.contentDescription = address
        attributes.keywords = tags
        attributes.latitude = NSNumber(value: latitude)
        attributes.longitude = NSNumber(value: longitude)
        attributes.phoneNumbers = phone.map { [$0] }
        return attributes
    }
}

@available(iOS 27, *)
extension CityPlaceEntity: OwnershipProvidingEntity {
    var ownership: EntityOwnership { .public }
}
