//
//  EnvironmentValues+AccentLabelColor.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {
    /// A legible label colour on the accent colour: black on a light one (festival yellow), white on a
    /// dark one (city blue).
    var accentLabelColor: Color {
        let accent = Color.accentColor.resolve(in: self)
        let luminance = 0.2126 * accent.linearRed + 0.7152 * accent.linearGreen + 0.0722 * accent.linearBlue
        return luminance > 0.35 ? .black : .white
    }
}
