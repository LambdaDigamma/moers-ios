//
//  AppUpdateSheetBottomBar.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// Pins `bar` to the bottom of a scroll view. From iOS 26 the content scrolls on under it and fades out behind it
/// with the soft scroll edge effect; before, the bar covers it with the sheet's background.
struct AppUpdateSheetBottomBar<Bar: View>: ViewModifier {
    @ViewBuilder let bar: () -> Bar

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, *) {
            content
                .safeAreaBar(edge: .bottom, content: bar)
                .scrollEdgeEffectStyle(.soft, for: .bottom)
        } else {
            content
                .safeAreaInset(edge: .bottom) {
                    bar().background(Color.appUpdateSheetBackground)
                }
        }
    }
}
