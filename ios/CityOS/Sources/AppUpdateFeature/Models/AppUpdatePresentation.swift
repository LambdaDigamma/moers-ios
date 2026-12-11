//
//  AppUpdatePresentation.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

public struct AppUpdatePresentation: Equatable, Identifiable, Sendable {
    public let version: String?
    public let storeURL: URL
    public let allowsDismissal: Bool
    /// What is new in the version, shown in the update sheet when there is something to show.
    public let releaseNotes: String?

    public var id: String {
        [
            version ?? "unknown",
            storeURL.absoluteString,
            allowsDismissal ? "dismissible" : "required"
        ].joined(separator: "|")
    }

    public init(version: String?, storeURL: URL, allowsDismissal: Bool, releaseNotes: String? = nil) {
        self.version = version
        self.storeURL = storeURL
        self.allowsDismissal = allowsDismissal
        self.releaseNotes = releaseNotes
    }
}
