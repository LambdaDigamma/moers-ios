import UIKit

class TabSheetPresentationController: UISheetPresentationController {
    /// The search sheet lives in the map's presentation context. A place opens over it and uses the whole screen.
    var usesPresentationContext = true

    // UIKit keeps the sheet in the map's presentation context and owns its container.
    override var shouldPresentInFullscreen: Bool { !usesPresentationContext }
    override var shouldRemovePresentersView: Bool { false }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
