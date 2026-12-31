import AppIntents
import CoreTransferable
import EFAAPI
import Foundation

struct TransitStopEntity: AppEntity {
    static let defaultQuery = TransitStopQuery()
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Transit Stop", synonyms: ["Bus Stop", "Train Station"])

    let id: Int
    let stop: TransitLocation
    @Property(title: "Stop Name", description: "Name of the bus stop or train station.") var name: String
    @Property(title: "Locality", description: "Postal code or locality supplied by VRR.") var locality: String?
    @Property(title: "Latitude", description: "Latitude in decimal degrees.") var latitude: Double?
    @Property(title: "Longitude", description: "Longitude in decimal degrees.") var longitude: Double?

    init?(_ stop: TransitLocation) {
        guard stop.locationType == .stop, let id = stop.stationID, id > 0,
              !stop.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        self.id = id
        self.stop = stop
        self.name = stop.name
        self.locality = stop.description.isEmpty ? nil : stop.description
        self.latitude = stop.coordinates?.latitude
        self.longitude = stop.coordinates?.longitude
    }

    var displayRepresentation: DisplayRepresentation {
        let subtitle: LocalizedStringResource? = locality.map { "\($0)" }
        return DisplayRepresentation(title: "\(name)", subtitle: subtitle, image: .init(systemName: "bus"))
    }
}

extension TransitStopEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (station: Self) in station.name }
    }
}
