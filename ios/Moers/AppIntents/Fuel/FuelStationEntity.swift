import AppIntents
import CoreTransferable
import Foundation
import FuelFeature

struct FuelStationEntity: AppEntity {
    static let defaultQuery = FuelStationQuery()
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Fuel Station", synonyms: ["Gas Station", "Petrol Station"])

    let id: String
    @Property(title: "Name", description: "Name of the fuel station.") var name: String
    @Property(title: "Address", description: "Street, house number and town of the fuel station.") var address: String
    @Property(title: "Open", description: "Whether the station is currently open.") var isOpen: Bool
    @Property(title: "Diesel (€/L)", description: "Diesel price in euros per liter at an open station.") var diesel: Double?
    @Property(title: "Super E5 (€/L)", description: "Super E5 price in euros per liter at an open station.") var superE5: Double?
    @Property(title: "Super E10 (€/L)", description: "Super E10 price in euros per liter at an open station.") var superE10: Double?
    @Property(title: "Latitude", description: "Latitude in decimal degrees.") var latitude: Double
    @Property(title: "Longitude", description: "Longitude in decimal degrees.") var longitude: Double

    init(_ station: PetrolStation) {
        self.id = station.id
        self.name = station.name
        self.address = [station.street, station.houseNumber, station.place].compactMap { $0 }.joined(separator: " ")
        self.isOpen = station.isOpen
        // Shortcuts can read these properties directly without running Get Fuel Price.
        func quote(_ price: Double?) -> Double? {
            guard station.isOpen, let price, price.isFinite, price > 0 else { return nil }
            return price
        }
        self.diesel = quote(station.diesel)
        self.superE5 = quote(station.e5)
        self.superE10 = quote(station.e10)
        self.latitude = station.lat
        self.longitude = station.lng
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(address)", image: .init(systemName: "fuelpump"))
    }

    func priceDialog(for fuel: FuelGrade, price: Double) -> IntentDialog {
        let formatted = price.formatted(.currency(code: "EUR").precision(.fractionLength(3)))
        let grade = String(localized: fuel.localizedStringResource)
        return "\(grade) costs \(formatted) per liter at \(name), \(address)."
    }

    func price(for grade: FuelGrade) -> Double? {
        switch grade {
        case .diesel: diesel
        case .superE5: superE5
        case .superE10: superE10
        }
    }
}

extension FuelStationEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (station: Self) in "\(station.name)\n\(station.address)" }
    }
}
