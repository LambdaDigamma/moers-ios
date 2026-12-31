import EFAAPI
import Foundation

nonisolated enum TripTransportGroup: CaseIterable {
    case bus, rail, urban, longDistance, other

    var modes: Set<TransportType> {
        switch self {
        case .bus: [.cityBus, .regionalBus, .rapidBus, .onCallBus, .railReplacementService, .communityBus]
        case .rail: [.train, .regionalTrain, .suburbanRailway, .shuttleTrain]
        case .urban: [.subway, .tram, .metro, .suspensionRailway]
        case .longDistance: [.highSpeedTrain, .nationalTrain, .internationalTrain]
        case .other: [.cableCar, .plane]
        }
    }

    var name: String {
        switch self {
        case .bus: String(localized: "Buses", bundle: .module)
        case .rail: String(localized: "Regional and suburban trains", bundle: .module)
        case .urban: String(localized: "Trams and metro", bundle: .module)
        case .longDistance: String(localized: "Long-distance trains", bundle: .module)
        case .other: String(localized: "Other transport", bundle: .module)
        }
    }

    var symbol: String {
        switch self {
        case .bus: "bus.fill"
        case .rail: "train.side.front.car"
        case .urban: "tram.fill"
        case .longDistance: "train.side.front.car"
        case .other: "cablecar.fill"
        }
    }
}
