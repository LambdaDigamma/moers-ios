//
//  AppUpdateTestingStatusFetcher.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

#if DEBUG
nonisolated struct AppUpdateTestingStatusFetcher: AppStoreUpdateStatusFetching {
    let status: AppStoreUpdateStatus

    func fetchStatus() async throws -> AppStoreUpdateStatus {
        status
    }
}
#endif
