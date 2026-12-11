//
//  AppUpdateBannerBackground.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// The material capsule behind a floating banner.
struct AppUpdateBannerBackground: View {
    var body: some View {
        Capsule()
            .fill(.regularMaterial)
            .overlay {
                Capsule()
                    .strokeBorder(Color.primary.opacity(0.08))
            }
            .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
    }
}
