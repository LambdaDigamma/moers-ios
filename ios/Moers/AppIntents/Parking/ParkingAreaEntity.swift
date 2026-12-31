import AppIntents
import CoreTransferable
import Foundation
import ParkingFeature

struct ParkingAreaEntity: AppEntity {
    static let defaultQuery = ParkingAreaQuery()
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Car Park", synonyms: ["Parking Lot", "Parking Garage"])

    let id: Int
    let area: ParkingArea

    @Property(title: "Name", description: "Name in the Moers parking guidance system.") var name: String
    @Property(title: "Capacity", description: "Total number of parking spaces.") var capacity: Int?
    @Property(title: "Free Spaces", description: "Reported free spaces. Zero means full. An empty value means no usable count.")
    var freeSpaces: Int?
    @Property(title: "Open", description: "Whether the car park is open, if reported.") var isOpen: Bool?
    @Property(title: "Last Updated", description: "Time of the latest parking report.") var updatedAt: Date?
    @Property(title: "Latitude", description: "Latitude in decimal degrees.") var latitude: Double?
    @Property(title: "Longitude", description: "Longitude in decimal degrees.") var longitude: Double?

    init(_ area: ParkingArea, now: Date = Date()) {
        self.area = area
        self.id = area.id
        self.name = area.name
        self.capacity = area.capacity
        self.updatedAt = area.updatedAt
        self.latitude = area.location?.latitude
        self.longitude = area.location?.longitude
        self.isOpen = switch area.currentOpeningState {
        case .open: true
        case .closed: false
        case .unknown: nil
        }

        // Match the dashboard's 24-hour warning. Missing occupancy does not mean an empty car park.
        if area.currentOpeningState == .open,
           let update = area.updatedAt, abs(now.timeIntervalSince(update)) < 86_400,
           let total = area.capacity, total > 0,
           let used = area.occupiedSites, (0...total).contains(used) {
            self.freeSpaces = total - used
        } else {
            self.freeSpaces = nil
        }
    }

    func availabilityText(_ count: Int) -> LocalizedStringResource {
        count == 1 ? "\(name) reports one free space." : "\(name) reports \(count) free spaces."
    }

    var displayRepresentation: DisplayRepresentation {
        let subtitle: LocalizedStringResource
        if let freeSpaces {
            subtitle = "Free spaces: \(freeSpaces)"
        } else if isOpen == false {
            subtitle = "Closed"
        } else {
            subtitle = "Availability unknown"
        }
        return DisplayRepresentation(title: "\(name)", subtitle: subtitle, image: .init(systemName: "parkingsign.circle"))
    }
}

extension ParkingAreaEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (area: Self) in
            guard let count = area.freeSpaces else { return area.name }
            return String(localized: area.availabilityText(count))
        }
    }
}
