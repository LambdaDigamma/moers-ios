import UIKit

/// The sheet host already stops at the side tab bar. Keep the search row inside the sheet margins.
final class MapSearchNavigationBar: UINavigationBar {
    override var safeAreaInsets: UIEdgeInsets {
        var insets = super.safeAreaInsets
        if #available(iOS 27.1, *), traitCollection.verticalBarEdge != .unspecified {
            insets.left = 0
            insets.right = 0
        }
        return insets
    }

    nonisolated deinit {}
}
