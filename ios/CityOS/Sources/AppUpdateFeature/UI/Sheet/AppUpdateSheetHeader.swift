//
//  AppUpdateSheetHeader.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// What the sheet asks of the user: a title, then what to do and why.
struct AppUpdateSheetHeader: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title2.weight(.bold))

            Text(message)
                .foregroundStyle(.secondary)
        }
    }
}
