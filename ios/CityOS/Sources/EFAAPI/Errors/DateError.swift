//
//  DateError.swift
//  EFAAPI
//
//  Created by Lennart Fischer on 10.02.20.
//

import Foundation

nonisolated public enum DateError: Int, Codable, LocalizedError {
    
    case invalidDate = -1
    case yearOutOfRange = -10
    case monthOutOfRange = -20
    case dayOutOfRange = -30
    case dateOutsideOfSchedulePeriod = -4001
    
    public var errorDescription: String? {
        
        switch self {
            case .invalidDate:
                return String(localized: "The provided date is invalid.", bundle: .module)
            case .yearOutOfRange:
                return String(localized: "The provided year is out of range.", bundle: .module)
            case .monthOutOfRange:
                return String(localized: "The provided month is out of range.", bundle: .module)
            case .dayOutOfRange:
                return String(localized: "The provided day is out of range.", bundle: .module)
            case .dateOutsideOfSchedulePeriod:
                return String(localized: "No timetable is available for this date. Choose another date.", bundle: .module)
        }
        
    }
    
}
