//
//  TransitLocation.swift
//  
//
//  Created by Lennart Fischer on 10.12.21.
//

import Foundation
import CoreLocation

nonisolated extension CLLocationCoordinate2D: @retroactive Equatable, @retroactive Hashable, @retroactive Decodable, @retroactive Encodable {
    
    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        return lhs.longitude == rhs.longitude
            && lhs.latitude == rhs.latitude
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(self.latitude)
        hasher.combine(self.longitude)
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        self.latitude = try container.decode(Double.self, forKey: .latitude)
        self.longitude = try container.decode(Double.self, forKey: .longitude)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.latitude, forKey: .latitude)
        try container.encode(self.longitude, forKey: .longitude)
    }
    
    enum CodingKeys: String, CodingKey {
        case latitude
        case longitude
    }
    
}

nonisolated public final class TransitLocation: Hashable, CustomDebugStringConvertible, Codable, Sendable {
    
    public let stationID: Station.ID?
    public let statelessIdentifier: StatelessIdentifier
    public let locationType: TransitLocationType
    public let name: String
    public let description: String
    public let coordinates: CLLocationCoordinate2D?
    
    /// Older recent stops can include a display name in the assigned-stop identifier.
    public var routingIdentifier: StatelessIdentifier {
        if locationType == .stop, let stationID, stationID > 0 { return String(stationID) }
        return statelessIdentifier
    }

    public init(odvNameElement: ODVNameElement) {
        
        self.locationType = odvNameElement.anyType ?? (odvNameElement.stopID == nil ? .location : .stop)
        // The id of an address, POI or locality is not a departure monitor stop ID.
        self.stationID = locationType == .stop ? odvNameElement.stopID ?? odvNameElement.id : nil
        self.name = odvNameElement.displayName
        self.description = [odvNameElement.postcode, odvNameElement.locality]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        self.statelessIdentifier = odvNameElement.stateless
        
        if let latitude = odvNameElement.lat, let longitude = odvNameElement.lng {
            self.coordinates = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        } else {
            self.coordinates = nil
        }
        
    }
    
    public init(
        stationID: Station.ID? = nil,
        statelessIdentifier: StatelessIdentifier = "",
        locationType: TransitLocationType = .location,
        name: String,
        description: String,
        coordinates: CLLocationCoordinate2D? = nil
    ) {
        self.stationID = stationID
        self.statelessIdentifier = statelessIdentifier
        self.locationType = locationType
        self.name = name
        self.description = description
        self.coordinates = coordinates
    }
    
    public static func == (lhs: TransitLocation, rhs: TransitLocation) -> Bool {
        return lhs.stationID == rhs.stationID
            && lhs.statelessIdentifier == rhs.statelessIdentifier
            && lhs.locationType == rhs.locationType
            && lhs.name == rhs.name
            && lhs.description == rhs.description
            && lhs.coordinates == rhs.coordinates
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(stationID)
        hasher.combine(statelessIdentifier)
        hasher.combine(locationType)
        hasher.combine(name)
        hasher.combine(description)
        hasher.combine(coordinates)
    }
    
    public var debugDescription: String {
        return "TransitLocation(stationID: \(String(describing: stationID)), name: \(name))"
    }
    
    public enum CodingKeys: String, CodingKey {
        case stationID = "station_id"
        case statelessIdentifier = "stateless_identifier"
        case locationType = "location_type"
        case name = "name"
        case description = "description"
        case coordinates = "coordinates"
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
