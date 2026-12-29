import UIKit

/// The map and its sheets are siblings of the tab bar. Tabs remain interactive above the sheet.
final class MapSheetHostController: UIViewController {
    let transition = MapSheetTransitioningDelegate()
    var panel: UINavigationController?
    private let area = MapSheetPassthroughView()
    private var bottom: NSLayoutConstraint?

    // Hide the entire presentation context, including UIKit's grabber and accessibility controls.
    var isCovered: Bool {
        get { area.isHidden }
        set { area.isHidden = newValue }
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
        guard let sheet, sheet.selectedDetentIdentifier != detent else { return }
        if animated {
            sheet.animateChanges { sheet.selectedDetentIdentifier = detent }
        } else {
            sheet.selectedDetentIdentifier = detent
        }
    }

    func updateBottomEdge(underTabs: Bool) {
        guard let parent, let bottom else { return }
        let inset = underTabs ? parent.view.safeAreaInsets.bottom : 0
        if bottom.constant != inset { bottom.constant = inset }
    }

    func presentPanel(_ panel: UINavigationController, animated: Bool, completion: @escaping () -> Void) {
        panel.modalPresentationStyle = .custom
        panel.transitioningDelegate = transition
        present(panel, animated: animated, completion: completion)
    }

    override func loadView() {
        view = MapSheetPassthroughView()
        definesPresentationContext = true
    }

    func install(in parent: UIViewController) {
        // UIKit inserts the presentation container beside the presenting controller's view.
        area.translatesAutoresizingMaskIntoConstraints = false
        parent.view.addSubview(area)
        let safeArea = parent.view.safeAreaLayoutGuide
        let bottom = area.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        self.bottom = bottom
        NSLayoutConstraint.activate([
            area.topAnchor.constraint(equalTo: parent.view.topAnchor),
            area.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            area.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            bottom
        ])

        parent.addChild(self)
        view.frame = area.bounds
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        area.addSubview(view)
        didMove(toParent: parent)
    }

    nonisolated deinit {}
}
