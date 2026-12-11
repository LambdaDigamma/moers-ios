//
//  RemoteAppUpdateConfiguration.swift
//
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

nonisolated public struct RemoteAppUpdateConfiguration: Equatable, Sendable {
    public static let disabled = RemoteAppUpdateConfiguration(forceUpdate: false, enableClosing: false)

    public let forceUpdate: Bool
    public let enableClosing: Bool

    public init(forceUpdate: Bool, enableClosing: Bool) {
        self.forceUpdate = forceUpdate
        self.enableClosing = enableClosing
    }
}


