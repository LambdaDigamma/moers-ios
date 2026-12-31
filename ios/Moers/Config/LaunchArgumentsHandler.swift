//
//  LaunchArgumentsHandler.swift
//  Moers
//
//  Created by Lennart Fischer on 23.07.19.
//  Copyright © 2019 Lennart Fischer. All rights reserved.
//

import Foundation
import UIKit

struct LaunchArgumentsHandler {
    
    let userDefaults: UserDefaults

    /// Fixture and hosted test launches must work without third-party credentials.
    static var usesStaticServices: Bool {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        return isSnapshotting() || environment["XCTestConfigurationFilePath"] != nil
            || environment["MOERS_USE_STATIC_SERVICES"] == "1"
        #else
        false
        #endif
    }
    
    func handle() {
        
        resetIfNeeded()
        
        #if DEBUG
        if isSnapshotting() {
            UIView.setAnimationsEnabled(false)
        }
        #endif
        
    }

    private func resetIfNeeded() {
        
        guard CommandLine.arguments.contains("-reset") else {
            return
        }
        
        let defaultsName = Bundle.main.bundleIdentifier!
        userDefaults.removePersistentDomain(forName: defaultsName)
        
    }
    
    private func isSnapshotting() -> Bool {
        return UserDefaults.standard.bool(forKey: "FASTLANE_SNAPSHOT")
    }
    
    public static func isSnapshotting(checking userDefaults: UserDefaults = .standard) -> Bool {
        return userDefaults.bool(forKey: "FASTLANE_SNAPSHOT")
    }
    
}
