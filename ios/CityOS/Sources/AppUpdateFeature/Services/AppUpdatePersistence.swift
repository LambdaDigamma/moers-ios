//
//  AppUpdatePersistence.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

public final class AppUpdatePersistence {
    private let userDefaults: UserDefaults
    private let keyPrefix: String

    public init(userDefaults: UserDefaults = .standard, keyPrefix: String = "app_update_feature") {
        self.userDefaults = userDefaults
        self.keyPrefix = keyPrefix
    }

    public func didDismissBanner(for version: String) -> Bool {
        userDefaults.bool(forKey: dismissalKey(for: version))
    }

    public func dismissBanner(for version: String) {
        userDefaults.set(true, forKey: dismissalKey(for: version))
    }

    /// When the user last closed a closable forced-update sheet.
    public var forcedSheetDismissalDate: Date? {
        get { userDefaults.object(forKey: "\(keyPrefix).forcedSheet.dismissed") as? Date }
        set { userDefaults.set(newValue, forKey: "\(keyPrefix).forcedSheet.dismissed") }
    }

    private func dismissalKey(for version: String) -> String {
        "\(keyPrefix).banner.dismissed.\(version)"
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
