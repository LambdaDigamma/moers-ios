//
//  WidgetKind.swift
//  moers festival
//
//  Created by Lennart Fischer on 05.04.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import Foundation

/// The widgets of the festival app; the app reloads them by these identifiers.
enum WidgetKind: String, Sendable {

    case upcoming = "de.okfn.niederrhein.moers-festival.widget.upcoming"
    case favorites = "de.okfn.niederrhein.moers-festival.widget.favorites"

}
