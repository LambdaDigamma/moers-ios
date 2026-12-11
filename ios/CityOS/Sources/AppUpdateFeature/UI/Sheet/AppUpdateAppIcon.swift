//
//  AppUpdateAppIcon.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import SwiftUI

/// The app's icon, or a download symbol where the app has none to show.
struct AppUpdateAppIcon: View {
    var body: some View {
        if let image = Self.image {
            image
                .resizable()
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .strokeBorder(.primary.opacity(0.1), lineWidth: 0.5)
                }
                .accessibilityHidden(true)
        } else {
            Image(systemName: "arrow.down.circle.fill")
                .font(.system(size: 84))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
        }
    }

    /// An `AppUpdateIcon` image in the app's asset catalog, rendered large enough to stay sharp here.
    /// Without one, the home screen icon file is used, which is smaller and looks soft.
    private static let image: Image? = {
        #if os(iOS)
        if let icon = UIImage(named: "AppUpdateIcon") { return Image(uiImage: icon) }

        guard
            let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
            let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
            let name = (primary["CFBundleIconFiles"] as? [String])?.last,
            let icon = UIImage(named: name)
        else { return nil }
        return Image(uiImage: icon)
        #else
        return nil
        #endif
    }()
}
