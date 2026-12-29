//
//  RubbishPickupItem.swift
//  Rubbish
//
//  Created by Lennart Fischer on 26.12.19.
//

import Foundation
import ModernNetworking

nonisolated public struct RubbishPickupItem: Model, Codable, Identifiable, Equatable, Sendable {
    
    public let id: UUID = UUID()
    
    public var date: Date
    public var type: RubbishWasteType

    /// A pickup is a civil day in Moers, even when the device is travelling.
    public static let collectionCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return calendar
    }()
    
    public init(date: Date, type: RubbishWasteType) {
        self.date = date
        self.type = type
    }
    
    enum CodingKeys: String, CodingKey {
        case date
        case type
    }
    
    public static let placeholder: [RubbishPickupItem] = {
        
        let now = Date()
        
        return [
            RubbishPickupItem(date: now, type: .organic),
            RubbishPickupItem(date: now, type: .paper),
            RubbishPickupItem(date: Date(timeIntervalSinceNow: 1 * 24 * 60 * 60), type: .plastic),
            RubbishPickupItem(date: Date(timeIntervalSinceNow: 2 * 24 * 60 * 60), type: .residual)
        ]
    }()
    
    public static var decoder: JSONDecoder {
        
        let decoder = JSONDecoder()
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = collectionCalendar
        formatter.timeZone = collectionCalendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        
        decoder.keyDecodingStrategy = .useDefaultKeys
        decoder.dateDecodingStrategy = .formatted(formatter)
        
        return decoder
        
    }
    
}
