//
//  ITDDate.swift
//  
//
//  Created by Lennart Fischer on 25.07.20.
//

import Foundation
import XMLCoder

nonisolated public struct ITDDate: Codable, Equatable, Hashable, Sendable, DynamicNodeDecoding {
    
    public var weekday: Int
    public var year: Int
    public var month: Int
    public var day: Int
    var message: ITDMessage?
    
    public enum CodingKeys: String, CodingKey {
        case weekday
        case year
        case month
        case day
        case message = "itdMessage"
    }
    
    public static func nodeDecoding(for key: CodingKey) -> XMLDecoder.NodeDecoding {
        key.stringValue == CodingKeys.message.rawValue ? .element : .attribute
    }
    
}
