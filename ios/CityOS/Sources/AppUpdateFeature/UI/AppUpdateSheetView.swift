//
//  AppUpdateSheetView.swift
//
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

public struct AppUpdateSheetView: View {
    
    @Environment(\.self) private var environment

    private let presentation: AppUpdatePresentation
    private let copy: AppUpdateCopy
    private let onUpdate: (URL) -> Void
    private let onClose: () -> Void

    /// Reports the height the sheet needs to show everything, so its presenter can size it to fit.
    public var onContentHeightChange: ((CGFloat) -> Void)?

    @State private var contentHeight: CGFloat = 0
    @State private var barHeight: CGFloat = 0

    public init(
        presentation: AppUpdatePresentation,
        copy: AppUpdateCopy = AppUpdateCopy(),
        onUpdate: @escaping (URL) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.presentation = presentation
        self.copy = copy
        self.onUpdate = onUpdate
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            
            ScrollView {
                
                VStack(alignment: .leading, spacing: 16) {
                    
                    hero
                        .padding(.bottom, 4)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(sheetTitle)
                            .font(.title2.weight(.bold))

                        Text(sheetSubtitle)
                            .font(.body)

                        Text(sheetBody)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    actionSection
                        .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                // With a close button, lifts the hero into the bar's row, level with that button.
                .padding(.top, presentation.allowsDismissal ? -36 : 28)
                .padding(.bottom, 16)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                
            }
            .scrollBounceBehavior(.basedOnSize)
            #if os(iOS)
            .presentationBackground {
                Self.sheetBackground.ignoresSafeArea()
            }
            .background(Self.sheetBackground.ignoresSafeArea())
            #endif
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { barHeight = $0 }
            .onChange(of: contentHeight + barHeight, initial: true) { _, height in
                if contentHeight > 0 { onContentHeightChange?(height) }
            }
            .toolbar {
                if presentation.allowsDismissal {
                    ToolbarItem {
                        closeButton
                    }
                }
            }
        }
    }

    // The app's icon with the new version as a badge on its corner.
    private var hero: some View {
        heroIcon
            .overlay(alignment: .bottomTrailing) {
                if let version = presentation.version {
                    Text(version)
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(updateButtonLabelColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor, in: Capsule())
                        .padding(3)
                        .background(Self.sheetBackground, in: Capsule())
                        .fixedSize()
                        .offset(x: 18, y: 8)
                        .accessibilityLabel(Text("Version \(version)", bundle: .module))
                }
            }
    }

    @ViewBuilder
    private var heroIcon: some View {
        #if os(iOS)
        if let icon = Self.appIcon {
            Image(uiImage: icon)
                .resizable()
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .strokeBorder(.primary.opacity(0.1), lineWidth: 0.5)
                }
                .accessibilityHidden(true)
        } else {
            heroSymbol
        }
        #else
        heroSymbol
        #endif
    }

    private var heroSymbol: some View {
        Image(systemName: "arrow.down.circle.fill")
            .font(.system(size: 84))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(Color.accentColor)
            .accessibilityHidden(true)
    }

    private static var sheetBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #else
        Color.clear
        #endif
    }

    #if os(iOS)
    /// An `AppUpdateIcon` image in the app's asset catalog, rendered large enough to stay sharp here.
    /// Without one, the home screen icon file is used, which is smaller and looks soft.
    private static let appIcon: UIImage? = {
        if let icon = UIImage(named: "AppUpdateIcon") { return icon }

        guard
            let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
            let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
            let name = (primary["CFBundleIconFiles"] as? [String])?.last
        else { return nil }
        return UIImage(named: name)
    }()
    #endif

    @ViewBuilder
    private var closeButton: some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, *) {
            Button(role: .close, action: onClose)
        } else {
            Button(action: onClose) {
                Label(copy.closeButtonTitle, systemImage: "xmark")
            }
        }
    }

    private var actionSection: some View {
        VStack(spacing: 10) {
            updateButton

            if presentation.allowsDismissal == false {
                Text(copy.sheetRequiredFooter)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
        }
    }

    private var updateButton: some View {
        Button {
            onUpdate(presentation.storeURL)
        } label: {
            Text(updateButtonTitle)
                .font(.headline)
                .foregroundStyle(updateButtonLabelColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.accentColor, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // Black on a light accent colour (festival yellow), white on a dark one (city blue).
    private var updateButtonLabelColor: Color {
        let accent = Color.accentColor.resolve(in: environment)
        let luminance = 0.2126 * accent.linearRed + 0.7152 * accent.linearGreen + 0.0722 * accent.linearBlue
        return luminance > 0.35 ? .black : .white
    }

    private var sheetTitle: String {
        presentation.allowsDismissal ? copy.sheetTitle : copy.requiredSheetTitle
    }

    private var sheetSubtitle: String {
        presentation.allowsDismissal ? copy.sheetSubtitle : copy.requiredSheetSubtitle
    }

    private var sheetBody: String {
        presentation.allowsDismissal ? copy.sheetBody : copy.requiredSheetBody
    }

    private var updateButtonTitle: String {
        presentation.allowsDismissal ? copy.updateButtonTitle : copy.requiredUpdateButtonTitle
    }
}

#Preview {
    
    VStack {
        
    }
    .sheet(isPresented: .constant(true)) {
        
        AppUpdateSheetView(
            presentation: .init(
                version: "2.3.4",
                storeURL: URL(string: "https://example.org")!,
                allowsDismissal: true
            ),
            onUpdate: { _ in
            },
            onClose: {}
        )
        
    }
    
}
