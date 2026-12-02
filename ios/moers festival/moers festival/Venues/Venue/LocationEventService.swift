//
//  LocationEventService.swift
//  moers festival
//
//  Created by Lennart Fischer on 06.05.22.
//  Copyright © 2022 Code for Niederrhein. All rights reserved.
//

import Core
import Foundation
import ModernNetworking
import Events
import OSLog

/// Venues and the layers of the festival ground map.
public protocol LocationEventService {

    func showVenue(id: Place.ID) async throws -> Place

    /// Downloads the map layers into the local archive and posts `updateFestivalGeoData` when
    /// done. HTTP caching decides what is fresh; `force` revalidates everything with the server.
    func updateLocalFestivalArchive(force: Bool) async

}

public extension Notification.Name {
    
    static let updateFestivalGeoData = Notification.Name("updateFestivalGeoData")
    
}
