//
//  AppStoreMetadata.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

nonisolated struct AppStoreMetadata: Decodable, Sendable {
    let version: String
    let trackViewUrl: URL
    let releaseNotes: String?
}
