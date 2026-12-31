import AppIntents
import Core
import CoreLocation
import CoreTransferable
import Foundation
import MapFeature

struct CityPlaceEntity: AppEntity {
    static let defaultQuery = CityPlaceQuery()
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "City Place", synonyms: ["Point of Interest"])

    let id: String
    let schedule: [PlaceOpeningHours]
    @Property(title: "Opening Hours", description: "Regular hours by weekday, with any published exceptions.")
    var openingHours: [String]
    @Property(title: "Name", description: "Place name on the Moers city map.") var name: String
    @Property(title: "Last Updated", description: "Time of the last change published for this place.") var updatedAt: Date?
    @Property(title: "Address", description: "Street, house number, postal code and town.") var address: String
    @Property(title: "Tags", description: "Categories used in the city map search.") var tags: [String]
    @Property(title: "Phone Number", description: "Public contact number for this place.") var phone: String?
    @Property(title: "Website", description: "Website listed for this place.") var website: URL?
    @Property(title: "Latitude", description: "Latitude in decimal degrees.") var latitude: Double
    @Property(title: "Longitude", description: "Longitude in decimal degrees.") var longitude: Double

    init?(_ entry: Entry) {
        let name = entry.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let coordinate = entry.coordinate
        guard entry.isPublicOnMap, entry.id > 0, !name.isEmpty,
              CLLocationCoordinate2DIsValid(coordinate), coordinate.latitude != 0 || coordinate.longitude != 0 else { return nil }
        self.id = entry.mapIdentifier
        self.schedule = entry.publishedOpeningHours
        self.name = name
        self.updatedAt = entry.updatedAt
        self.openingHours = schedule.map { "\($0.day) \($0.hours)" }
        let street = [entry.street, entry.houseNumber ?? entry.streetNumber ?? ""]
            .filter { !$0.isEmpty }.joined(separator: " ")
        let city = [entry.postcode, entry.place].filter { !$0.isEmpty }.joined(separator: " ")
        self.address = [street, city].filter { !$0.isEmpty }.joined(separator: ", ")
        self.tags = entry.tags
        self.phone = entry.phone.flatMap { $0.isEmpty ? nil : $0 }
        self.website = entry.url.flatMap(URL.init(string:)).flatMap { $0.isCityWebLink ? $0 : nil }
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(address)", image: .init(systemName: "mappin.circle"))
    }
}

extension CityPlaceEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (place: Self) in
            [place.name, place.address, place.website?.absoluteString]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
        }
    }
}
