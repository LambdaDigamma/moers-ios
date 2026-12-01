//
//  APIAppUpdateConfigurationLoader.swift
//  moers festival
//

import AppUpdateFeature
import FestivalAPI

/// Whether this app version must be updated, from the festival API's app config for iOS.
struct APIAppUpdateConfigurationLoader: RemoteAppUpdateConfigurationLoading {

    let api: FestivalAPI

    func fetchConfiguration() async throws -> RemoteAppUpdateConfiguration {
        let config = try await api.client.festival_v2_appConfig_show(query: .init(platform: .ios)).ok.body.json.data
        return RemoteAppUpdateConfiguration(forceUpdate: config.forceUpdate, enableClosing: config.enableClosing)
    }

}
