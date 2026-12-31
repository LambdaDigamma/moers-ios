//
//  PetrolService.swift
//  
//
//  Created by Lennart Fischer on 15.12.21.
//

import Foundation
import CoreLocation

public protocol PetrolService {
    
    var petrolType: PetrolType { get set }
    
    var lastLoadLocation: CLLocation? { get set }
    
    func getPetrolStations(
        coordinate: CLLocationCoordinate2D,
        radius: Double,
        sorting: PetrolSorting,
        type: PetrolType,
        shouldReload: Bool
    ) async throws -> [PetrolStation]
    
    /// Prices for all grades around the city center, independent of the last device location.
    func loadCityPrices() async throws -> [PetrolStation]

    func getPetrolStation(
        id: PetrolStation.ID
    ) async throws -> PetrolStation
    
}
