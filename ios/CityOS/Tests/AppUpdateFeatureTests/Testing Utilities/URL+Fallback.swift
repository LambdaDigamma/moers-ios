//
//  URL+Fallback.swift
//  AppUpdateFeatureTests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation
@testable import AppUpdateFeature

extension URL {
    static let fallback = URL(string: "itms-apps://itunes.apple.com/app/id123456")!
}
