//
//  AppUpdateReleaseNotesSection.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// What is new in the version: a few lines at first, and "More" shows the rest as the sheet grows to fit.
struct AppUpdateReleaseNotesSection: View {
    let releaseNotes: String
    let title: String
    let moreButtonTitle: String

    @State private var showsAll = false
    @State private var notesHeight: CGFloat = 0

    /// About four lines of release notes, shown before "More".
    @ScaledMetric(relativeTo: .subheadline) private var collapsedHeight: CGFloat = 84

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))

            ReleaseNotesView(releaseNotes)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { notesHeight = $0 }
                .frame(maxHeight: isCollapsed ? collapsedHeight : nil, alignment: .top)
                .clipped()
                .mask {
                    // Fades out the last visible line while the notes are cut short.
                    VStack(spacing: 0) {
                        Rectangle()
                        LinearGradient(colors: [.black, isCollapsed ? .clear : .black], startPoint: .top, endPoint: .bottom)
                            .frame(height: 20)
                    }
                }

            if isCollapsed {
                Button(moreButtonTitle) {
                    // As fast as the sheet's own resize spring, so the card grows as the sheet does.
                    withAnimation(.smooth(duration: 0.3)) { showsAll = true }
                }
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.plain)
                // Gone at once, like the App Store's "more": a fade would leave it over the lines it reveals.
                .transition(.identity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.appUpdateCardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var isCollapsed: Bool {
        showsAll == false && notesHeight > collapsedHeight + 1
    }
}
