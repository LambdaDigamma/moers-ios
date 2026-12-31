//
//  DepartureViewModel.swift
//  
//
//  Created by Lennart Fischer on 08.12.21.
//

import Foundation
import Observation

@Observable
public class DepartureViewModel: Identifiable {
    
    public let id: UUID = UUID()
    public let isCancelled: Bool
    public let plannedPlatform: String?
    public let lineIdentifier: String
    public let tripCode: Int?
    
    public var description: String
    public var time: Date?
    public var actual: Date?
    public var transportType: TransportType
    public var platform: String?
    public var direction: String = ""
    public var symbol: String
    
    public init(departure: ITDDeparture) {
        self.isCancelled = departure.isCancelled
        self.plannedPlatform = departure.plannedPlatformName
        self.lineIdentifier = departure.servingLine.stateless
        self.tripCode = departure.servingLine.tripCode
        self.time = departure.regularDateTime.parsedDate
        self.actual = departure.actualDateTime?.parsedDate
        self.description = departure.servingLine.descriptionText ?? ""
        self.transportType = departure.servingLine.transportType
        self.direction = departure.servingLine.direction
        self.symbol = departure.servingLine.displaySymbol
        let platform = [departure.platformName, departure.platform].compactMap { $0 }.first { !$0.isEmpty }
        
        self.platform = platform
    }
    
    public var sanitizedPlatform: String {
        
        platform ?? ""
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
