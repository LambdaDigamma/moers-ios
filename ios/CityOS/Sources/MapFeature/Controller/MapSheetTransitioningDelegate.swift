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
        configure(sheet, in: source)
        return sheet
    }

    func configure(_ sheet: UISheetPresentationController, in source: UIViewController) {
        let presented = sheet.presentedViewController
        let detail = (presented as? UINavigationController)?.viewControllers.first as? DetailViewController
        let large = UISheetPresentationController.Detent.large()
        if #available(iOS 27, *) {
            large.backgroundEffect = UIColorEffect(color: .systemGroupedBackground)
            if prefersLeadingEdge {
                sheet.preferredPlacement = .leading
                sheet.prefersPageSizing = false
                presented.preferredContentSize = CGSize(width: 400, height: source.view.bounds.height)
            } else {
                presented.preferredContentSize = .zero
            }
        }
        let compact = UISheetPresentationController.Detent.custom(identifier: MapSheetPresentationController.compactDetent) {
            [weak self, weak detail] context in
            let height = max(self?.compactHeight ?? 76, detail?.summaryHeight ?? 0)
            return min(height, context.maximumDetentValue)
        }
        // A half-height side sheet on a landscape phone can only fit the title and address.
        let short = prefersLeadingEdge && source.view.bounds.height < 500
        if showsActionsOnly {
            let actions = UISheetPresentationController.Detent.custom(identifier: MapSheetPresentationController.actionsDetent) { [weak detail] context in
                min(detail?.actionsHeight ?? 210, context.maximumDetentValue)
            }
            // A camera has no information sections below its two actions.
            sheet.detents = [compact, actions]
        } else {
            let medium = presented.modalPresentationStyle == .formSheet ? verticalBarDetent(in: source) : .medium()
            sheet.detents = short ? [compact, large] : [compact, medium, large]
        }
        sheet.selectedDetentIdentifier = short && selectedDetentIdentifier == .medium ? .large : selectedDetentIdentifier
        sheet.largestUndimmedDetentIdentifier = sheet.detents.last?.identifier
        sheet.prefersGrabberVisible = true
        sheet.prefersEdgeAttachedInCompactHeight = true
        sheet.widthFollowsPreferredContentSizeWhenEdgeAttached = true
        sheet.delegate = sheetDelegate
    }

    // On the outer Duo display Maps leaves the upper 55% of the window for the map.
    // UIKit adds the lower safe area to a custom detent when it attaches the sheet.
    private func verticalBarDetent(in source: UIViewController) -> UISheetPresentationController.Detent {
        .custom(identifier: .medium) { [weak source] context in
            guard let window = source?.viewIfLoaded?.window else {
                return UISheetPresentationController.Detent.medium().resolvedValue(in: context)
            }
            return min(floor(window.bounds.height * 0.45) - window.safeAreaInsets.bottom, context.maximumDetentValue)
        }
    }

    nonisolated deinit {}
}
