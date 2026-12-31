//
//  ITDPoint.swift
//  
//
//  Created by Lennart Fischer on 04.04.22.
//

import Foundation
import XMLCoder
import CoreLocation

nonisolated public struct ITDPoint: Codable, Equatable, Hashable, Sendable, DynamicNodeDecoding {
    
    public let stopID: Int
    public var usage: Usage = .none
    public let area: String
    public let platform: String?
    public let gid: String?
    public let areaGid: String?
    public let name: String
    public let nameWO: String
    public let place: String
    public let platformName: String
    public let plannedPlatformName: String?
    public let pointType: String?
    public let x: Double
    public let y: Double
    public let mapName: String
    public let niveau: Int?
    public let omc: Int
    public let placeID: Int
    public let locality: String?
    public let georef: String?
    
    public let dateTime: ITDDateTime
    public let targetDateTime: ITDDateTime?
    private let arrivalDelay: Int?
    private let departureDelay: Int?

    private let realtimeStatus: String?

    public var isArrivalCancelled: Bool {
        arrivalDelay == -9999 || realtimeStatus?.contains("ARRIVAL_CANCELLED") == true || realtimeStatus?.contains("TRIP_CANCELLED") == true
    }

    public var isDepartureCancelled: Bool {
        departureDelay == -9999 || realtimeStatus?.contains("DEPARTURE_CANCELLED") == true || realtimeStatus?.contains("TRIP_CANCELLED") == true
    }

    /// TripStopTimes carries scheduled times and delay minutes separately.
    /// The journey endpoints already include the delay in their dateTime.
    public var estimatedArrival: Date? {
        guard !isArrivalCancelled, let date = dateTime.parsedDate else { return nil }
        guard targetDateTime == nil, let arrivalDelay else { return date }
        return date.addingTimeInterval(TimeInterval(arrivalDelay) * 60)
    }
    
    public static func nodeDecoding(for key: CodingKey) -> XMLDecoder.NodeDecoding {
        switch key {
            case CodingKeys.dateTime, CodingKeys.targetDateTime:
                return .element
            default:
                return .attribute
        }
    }
    
    public enum Usage: String, Codable, Hashable, Sendable {
        case departure = "departure"
        case arrival = "arrival"
        case via = "via"
        case none = ""
    }
    
    public enum CodingKeys: String, CodingKey {
        case stopID = "stopID"
        case usage = "usage"
        case area
        case platform
        case gid
        case areaGid
        case name
        case nameWO
        case place
        case platformName
        case plannedPlatformName
        case pointType
        case x
        case y
        case mapName
        case niveau
        case omc
        case placeID
        case locality
        case georef
        
        case dateTime = "itdDateTime"
        case targetDateTime = "itdDateTimeTarget"
        case arrivalDelay = "arrDelay"
        case departureDelay = "depDelay"
        case realtimeStatus
    }
    
    public var coordinate: CLLocationCoordinate2D {
        return CLLocationCoordinate2D(latitude: y, longitude: x)
    }
    
}

public extension Collection where Element == ITDPoint {
    /// A line map can repeat a stop for each platform or path. Do not remove later visits on a loop.
    nonisolated var stationVisits: [ITDPoint] {
        reduce(into: []) { visits, point in
            if point.stopID > 0, let last = visits.last,
               last.stopID == point.stopID, last.dateTime == point.dateTime { return }
            visits.append(point)
        }
    }

    var usageDeparture: ITDPoint? {
        return self.first(where: { $0.usage == .departure })
    }
    
    var usageArrival: ITDPoint? {
        return self.first(where: { $0.usage == .arrival })
    }
    
}
