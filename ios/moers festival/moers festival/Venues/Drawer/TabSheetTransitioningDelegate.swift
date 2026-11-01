//
//  TabSheetTransitioningDelegate.swift
//  moers festival
//
//  Created by Lennart Fischer on 20.03.26.
//  Copyright © 2026 Code for Niederrhein. All rights reserved.
//

import UIKit

extension UISheetPresentationController.Detent.Identifier {
    static let mapSearch = UISheetPresentationController.Detent.Identifier("mapSearch")
}

class TabSheetTransitioningDelegate: NSObject, UIViewControllerTransitioningDelegate {
    
    weak var sheetDelegate: UISheetPresentationControllerDelegate?
    var selectedDetentIdentifier: UISheetPresentationController.Detent.Identifier = .mapSearch
    var compactHeight: (() -> CGFloat)?
    /// A place has no collapsed state; the sheet it covers keeps that.
    var includesCompactDetent = true
    var usesPresentationContext = true
    
    func presentationController(
        forPresented presented: UIViewController,
        presenting: UIViewController?,
        source: UIViewController
    ) -> UIPresentationController? {
        
        let sheet = TabSheetPresentationController(
            presentedViewController: presented,
            presenting: presenting
        )
        
        sheet.usesPresentationContext = usesPresentationContext
        // Like Apple Maps: glass while the map stays visible, grouped background once the list fills the screen.
        let large = UISheetPresentationController.Detent.large()
        if #available(iOS 27, *) {
            large.backgroundEffect = UIColorEffect(color: .systemGroupedBackground)
        }
        let compact = UISheetPresentationController.Detent.custom(identifier: .mapSearch) { [weak self] context in
            min(context.maximumDetentValue, self?.compactHeight?() ?? 180)
        }
        sheet.detents = includesCompactDetent ? [compact, .medium(), large] : [.medium(), large]
        sheet.selectedDetentIdentifier = selectedDetentIdentifier
        sheet.largestUndimmedDetentIdentifier = .large
        sheet.prefersGrabberVisible = true
        sheet.prefersScrollingExpandsWhenScrolledToEdge = true
        sheet.prefersEdgeAttachedInCompactHeight = true
        sheet.widthFollowsPreferredContentSizeWhenEdgeAttached = true

        if let sheetDelegate {
            sheet.delegate = sheetDelegate
        }
        
        return sheet
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
