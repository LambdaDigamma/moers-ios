//
//  AppUpdateBannerView.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

public struct AppUpdateBannerView: View {
    public enum Style: Sendable {
        /// A self-contained material capsule that floats above the content.
        case floating
        /// Bare content for a container that draws its own background, such as a tab bar accessory.
        case accessory
    }

    private let presentation: AppUpdatePresentation
    private let copy: AppUpdateCopy
    private let style: Style
    private let onShowDetails: (() -> Void)?
    private let onUpdate: (URL) -> Void
    private let onClose: () -> Void

    public init(
        presentation: AppUpdatePresentation,
        copy: AppUpdateCopy = AppUpdateCopy(),
        style: Style = .floating,
        onShowDetails: (() -> Void)? = nil,
        onUpdate: @escaping (URL) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.presentation = presentation
        self.copy = copy
        self.style = style
        self.onShowDetails = onShowDetails
        self.onUpdate = onUpdate
        self.onClose = onClose
    }

    public var body: some View {
        // Narrow, as beside a vertical tab bar, the row drops the Update button so the title stays readable;
        // tapping the banner still leads to the update. Without that tap, both rows keep the button.
        ViewThatFits(in: .horizontal) {
            row(showsUpdateButton: true)
            row(showsUpdateButton: onShowDetails == nil)
        }
        .padding(.leading, style == .floating ? 12 : 10)
        .padding(.trailing, style == .floating ? 10 : 6)
        .padding(.vertical, style == .floating ? 10 : 0)
        .background {
            if style == .floating {
                AppUpdateBannerBackground()
            }
        }
    }

    private func row(showsUpdateButton: Bool) -> AppUpdateBannerRow {
        AppUpdateBannerRow(
            title: copy.bannerTitle,
            subtitle: subtitle,
            subtitleLineLimit: style == .floating ? 2 : 1,
            updateButtonTitle: copy.updateButtonTitle,
            closeButtonTitle: copy.closeButtonTitle,
            showsUpdateButton: showsUpdateButton,
            onShowDetails: onShowDetails,
            onUpdate: { onUpdate(presentation.storeURL) },
            onClose: onClose
        )
    }

    /// The accessory is one compact row, so it names the version instead of repeating the title.
    private var subtitle: String {
        if style == .accessory, let version = presentation.version {
            String(localized: "Version \(version)", bundle: .module)
        } else {
            copy.bannerMessage
        }
    }
}
