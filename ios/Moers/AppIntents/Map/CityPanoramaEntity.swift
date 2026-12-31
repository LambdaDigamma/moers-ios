import AppIntents
import CoreLocation
import CoreTransferable
import MapFeature

struct CityPanoramaEntity: AppEntity {
    static let defaultQuery = CityPanoramaQuery()
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "360° Panorama"

    let id: Int
    @Property(title: "Name", description: "Name of the 360° view on the city map.") var name: String
    @Property(title: "Latitude", description: "Latitude in decimal degrees.") var latitude: Double
    @Property(title: "Longitude", description: "Longitude in decimal degrees.") var longitude: Double

    init?(_ camera: Camera) {
        let name = camera.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let coordinate = camera.coordinate
        // The panorama CSV loader uses zero for missing coordinates.
        guard camera.id > 0, !name.isEmpty, CLLocationCoordinate2DIsValid(coordinate),
              coordinate.latitude != 0, coordinate.longitude != 0 else { return nil }
        self.id = camera.id
        self.name = name
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: "pano"))
    }
}

extension CityPanoramaEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (panorama: Self) in panorama.name }
    }
}
