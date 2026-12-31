import CoreLocation
import EFAAPI

enum TransitStops {
    // Primary interchange stops from the VRR stop finder. Available before the first network request.
    static let moers = stop(20036308, "Moers Bahnhof", 51.450029, 6.641811)
    static let suggestions = [
        moers,
        stop(20036298, "Moers Königlicher Hof", 51.451025, 6.629190),
        stop(20016032, "Duisburg Hbf", 51.430453, 6.774528)
    ]

    private static func stop(_ id: Int, _ name: String, _ latitude: Double, _ longitude: Double) -> TransitLocation {
        TransitLocation(
            stationID: id, statelessIdentifier: String(id), locationType: .stop,
            name: name, description: "", coordinates: CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        )
    }

    static func distinct(_ locations: [TransitLocation], stopsOnly: Bool = false) -> [TransitLocation] {
        var seen = Set<String>()
        return locations.filter {
            (!stopsOnly || ($0.locationType == .stop && ($0.stationID ?? 0) > 0))
                && seen.insert($0.transitID).inserted
        }
    }
}

extension TransitLocation {
    var displayName: String { TransitName.display(name) }

    var transitID: String {
        routingIdentifier.isEmpty ? name : routingIdentifier
    }

    var symbolName: String {
        switch locationType {
        case .stop: "bus.fill"
        case .poi: "mappin.and.ellipse"
        case .location: "building.2.fill"
        case .singlehouse, .street: "house.fill"
        }
    }

    var subtitle: String? {
        let detail = description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !detail.isEmpty, !name.localizedCaseInsensitiveContains(detail) else { return nil }
        return detail
    }
}
