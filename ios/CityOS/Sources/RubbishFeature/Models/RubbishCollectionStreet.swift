//
//  RubbishCollectionStreet.swift
//  Rubbish
//
//  Created by Lennart Fischer on 05.04.19.
//  Copyright © 2019 LambdaDigamma. All rights reserved.
//

import Foundation
import ModernNetworking

nonisolated public struct RubbishCollectionStreet: Model, Codable, Equatable {
    
    public typealias ID = Int
    
    public var id: ID
    public var street: String
    public var streetAddition: String?
    public var residualWaste: Int
    public var organicWaste: Int
    public var paperWaste: Int
    public var yellowBag: Int
    public var greenWaste: Int
    public var sweeperDay: String? = ""
    public var year: Int
    
    enum CodingKeys: String, CodingKey {
        case id = "id"
        case street = "name"
        case streetAddition = "street_addition"
        case residualWaste = "residual_tour"
        case organicWaste = "organic_tour"
        case paperWaste = "paper_tour"
        case yellowBag = "plastic_tour"
        case greenWaste = "cuttings_tour"
        case year = "year"
    }
    
    public var displayName: String {
        return "\(street) \(streetAddition ?? "")"
    }

    /// Tour numbers and the register year can change without changing an address.
    /// A reused ID or a new house-number range requires an explicit selection.
    public func currentMatch(in streets: [Self]) -> Self? {
        let matches = streets.filter { $0.id == id }
        guard matches.count == 1, let match = matches.first,
              match.street == street, match.streetAddition == streetAddition else { return nil }
        return match
    }
    
    public init(
        id: Int,
        street: String,
        streetAddition: String? = nil,
        residualWaste: Int,
        organicWaste: Int,
        paperWaste: Int,
        yellowBag: Int,
        greenWaste: Int,
        sweeperDay: String,
        year: Int = 2022
    ) {
        self.id = id
        self.street = street
        self.streetAddition = streetAddition
        self.residualWaste = residualWaste
        self.organicWaste = organicWaste
        self.paperWaste = paperWaste
        self.yellowBag = yellowBag
        self.greenWaste = greenWaste
        self.sweeperDay = sweeperDay
        self.year = year
    }
    
}
