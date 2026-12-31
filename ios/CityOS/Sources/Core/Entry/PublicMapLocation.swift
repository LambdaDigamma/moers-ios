import CoreLocation
import Foundation
import ModernNetworking

/// The read-only locations feed uses different address fields from community entries.
nonisolated struct PublicMapLocation: Model, Sendable {
    let id: Int
    let name: String
    let lat: Double?
    let lng: Double?
    let streetName: String?
    let streetNumber: String?
    let postalcode: String?
    let postalTown: String?
    let tags: [String]?
    let url: String?
    let phone: String?
    let openingHours: String?
    let validatedAt: String?
    let updatedAt: String?
    let createdAt: String?
    let deletedAt: String?

    var entry: Entry? {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard deletedAt == nil, id > 0, !title.isEmpty, let lat, let lng,
              CLLocationCoordinate2DIsValid(.init(latitude: lat, longitude: lng)),
              lat != 0 || lng != 0 else { return nil }

        let entry = Entry(
            id: id, name: title, street: streetName ?? "", houseNumber: streetNumber ?? "",
            postcode: postalcode ?? "", place: postalTown ?? "", lat: lat, lng: lng
        )
        entry.isPublishedLocation = true
        entry.isValidated = validatedAt != nil
        entry.tags = tags ?? []
        entry.url = url
        entry.phone = phone
        entry.openingHoursNote = openingHours
        entry.createdAt = createdAt.flatMap(Entry.publishedTimestamp)
        entry.updatedAt = updatedAt.flatMap(Entry.publishedTimestamp)
        return entry
    }
}
