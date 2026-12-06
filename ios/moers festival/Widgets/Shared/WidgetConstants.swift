//
//  WidgetConstants.swift
//  moers festival
//
//  Created by Lennart Fischer on 05.04.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//


import Foundation
import SwiftUI
import WidgetKit

enum WidgetConstants {

    static let eventsCacheFilename = "widget-events-cache.json"
    static let venuesCacheFilename = "widget-venues-cache.json"

    static func eventURL(for eventID: Int) -> URL {
        URL(string: "moersfestival:///events/\(eventID)")!
    }

    static var favoritesURL: URL {
        URL(string: "moersfestival:///favorites")!
    }

    static var eventsURL: URL {
        URL(string: "moersfestival:///events")!
    }

}
