import UIKit

/// Let taps and pans outside the sheet reach MapKit.
final class MapSheetPassthroughView: UIView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return hit === self ? nil : hit
    }

    nonisolated deinit {}
}
