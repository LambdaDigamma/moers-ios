//
//  AppUpdateTestingRemoteConfigurationLoader.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

#if DEBUG
nonisolated struct AppUpdateTestingRemoteConfigurationLoader: RemoteAppUpdateConfigurationLoading {
    let configuration: RemoteAppUpdateConfiguration

    func fetchConfiguration() async throws -> RemoteAppUpdateConfiguration {
        configuration
    }
}
#endif
