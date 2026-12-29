import UIKit

final class MapSheetTransitioningDelegate: NSObject, UIViewControllerTransitioningDelegate {
    weak var sheetDelegate: UISheetPresentationControllerDelegate?
    var selectedDetentIdentifier = MapSheetPresentationController.compactDetent
    var compactHeight: CGFloat = 76
    var prefersLeadingEdge = false
    var showsActionsOnly = false

    func presentationController(
        forPresented presented: UIViewController,
        presenting: UIViewController?,
        source: UIViewController
    ) -> UIPresentationController? {
        let sheet = MapSheetPresentationController(presentedViewController: presented, presenting: presenting)
        let large = UISheetPresentationController.Detent.large()
        if #available(iOS 27, *) {
            large.backgroundEffect = UIColorEffect(color: .systemGroupedBackground)
            if prefersLeadingEdge {
                sheet.preferredPlacement = .leading
                sheet.prefersPageSizing = false
                presented.preferredContentSize = CGSize(width: 400, height: presenting?.view.bounds.height ?? 0)
            } else {
                presented.preferredContentSize = .zero
            }
        }
        let compact = UISheetPresentationController.Detent.custom(identifier: MapSheetPresentationController.compactDetent) {
            [weak self, weak sheet] context in
            min(sheet?.summaryHeight ?? self?.compactHeight ?? 76, context.maximumDetentValue)
        }
        // A half-height side sheet on a landscape phone can only fit the title and address.
        let short = prefersLeadingEdge && source.view.bounds.height < 500
        if showsActionsOnly {
            let actions = UISheetPresentationController.Detent.custom(identifier: MapSheetPresentationController.actionsDetent) { [weak sheet] context in
                min(sheet?.actionsHeight ?? 210, context.maximumDetentValue)
            }
            // A camera has no information sections below its two actions.
            sheet.detents = [compact, actions]
        } else {
            sheet.detents = short ? [compact, large] : [compact, .medium(), large]
        }
        sheet.selectedDetentIdentifier = short && selectedDetentIdentifier == .medium ? .large : selectedDetentIdentifier
        sheet.largestUndimmedDetentIdentifier = sheet.detents.last?.identifier
        sheet.prefersGrabberVisible = true
        sheet.prefersEdgeAttachedInCompactHeight = true
        sheet.widthFollowsPreferredContentSizeWhenEdgeAttached = true
        sheet.delegate = sheetDelegate
        return sheet
    }

    nonisolated deinit {}
}
