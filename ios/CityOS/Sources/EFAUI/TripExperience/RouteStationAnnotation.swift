//
//  RouteStationAnnotation.swift
//  
//
//  Created by Lennart Fischer on 27.12.22.
//

import Foundation
import EFAAPI
import MapKit

nonisolated public class RouteStationAnnotation: MKPointAnnotation {
    
    public let stopID: Int?

    convenience init(point: ITDPoint) {
        self.init(name: TransitName.display(point.name), coordinate: point.coordinate, stopID: point.stopID)
    }

    public init(name: String, coordinate: CLLocationCoordinate2D, stopID: Int? = nil) {
        self.stopID = stopID
        super.init()
        self.title = name
        self.coordinate = coordinate
    }
}
