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
    /// What is new in this version, as written for the App Store; `nil` when there are none.
    public let releaseNotes: String?

    public var id: String { version }

    public init(version: String, storeURL: URL, releaseNotes: String? = nil) {
        self.version = version
        self.storeURL = storeURL
        self.releaseNotes = releaseNotes.flatMap { $0.isEmpty ? nil : $0 }
    }
}
