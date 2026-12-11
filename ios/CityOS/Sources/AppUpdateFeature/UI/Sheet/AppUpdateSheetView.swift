//
//  AppUpdateSheetView.swift
//
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

public struct AppUpdateSheetView: View {
    private let presentation: AppUpdatePresentation
    private let copy: AppUpdateCopy
    private let onUpdate: (URL) -> Void
    private let onClose: () -> Void

    /// Reports the height the sheet needs to show everything, so its presenter can size it to fit.
    public var onContentHeightChange: ((CGFloat) -> Void)?

    @State private var contentHeight: CGFloat = 0
    @State private var topBarHeight: CGFloat = 0
    @State private var bottomBarHeight: CGFloat = 0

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
                    AppUpdateHero(version: presentation.version)
                        .padding(.bottom, 4)

                    AppUpdateSheetHeader(
                        title: presentation.allowsDismissal ? copy.sheetTitle : copy.requiredSheetTitle,
                        message: presentation.allowsDismissal ? copy.sheetMessage : copy.requiredSheetMessage
                    )

                    if let releaseNotes = presentation.releaseNotes {
                        AppUpdateReleaseNotesSection(
                            releaseNotes: releaseNotes,
                            title: copy.releaseNotesTitle,
                            moreButtonTitle: copy.releaseNotesMoreButtonTitle
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                // With a close button, lifts the hero into the bar's row, level with that button.
                .padding(.top, presentation.allowsDismissal ? -36 : 28)
                .padding(.bottom, 16)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .modifier(AppUpdateSheetBottomBar {
                AppUpdateSheetActions(
                    updateButtonTitle: presentation.allowsDismissal ? copy.updateButtonTitle : copy.requiredUpdateButtonTitle,
                    footer: presentation.allowsDismissal ? nil : copy.sheetRequiredFooter,
                    onUpdate: { onUpdate(presentation.storeURL) }
                )
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 16)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bottomBarHeight = $0 }
            })
            #if os(iOS)
            .presentationBackground {
                Color.appUpdateSheetBackground.ignoresSafeArea()
            }
            .background(Color.appUpdateSheetBackground.ignoresSafeArea())
            #endif
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topBarHeight = $0 }
            .onChange(of: contentHeight + topBarHeight + bottomBarHeight, initial: true) { _, height in
                if contentHeight > 0 { onContentHeightChange?(height) }
            }
            .toolbar {
                if presentation.allowsDismissal {
                    ToolbarItem {
                        AppUpdateCloseButton(title: copy.closeButtonTitle, action: onClose)
                    }
                }
            }
        }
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
                allowsDismissal: true,
                releaseNotes: "Fixes an issue where the status of an act was not updated correctly."
            ),
            onUpdate: { _ in
            },
            onClose: {}
        )
        
    }
    
}
