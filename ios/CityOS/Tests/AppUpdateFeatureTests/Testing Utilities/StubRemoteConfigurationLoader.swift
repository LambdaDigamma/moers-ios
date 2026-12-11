//
//  StubRemoteConfigurationLoader.swift
//  AppUpdateFeatureTests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation
@testable import AppUpdateFeature

struct StubRemoteConfigurationLoader: RemoteAppUpdateConfigurationLoading {
    let configuration: RemoteAppUpdateConfiguration

    func fetchConfiguration() async throws -> RemoteAppUpdateConfiguration {
        configuration
    }
}
