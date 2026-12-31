//
//  ITDServingLine.swift
//  
//
//  Created by Lennart Fischer on 19.04.21.
//

import Foundation
import XMLCoder

nonisolated public struct ITDServingLine: Codable, Equatable, DynamicNodeDecoding, BaseStubbable, Sendable {
    
    public var direction: String
    public var directionFrom: String?
    public var descriptionText: String?
    public var code: String
    public var number: String
    public var symbol: String
    public var `operator`: ITDOperator?
    public var destinationID: String
    public var transportType: TransportType
    public var noTrain: ITDNoTrain?

    public var displaySymbol: String { TransitName.line(symbol.isEmpty ? number : symbol) }

    /// The stop monitor accepts a DIVA line without a direction or schedule version.
    /// Preserve the supplement (e.g. the 2 in ddb:90RE4:2:R:j27 for RE42).
    public var monitorLine: String? {
        let parts = stateless.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count >= 3, !parts[0].isEmpty, !parts[1].isEmpty else { return nil }
        return parts.prefix(3).map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: ":") + ":"
    }
    
    public var productID: Int?
    public var stateless: String
    public var realtime: Bool
    public var valid: String?
    public var tripCode: Int?
    
    public static func nodeDecoding(for key: CodingKey) -> XMLDecoder.NodeDecoding {
        switch key {
            case CodingKeys.operator, CodingKeys.descriptionText, CodingKeys.noTrain:
                return .element
            case CodingKeys.direction, CodingKeys.stateless, CodingKeys.tripCode,
                 CodingKeys.destinationID, CodingKeys.realtime,
                 CodingKeys.valid, CodingKeys.code, CodingKeys.number,
                 CodingKeys.symbol, CodingKeys.transportType, CodingKeys.productID, CodingKeys.directionFrom:
                return .attribute
            default:
                return .elementOrAttribute
        }
    }
    
    public enum CodingKeys: String, CodingKey {
        case descriptionText = "itdRouteDescText"
        case `operator` = "itdOperator"
        case direction = "direction"
        case directionFrom = "directionFrom"
        case stateless = "stateless"
        case destinationID = "destID"
        case realtime = "realtime"
        case valid = "valid"
        case code = "code"
        case number = "number"
        case symbol = "symbol"
        case transportType = "motType"
        case productID = "productId"
        case noTrain = "itdNoTrain"
        case tripCode = "key"
    }
    
    public static func stub() -> ITDServingLine {
        return ITDServingLine(
            direction: "DU-Hbf",
            directionFrom: nil,
            descriptionText: "Geldern Bf - Kamp-Lintfort - Moers - Duisburg Hbf",
            code: "5",
            number: "SB30",
            symbol: "SB30",
            operator: nil,
            destinationID: "",
            transportType: .rapidBus,
            noTrain: ITDNoTrain(name: "Niederflurbus", fullName: nil, delay: nil),
            productID: 0,
            stateless: "",
            realtime: false,
            valid: nil
        )
    }
    
}
