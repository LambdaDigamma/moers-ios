//
//  CachedTrip.swift
//  
//
//  Created by Lennart Fischer on 18.12.22.
//

import Foundation

nonisolated public struct CachedEFATrip: Codable, Sendable {
    
    public var request: CachedEfaTripRequest
    public var response: CachedEfaTripResponse
    
    public init(
        request: CachedEfaTripRequest,
        response: CachedEfaTripResponse
    ) {
        self.request = request
        self.response = response
    }
    
}

nonisolated public struct CachedEfaTripRequest: Codable, Sendable {
    
    public var tripDate: CachedTripDate
    public var origin: CachedEFAStation
    public var via: CachedEFAStation?
    public var destination: CachedEFAStation
    
    public init(
        tripDate: CachedTripDate,
        origin: CachedEFAStation,
        via: CachedEFAStation? = nil,
        destination: CachedEFAStation
    ) {
        self.tripDate = tripDate
        self.origin = origin
        self.via = via
        self.destination = destination
    }
    
}

nonisolated public struct CachedEfaTripResponse: Codable, Sendable {
    
    public var lines: [CachedPartialLine] = []
    /// Older saved journeys contain only the line summary.
    public var route: ITDRoute?
    public var updatedAt: Date?
    
    public init(
        lines: [CachedPartialLine] = [],
        route: ITDRoute? = nil,
        updatedAt: Date? = nil
    ) {
        self.lines = lines
        self.route = route
        self.updatedAt = updatedAt
    }
    
}
