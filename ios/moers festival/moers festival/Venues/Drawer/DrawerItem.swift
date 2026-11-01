//
//  DrawerItem.swift
//  moers festival
//
//  Created by Lennart Fischer on 15.05.24.
//  Copyright © 2024 Code for Niederrhein. All rights reserved.
//

import Foundation
import Events

nonisolated enum DrawerItem: Hashable, Sendable {
    case venue(Place.ID)
    case booth(UUID)
}
