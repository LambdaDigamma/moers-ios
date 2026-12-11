//
//  CountingStatusFetcher.swift
//  AppUpdateFeatureTests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation
@testable import AppUpdateFeature

@MainActor
final class CountingStatusFetcher: AppStoreUpdateStatusFetching {
    private(set) var count = 0
    var fails = false

    func fetchStatus() async throws -> AppStoreUpdateStatus {
        count += 1
        if fails { throw StubError.lookupFailed }
        return .upToDate
    }
}
