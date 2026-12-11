//
//  AppStoreUpdateStatusFetching.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

public protocol AppStoreUpdateStatusFetching: Sendable {
    func fetchStatus() async throws -> AppStoreUpdateStatus
}
