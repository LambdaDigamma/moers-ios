//
//  ShortcutsViewController.swift
//  Moers
//
//  Created by Lennart Fischer on 04.01.19.
//  Copyright © 2019 Lennart Fischer. All rights reserved.
//

import SwiftUI
import UIKit

final class ShortcutsViewController: UIHostingController<ShortcutsScreen> {
    init(showSettings: @escaping () -> Void) {
        super.init(rootView: ShortcutsScreen(showSettings: showSettings))
        title = String(localized: "Siri & Shortcuts")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    nonisolated deinit {}
}

#Preview {
    UINavigationController(rootViewController: ShortcutsViewController(showSettings: {}))
}
