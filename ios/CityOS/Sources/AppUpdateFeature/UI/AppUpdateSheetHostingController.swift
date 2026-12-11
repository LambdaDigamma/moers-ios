//
//  AppUpdateSheetHostingController.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

#if os(iOS)
import SwiftUI
import UIKit

/// Keeps the sheet's bar horizontal where the system would move it to a side edge, so the sheet's
/// content can use the full width.
final class AppUpdateSheetHostingController: UIHostingController<AppUpdateSheetView> {
    /// The height the sheet's content asks for; the sheet is as tall as that, up to the full height.
    private var contentHeight: CGFloat = 340 {
        didSet {
            guard contentHeight != oldValue, let sheet = sheetPresentationController else { return }
            sheet.animateChanges { sheet.invalidateDetents() }
        }
    }

    override init(rootView: AppUpdateSheetView) {
        super.init(rootView: rootView)

        var sizedView = rootView
        sizedView.onContentHeightChange = { [weak self] height in self?.contentHeight = height }
        self.rootView = sizedView

        modalPresentationStyle = .formSheet
        sheetPresentationController?.detents = [
            .custom { [weak self] context in
                min(self?.contentHeight ?? context.maximumDetentValue, context.maximumDetentValue)
            }
        ]
    }

    @available(*, unavailable)
    @MainActor required dynamic init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // A partial-height sheet is translucent glass by default; this one reads better solid.
        view.backgroundColor = .systemBackground
    }

    @available(iOS 27.1, *)
    override var preferredVerticalBarBehavior: UIVerticalBarBehavior { .disabled }
}
#endif
