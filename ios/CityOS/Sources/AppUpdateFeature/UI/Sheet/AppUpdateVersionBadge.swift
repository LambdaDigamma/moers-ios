//
//  AppUpdateVersionBadge.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// The new version in an accent-coloured capsule, cut out from what lies beneath it.
struct AppUpdateVersionBadge: View {
    let version: String

    @Environment(\.accentLabelColor) private var labelColor

    var body: some View {
        Text(version)
            .font(.caption.weight(.bold))
            .monospacedDigit()
            .foregroundStyle(labelColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.accentColor, in: Capsule())
            .padding(3)
            .background(Color.appUpdateSheetBackground, in: Capsule())
            .fixedSize()
            .accessibilityLabel(Text("Version \(version)", bundle: .module))
    }
}
