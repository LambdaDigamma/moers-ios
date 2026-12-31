import AppIntents
import CoreSpotlight
import Foundation

@available(iOS 18, *)
nonisolated protocol CityIndexedEntity: IndexedEntity {
    var spotlightExpiration: Date? { get }
}

@available(iOS 18, *)
extension CityIndexedEntity {
    nonisolated var searchableItem: CSSearchableItem {
        let item = CSSearchableItem(appEntity: self)
        if let spotlightExpiration { item.expirationDate = spotlightExpiration }
        return item
    }
}
