//
//  StubStatusFetcher.swift
//  AppUpdateFeatureTests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation
@testable import AppUpdateFeature

struct StubStatusFetcher: AppStoreUpdateStatusFetching {
    let result: Result<AppStoreUpdateStatus, StubError>

    func fetchStatus() async throws -> AppStoreUpdateStatus {
        try result.get()
    }
}
