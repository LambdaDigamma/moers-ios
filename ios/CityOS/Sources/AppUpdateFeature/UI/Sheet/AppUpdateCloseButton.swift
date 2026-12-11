//
//  AppUpdateCloseButton.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// The system close button in a bar, with a labelled fallback before iOS 26.
struct AppUpdateCloseButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, *) {
            Button(role: .close, action: action)
        } else {
            Button(action: action) {
                Label(title, systemImage: "xmark")
            }
        }
    }
}
