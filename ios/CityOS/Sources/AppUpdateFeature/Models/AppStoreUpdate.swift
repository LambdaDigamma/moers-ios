//
//  AppStoreUpdate.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

nonisolated public struct AppStoreUpdate: Equatable, Identifiable, Sendable {
    public let version: String
    public let storeURL: URL

    public var id: String { version }

    public init(version: String, storeURL: URL) {
        self.version = version
        self.storeURL = storeURL
    }
}
