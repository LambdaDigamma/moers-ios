//
//  Container+LocationEventService.swift
//  moers festival
//
//  Created for Factory migration
//

import Foundation
import FactoryKit

public extension Container {
    
    @MainActor
    var locationEventService: Factory<LocationEventService> {
        self {
            APILocationEventService(api: self.festivalAPI(), venuePictures: self.venuePictureStore())
        }
        .singleton
    }

}
