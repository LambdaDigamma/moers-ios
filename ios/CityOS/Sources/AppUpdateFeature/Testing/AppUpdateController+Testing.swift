//
//  AppUpdateController+Testing.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

#if DEBUG
public extension AppUpdateController {
    convenience init(
        testingMode: AppUpdateTestingMode,
        storeURL: URL,
        version: String = "3.4.2"
    ) {
        self.init(
            statusFetcher: AppUpdateTestingStatusFetcher(
                status: .updateAvailable(
                    AppStoreUpdate(version: version, storeURL: storeURL)
                )
            ),
            remoteConfigurationLoader: AppUpdateTestingRemoteConfigurationLoader(
                configuration: testingMode.remoteConfiguration
            ),
            persistence: AppUpdatePersistence(keyPrefix: "app_update_feature_testing.\(UUID().uuidString)"),
            fallbackStoreURL: storeURL
        )
    }
}
#endif
