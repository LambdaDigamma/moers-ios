//
//  FailingRemoteConfigurationLoader.swift
//  AppUpdateFeatureTests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation
@testable import AppUpdateFeature

struct FailingRemoteConfigurationLoader: RemoteAppUpdateConfigurationLoading {
    func fetchConfiguration() async throws -> RemoteAppUpdateConfiguration {
        throw StubError.lookupFailed
    }
}
