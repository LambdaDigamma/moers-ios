//
//  AppUpdateBannerRow.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// One line of the banner: the summary, optionally the Update button, and the close button.
struct AppUpdateBannerRow: View {
    let title: String
    let subtitle: String
    let subtitleLineLimit: Int
    let updateButtonTitle: String
    let closeButtonTitle: String
    let showsUpdateButton: Bool
    let onShowDetails: (() -> Void)?
    let onUpdate: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            if let onShowDetails {
                Button(action: onShowDetails) { summary }
                    .buttonStyle(.plain)
            } else {
                summary
            }

            if showsUpdateButton {
                AppUpdateBannerUpdateButton(title: updateButtonTitle, action: onUpdate)
            }

            AppUpdateBannerCloseButton(title: closeButtonTitle, action: onClose)
        }
    }

    private var summary: AppUpdateBannerSummary {
        AppUpdateBannerSummary(title: title, subtitle: subtitle, subtitleLineLimit: subtitleLineLimit)
    }
}
