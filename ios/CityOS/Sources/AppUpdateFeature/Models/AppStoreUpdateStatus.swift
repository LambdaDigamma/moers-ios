//
//  AppStoreUpdateStatus.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

nonisolated public enum AppStoreUpdateStatus: Equatable, Sendable {
    case newerVersionInstalled
    case upToDate
    case updateAvailable(AppStoreUpdate)
}
