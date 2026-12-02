//
//  NetworkingConfiguration.swift
//  moers festival
//
//  Created by Lennart Fischer on 13.01.21.
//  Copyright © 2021 Code for Niederrhein. All rights reserved.
//

import UIKit
import AppScaffold

/// Chooses the server at launch: production, or in debug builds the one picked in the app's
/// settings. The widgets get the same server through the app group.
class NetworkingConfiguration: BootstrappingProcedureStep {

    /// The festival API of the chosen server; set by this first bootstrapping step.
    private(set) static var apiURL: URL?

    func execute(with application: UIApplication) {
        let apiURL = Self.chosenAPIURL()
        Self.apiURL = apiURL
        FestivalAppGroup.apiURL = apiURL
    }

    private static func chosenAPIURL() -> URL {
        #if DEBUG && !os(tvOS)
        if LaunchArguments().useMockedData() {
            return FestivalServer.local
        }
        switch UserDefaults.standard.string(forKey: "environment") {
            case "staging":
                return FestivalServer.staging
            case "local":
                return FestivalServer.local
            case "custom":
                let address = UserDefaults.standard.string(forKey: "customUrlTextField") ?? ""
                let server = address.contains("://") ? address : "https://\(address)"
                if let url = URL(string: server), url.host() != nil {
                    return url.appending(path: "api")
                }
            default:
                break
        }
        #endif
        return FestivalServer.production
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
