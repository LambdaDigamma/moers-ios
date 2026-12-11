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
        version: String = "3.4.2",
        releaseNotes: String? = AppUpdateController.sampleReleaseNotes
    ) {
        self.init(
            statusFetcher: AppUpdateTestingStatusFetcher(
                status: .updateAvailable(
                    AppStoreUpdate(version: version, storeURL: storeURL, releaseNotes: releaseNotes)
                )
            ),
            remoteConfigurationLoader: AppUpdateTestingRemoteConfigurationLoader(
                configuration: testingMode.remoteConfiguration
            ),
            persistence: AppUpdatePersistence(keyPrefix: "app_update_feature_testing.\(UUID().uuidString)"),
            fallbackStoreURL: storeURL
        )
    }

    /// Markdown long enough to be shortened in the update sheet, so the list layout and "More" can be tried.
    static let sampleReleaseNotes = """
        This version brings:
        - A **new look** for the update prompt, with the release notes of the new version.
        - The programme loads faster on slow connections.
        - Fixes a crash when opening the map while offline.
        - Better VoiceOver labels on the schedule.
        - Many smaller fixes and improvements.
        """
}
#endif
