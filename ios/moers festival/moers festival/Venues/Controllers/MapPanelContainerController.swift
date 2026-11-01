import UIKit

/// UIKit owns the sidebar, column sizes, separators, and transitions.
final class MapPanelContainerController: UISplitViewController {
    var onBaseStateChange: ((MapPanelState) -> Void)?
    var onDetailClose: (() -> Void)?
    private(set) var baseState: MapPanelState = .expanded
    private var browseNavigation: UINavigationController?
    private let mapController = UIViewController()
    private var didShowInitialSidebar = false

    var mapContentView: UIView { mapController.view }

    init() {
        super.init(style: .doubleColumn)
        preferredSplitBehavior = .overlay
        preferredDisplayMode = .oneOverSecondary
        setViewController(UINavigationController(rootViewController: mapController), for: .secondary)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !didShowInitialSidebar {
            didShowInitialSidebar = true
            show(.primary)
        }
    }

    func installBasePanel(with controller: UINavigationController) {
        browseNavigation = controller
        setViewController(controller, for: .primary)
    }

    func setBasePanelState(_ state: MapPanelState, animated: Bool) {
        baseState = state
        if state == .peek { hide(.primary) } else { show(.primary) }
        onBaseStateChange?(state)
    }

    func showDetailPanel(with controller: UIViewController, animated: Bool) {
        setViewController(controller, for: .primary)
        show(.primary)
    }

    func dismissDetailPanel() {
        guard let browseNavigation else { return }
        setViewController(browseNavigation, for: .primary)
        show(.primary)
        onDetailClose?()
    }

    func releasePanels() {
        setViewController(nil, for: .primary)
        browseNavigation = nil
    }

    nonisolated deinit {}
}
