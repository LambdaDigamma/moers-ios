//
//  TabSheetTransitioningDelegate.swift
//  moers festival
//
//  Created by Lennart Fischer on 20.03.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import UIKit

class TabSheetTransitioningDelegate: NSObject, UIViewControllerTransitioningDelegate {

    weak var sheetDelegate: UISheetPresentationControllerDelegate?
    var selectedDetentIdentifier: UISheetPresentationController.Detent.Identifier = .mapSearch
    /// A place has no collapsed state; the sheet it covers keeps that.
    var compactHeight: (() -> CGFloat)?
    var isDocked = false

    func presentationController(
        forPresented presented: UIViewController,
        presenting: UIViewController?,
        source: UIViewController
    ) -> UIPresentationController? {

        let sheet = TabSheetPresentationController(
            presentedViewController: presented,
            presenting: presenting
        )

        sheet.compactHeight = compactHeight
        sheet.isDocked = isDocked
        if sheet.detents.contains(where: { $0.identifier == selectedDetentIdentifier }) {
            sheet.selectedDetentIdentifier = selectedDetentIdentifier
        }
        sheet.delegate = sheetDelegate

        return sheet
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
