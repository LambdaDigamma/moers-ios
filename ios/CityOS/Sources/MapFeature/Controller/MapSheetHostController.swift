import UIKit

/// Hosts a local sheet under the tabs or a system sheet with its own vertical bar.
final class MapSheetHostController: UIViewController {
    let transition = MapSheetTransitioningDelegate()
    var panel: UINavigationController?
    private weak var activePanel: UINavigationController?
    private let area = MapSheetPassthroughView()

    // Hide the entire presentation context, including UIKit's grabber and accessibility controls.
    var isCovered: Bool {
        get { area.isHidden }
        set { area.isHidden = newValue }
    }

    // A standard sheet can be presented by the tab controller. Track only this host's panel.
    var presentedPanel: UINavigationController? {
        guard let activePanel, activePanel.presentingViewController != nil else { return nil }
        return activePanel
    }

    var sheet: UISheetPresentationController? {
        guard let panel, panel.presentingViewController != nil else { return nil }
        return panel.presentationController as? UISheetPresentationController
    }

    var compactTitleHeight: CGFloat? {
        guard let panel, let title = panel.topViewController?.navigationItem.titleView,
              title.window != nil, !title.bounds.isEmpty else { return nil }
        return title.convert(title.bounds, to: panel.view).midY * 2
    }

    func setDetent(_ detent: UISheetPresentationController.Detent.Identifier, animated: Bool) {
        transition.selectedDetentIdentifier = detent
        guard let sheet, sheet.selectedDetentIdentifier != detent else { return }
        if animated {
            sheet.animateChanges { sheet.selectedDetentIdentifier = detent }
        } else {
            sheet.selectedDetentIdentifier = detent
        }
    }

    func presentPanel(_ panel: UINavigationController, systemSheet: Bool, animated: Bool, completion: @escaping () -> Void) {
        activePanel = panel
        if systemSheet {
            // With a standard sheet UIKit anchors the vertical bar to the card as it moves.
            panel.modalPresentationStyle = .formSheet
            panel.transitioningDelegate = nil
            if let sheet = panel.sheetPresentationController { transition.configure(sheet, in: self) }
            (tabBarController ?? self).present(panel, animated: animated, completion: completion)
        } else {
            panel.modalPresentationStyle = .custom
            panel.transitioningDelegate = transition
            present(panel, animated: animated, completion: completion)
        }
    }

    override func loadView() {
        view = MapSheetPassthroughView()
        definesPresentationContext = true
    }

    func install(in parent: UIViewController) {
        // UIKit inserts the presentation container beside the presenting controller's view.
        area.translatesAutoresizingMaskIntoConstraints = false
        parent.view.addSubview(area)
        // Give UIKit the whole phone screen. The sheet supplies its own margins and content insets.
        let phone = parent.traitCollection.userInterfaceIdiom == .phone
        let safeArea = parent.view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            area.topAnchor.constraint(equalTo: parent.view.topAnchor),
            area.leadingAnchor.constraint(equalTo: phone ? parent.view.leadingAnchor : safeArea.leadingAnchor),
            area.trailingAnchor.constraint(equalTo: phone ? parent.view.trailingAnchor : safeArea.trailingAnchor),
            area.bottomAnchor.constraint(equalTo: phone ? parent.view.bottomAnchor : safeArea.bottomAnchor)
        ])

        parent.addChild(self)
        view.frame = area.bounds
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        area.addSubview(view)
        didMove(toParent: parent)
    }

    nonisolated deinit {}
}
