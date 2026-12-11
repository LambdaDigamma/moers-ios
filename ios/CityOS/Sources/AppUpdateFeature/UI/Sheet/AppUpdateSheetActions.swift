//
//  AppUpdateSheetActions.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// The update button, and for a required update a note that the app waits for it.
struct AppUpdateSheetActions: View {
    let updateButtonTitle: String
    let footer: String?
    let onUpdate: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            AppUpdateSheetButton(title: updateButtonTitle, action: onUpdate)

            if let footer {
                Text(footer)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
