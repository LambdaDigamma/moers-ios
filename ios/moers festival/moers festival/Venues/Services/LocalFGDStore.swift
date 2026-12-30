//
//  LocalFGDStore.swift
//  moers festival
//
//  Created by Lennart Fischer on 09.05.24.
//  Copyright © 2024 Code for Niederrhein. All rights reserved.
//

import Foundation

public class LocalFGDStore {
    
    public static let fileManager: FileManager = .default
    
    public static func directory() -> URL? {
        
        #if DEBUG && targetEnvironment(simulator)
        if let path = ProcessInfo.processInfo.environment["FESTIVAL_SCREENSHOT_DIRECTORY"] {
            return URL(fileURLWithPath: path).appending(path: "map")
        }
        #endif
        guard let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        
        let fgdDirectory = documentsDirectory.appendingPathComponent("currentFGD")
        
        return fgdDirectory
        
    }
    
    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
