//
//  AppUpdateHero.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// The app's icon with the new version as a badge on its corner.
struct AppUpdateHero: View {
    let version: String?

    var body: some View {
        AppUpdateAppIcon()
            .overlay(alignment: .bottomTrailing) {
                if let version {
                    AppUpdateVersionBadge(version: version)
                        .offset(x: 18, y: 8)
                }
            }
    }
}
