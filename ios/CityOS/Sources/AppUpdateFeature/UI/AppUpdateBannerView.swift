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
        switch style {
            case .floating:
                content
                    .padding(.leading, 12)
                    .padding(.trailing, 10)
                    .padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(Color.primary.opacity(0.08))
                    }
                    .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
            case .accessory:
                content
                    .padding(.leading, 10)
                    .padding(.trailing, 6)
        }
    }

    /// A narrow accessory, as beside a vertical tab bar, drops the Update button so the title stays
    /// readable; tapping the banner still leads to the update.
    @ViewBuilder
    private var content: some View {
        if onShowDetails != nil {
            ViewThatFits(in: .horizontal) {
                row(showsUpdateButton: true)
                row(showsUpdateButton: false)
            }
        } else {
            row(showsUpdateButton: true)
        }
    }

    private func row(showsUpdateButton: Bool) -> some View {
        HStack(spacing: 10) {
            if let onShowDetails {
                Button(action: onShowDetails) { summary }
                    .buttonStyle(.plain)
            } else {
                summary
            }

            if showsUpdateButton {
                // A neutral fill keeps the label legible on any accent colour and on glass.
                Button {
                    onUpdate(presentation.storeURL)
                } label: {
                    Text(copy.updateButtonTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.background)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.primary, in: Capsule())
                        .fixedSize()
                }
                .buttonStyle(.plain)
            }

            Button {
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(copy.closeButtonTitle))
        }
    }

    private var summary: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.down.circle.fill")
                .font(.title)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(copy.bannerTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                subtitle
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(style == .floating ? 2 : 1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// The accessory is one compact row, so it names the version instead of repeating the title.
    private var subtitle: Text {
        if style == .accessory, let version = presentation.version {
            Text("Version \(version)", bundle: .module)
        } else {
            Text(copy.bannerMessage)
        }
    }
}
