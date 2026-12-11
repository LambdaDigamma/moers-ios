//
//  Color+AppUpdate.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

extension Color {
    /// The solid page of the update sheet.
    static var appUpdateSheetBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #else
        Color.clear
        #endif
    }

    /// A card on the update sheet's page, such as the release notes.
    static var appUpdateCardBackground: Color {
        #if os(iOS)
        Color(uiColor: .secondarySystemBackground)
        #else
        Color.secondary.opacity(0.12)
        #endif
    }
}
