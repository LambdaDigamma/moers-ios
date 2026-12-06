//
//  FestivalAppGroup.swift
//  moers festival
//
//  Compiled into the app, tvOS and the widgets: the servers of the festival API and what the
//  app shares with its widgets through the app group.
//

import Foundation

/// The festival API on each server.
enum FestivalServer {

    static let production = URL(string: "https://moers.app/api")!
    static let staging = URL(string: "https://staging.moers.app/api")!
    static let local = URL(string: "https://moers-festival.localhost/api")!

}

/// What the app and its widgets share through the app group.
enum FestivalAppGroup {

    static let identifier = "group.de.okfn.niederrhein.moers-festival"
    static let favoriteEventIDsKey = "widget.favorite-event-ids"
    private static let apiURLKey = "festival.api-url"

    static var defaults: UserDefaults? {
        UserDefaults(suiteName: identifier)
    }

    /// The festival API the app was last launched against, so the widgets show the same
    /// server; production until the app ran once.
    static var apiURL: URL {
        get { defaults?.string(forKey: apiURLKey).flatMap(URL.init(string:)) ?? FestivalServer.production }
        set { defaults?.set(newValue.absoluteString, forKey: apiURLKey) }
    }

}
