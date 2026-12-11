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

/// Presents the update sheet sized to its content, with the status bar hidden while it is shown. Keeps the
/// sheet's bar horizontal where the system would move it to a side edge, so the content can use the full width.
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
        update(with: rootView)

        modalPresentationStyle = .formSheet
        // A sheet leaves the status bar to its presenter unless it takes it over.
        modalPresentationCapturesStatusBarAppearance = true
        sheetPresentationController?.detents = [
            .custom { [weak self] context in
                min(self?.contentHeight ?? context.maximumDetentValue, context.maximumDetentValue)
            }
        ]
    }

    /// Shows `sheetView` in place of the current one. Use this rather than setting `rootView`, which would
    /// stop the sheet from following the height of its content.
    func update(with sheetView: AppUpdateSheetView) {
        var sizedView = sheetView
        sizedView.onContentHeightChange = { [weak self] height in self?.contentHeight = height }
        rootView = sizedView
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

    override var prefersStatusBarHidden: Bool { true }

    // The hosting controller hands this decision to its SwiftUI content otherwise, which ignores
    // `prefersStatusBarHidden` above.
    override var childForStatusBarHidden: UIViewController? { nil }

    @available(iOS 27.1, *)
    override var preferredVerticalBarBehavior: UIVerticalBarBehavior { .disabled }
}
#endif
