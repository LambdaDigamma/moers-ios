//
//  ODVName.swift
//  
//
//  Created by Lennart Fischer on 25.07.20.
//

import Foundation
import XMLCoder

nonisolated public struct ODVName: Codable, Sendable, DynamicNodeDecoding, BaseStubbable {
    
    public var state: String
    public var method: String?
    public var elements: [ODVNameElement]?
    public var input: ODVNameInput?
    
    public enum CodingKeys: String, CodingKey {
        case state
        case method
        case elements = "odvNameElem"
        case input = "odvNameInput"
    }
    
    public static func nodeDecoding(for key: CodingKey) -> XMLDecoder.NodeDecoding {
        switch key {
            case CodingKeys.state:
                return .attribute
            case CodingKeys.method:
                return .attribute
            default:
                return .element
        }
    }
    
    public static func stub() -> ODVName {
        return ODVName(
            state: "identified",
            method: nil,
            elements: nil,
            input: nil
        )
    }
    
}

nonisolated extension ODVName {
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        state = try container.decode(String.self, forKey: .state)
        method = try container.decodeIfPresent(String.self, forKey: .method)
        input = try container.decodeIfPresent(ODVNameInput.self, forKey: .input)
        // A failed search echoes the input in an odvNameElem with no location attributes.
        if state == "notidentified" || state == "empty" {
            elements = []
        } else {
            elements = try container.decodeIfPresent([ODVNameElement].self, forKey: .elements)
        }
    }
}
