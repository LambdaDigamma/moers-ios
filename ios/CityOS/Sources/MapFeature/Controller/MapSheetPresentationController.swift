import UIKit

/// UIKit owns the sheet geometry and gestures within the Map tab's presentation context.
final class MapSheetPresentationController: UISheetPresentationController {
    static let compactDetent = UISheetPresentationController.Detent.Identifier("MapCompact")
    static let actionsDetent = UISheetPresentationController.Detent.Identifier("MapActions")

    // Start with a phone-sized row. Once laid out, the card knows the bar height and text size.
    private(set) var actionsHeight: CGFloat = 210

    private(set) var summaryHeight: CGFloat?

    func fitPlaceContent(to height: CGFloat) {
        switch selectedDetentIdentifier {
        case Self.actionsDetent:
            guard actionsHeight != ceil(height) else { return }
            actionsHeight = ceil(height)
        case Self.compactDetent:
            let height = max(104, ceil(height))
            guard summaryHeight != height else { return }
            summaryHeight = height
        default:
            return
        }
        invalidateDetents()
    }

    override var shouldPresentInFullscreen: Bool { false }
    override var shouldRemovePresentersView: Bool { false }

    nonisolated deinit {}
}
