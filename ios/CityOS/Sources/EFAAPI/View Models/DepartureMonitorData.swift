//
//  DepartureMonitorData.swift
//  
//
//  Created by Lennart Fischer on 15.12.22.
//

import Foundation

public struct DepartureMonitorData {
    
    public var date: Date
    public var name: String = ""
    public var stop: TransitLocation?
    public var departures: [DepartureViewModel]
    public var lineIdentifiers: [String: Set<String>]
    
    public init(
        date: Date, name: String, departures: [DepartureViewModel],
        servingLines: [ITDServingLine] = [], stop: TransitLocation? = nil
    ) {
        self.date = date
        self.name = name
        self.stop = stop
        self.departures = departures
        lineIdentifiers = [:]
        for line in servingLines where !line.displaySymbol.isEmpty {
            if let identifier = line.monitorLine {
                lineIdentifiers[line.displaySymbol, default: []].insert(identifier)
            }
        }
    }
    
}
