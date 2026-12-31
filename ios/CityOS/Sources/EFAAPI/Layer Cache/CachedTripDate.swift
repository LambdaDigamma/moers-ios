//
//  CachedTripDate.swift
//  
//
//  Created by Lennart Fischer on 18.12.22.
//

import Foundation

nonisolated public enum CachedTripDate: Codable, Sendable {
    
    case departure(Date)
    case arrival(Date)
    
    public func toExperience() -> TripDate {
        switch self {
            case .departure(let date):
                return .departure(date)
            case .arrival(let date):
                return .arrival(date)
        }
    }
    
}
