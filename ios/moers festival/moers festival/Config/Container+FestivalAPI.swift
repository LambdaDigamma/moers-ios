//
//  Container+FestivalAPI.swift
//  moers festival
//

import FactoryKit
import FestivalAPI
import Foundation
import ModernNetworking

extension ServerEnvironment {

    /// The base URL of the API; the festival endpoints live below it.
    var apiURL: URL {
        URL(string: "\(scheme)://\(host)/api")!
    }

}

extension Container {

    /// The festival API of the server environment chosen at launch.
    @MainActor
    var festivalAPI: Factory<FestivalAPI> {
        self { FestivalAPI(serverURL: (NetworkingConfiguration.environment ?? .production).apiURL) }
            .cached
    }

    /// The festival program from the festival API, for the shared event and place stores.
    @MainActor
    var programService: Factory<APIProgramService> {
        self { APIProgramService(api: self.festivalAPI(), contentStore: self.eventContentStore()) }
            .cached
    }

    @MainActor
    var eventContentStore: Factory<EventContentStore> {
        self { EventContentStore() }
    }

}
