//
//  WidgetKind+Presentation.swift
//  moers festival
//

import Foundation

extension WidgetKind {

    var title: String {
        switch self {
        case .upcoming:
            return String(localized: "Upcoming")
        case .favorites:
            return String(localized: "Favorites")
        }
    }

    var fallbackURL: URL {
        switch self {
        case .upcoming:
            return WidgetConstants.eventsURL
        case .favorites:
            return WidgetConstants.favoritesURL
        }
    }

}
