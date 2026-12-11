//
//  AppUpdateBannerUpdateButton.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// The banner's Update button. A neutral fill keeps its label legible on any accent colour and on glass.
struct AppUpdateBannerUpdateButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.background)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.primary, in: Capsule())
                .fixedSize()
        }
        .buttonStyle(.plain)
    }
}
