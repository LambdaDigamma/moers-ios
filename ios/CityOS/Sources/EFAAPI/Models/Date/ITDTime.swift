//
//  ITDTime.swift
//  
//
//  Created by Lennart Fischer on 25.07.20.
//

import Foundation
import XMLCoder

nonisolated public struct ITDTime: Codable, Equatable, Hashable, Sendable, DynamicNodeDecoding {
    
    public var hour: Int
    public var minute: Int
    var message: ITDMessage?
    
    public enum CodingKeys: String, CodingKey {
        case hour
        case minute
        case message = "itdMessage"
    }
    
    public static func nodeDecoding(for key: CodingKey) -> XMLDecoder.NodeDecoding {
        key.stringValue == CodingKeys.message.rawValue ? .element : .attribute
    }
    
    public var formatted: String {
        String(format: "%02d:%02d", hour, minute)
    }
    
}
