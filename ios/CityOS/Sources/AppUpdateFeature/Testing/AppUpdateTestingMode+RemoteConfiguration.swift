//
//  AppUpdateTestingMode+RemoteConfiguration.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

#if DEBUG
extension AppUpdateTestingMode {
    var remoteConfiguration: RemoteAppUpdateConfiguration {
        switch self {
            case .banner:
                return .disabled
            case .forcedSheet:
                return RemoteAppUpdateConfiguration(forceUpdate: true, enableClosing: true)
            case .forcedSheetRequired:
                return RemoteAppUpdateConfiguration(forceUpdate: true, enableClosing: false)
        }
    }
}
#endif
