//
//  ForcedUpdatePresentationTests.swift
//  Moers Unit Tests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import AppUpdateFeature
import SwiftUI
import UIKit
import XCTest
@testable import Moers

@MainActor
final class ForcedUpdatePresentationTests: XCTestCase {
    func testRequiredUpdateSheetCannotBeDismissedAndIsRemovedWhenCleared() async throws {
        let tabs = try XCTUnwrap(ApplicationCoordinator().rootViewController() as? AppTabBarController)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 375, height: 812))
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        await settle(tabs.view)

        tabs.updateForcedUpdateSheet(presentation(allowsDismissal: true))
        tabs.updateForcedUpdateSheet(presentation(allowsDismissal: false))
        await settle(tabs.view)

        let sheet = try XCTUnwrap(updateSheet(above: tabs))
        XCTAssertTrue(sheet.isModalInPresentation)

        tabs.updateForcedUpdateSheet(nil)
        await settle(tabs.view)

        XCTAssertNil(updateSheet(above: tabs))
    }

    private func updateSheet(above controller: UIViewController) -> UIHostingController<AppUpdateSheetView>? {
        var presented = controller.presentedViewController
        while let current = presented {
            if let sheet = current as? UIHostingController<AppUpdateSheetView> { return sheet }
            presented = current.presentedViewController
        }
        return nil
    }

    private func presentation(allowsDismissal: Bool) -> AppUpdatePresentation {
        AppUpdatePresentation(
            version: "99.0",
            storeURL: URL(string: "https://example.test/update")!,
            allowsDismissal: allowsDismissal
        )
    }

    private func settle(_ view: UIView) async {
        for _ in 0..<40 {
            view.setNeedsLayout()
            view.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }
}
