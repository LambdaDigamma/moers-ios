import Obfuscation
import UIKit

extension UISheetPresentationController.Detent.Identifier {
    static let mapSearch = UISheetPresentationController.Detent.Identifier("mapSearch")
}

class TabSheetPresentationController: UISheetPresentationController {
    /// Height of the collapsed sheet. A place has no collapsed state; the sheet it covers keeps that.
    var compactHeight: (() -> CGFloat)? { didSet { updateDetents() } }

    /// Apple Maps at regular width: the sheet floats at the leading edge and opens downward from the top.
    ///
    /// Maps sets private UIKit properties for this. Their names are obfuscated and checked once,
    /// so a system without them reports `supportsDocking == false` and the map keeps its sidebar.
    var isDocked = false {
        didSet {
            guard isDocked != oldValue, Self.supportsDocking else { return }
            // Key-value coding reaches the underscored setters checked in `supportsDocking`.
            setValue(isDocked ? 1 : 0, forKey: #Obfuscate("horizontalAlignment"))
            setValue(!isDocked, forKey: #Obfuscate("wantsBottomAttached"))
            setValue(isDocked, forKey: #Obfuscate("wantsFloating"))
            setValue(1, forKey: #Obfuscate("detentDirectionWhenFloating"))
            updateDetents()
        }
    }

    static let supportsDocking: Bool = {
        guard #available(iOS 26, *) else { return false }
        return [
            #Obfuscate("_setHorizontalAlignment:"),
            #Obfuscate("_setWantsBottomAttached:"),
            #Obfuscate("_setWantsFloating:"),
            #Obfuscate("_setDetentDirectionWhenFloating:")
        ].allSatisfy { UISheetPresentationController.instancesRespond(to: NSSelectorFromString($0)) }
    }()

    override init(presentedViewController: UIViewController, presenting presentingViewController: UIViewController?) {
        super.init(presentedViewController: presentedViewController, presenting: presentingViewController)
        largestUndimmedDetentIdentifier = .large
        prefersGrabberVisible = true
        prefersScrollingExpandsWhenScrolledToEdge = true
        prefersEdgeAttachedInCompactHeight = true
        widthFollowsPreferredContentSizeWhenEdgeAttached = true
        updateDetents()
    }

    private func updateDetents() {
        let large = UISheetPresentationController.Detent.large()
        // Like Apple Maps: glass while the map stays visible, grouped background once the list fills the screen.
        if #available(iOS 27, *), !isDocked {
            large.backgroundEffect = UIColorEffect(color: .systemGroupedBackground)
        }
        // Like Apple Maps, a docked sheet is either collapsed or open, and keeps its detent when the width changes.
        let medium = isDocked ? Detent.custom(identifier: .medium) { $0.maximumDetentValue } : .medium()
        var detents = [medium, large]
        if let compactHeight {
            detents.insert(.custom(identifier: .mapSearch) { context in
                min(context.maximumDetentValue, compactHeight())
            }, at: 0)
        }
        self.detents = detents
    }

    // UIKit keeps the sheet in the map's presentation context and owns its container.
    override var shouldPresentInFullscreen: Bool { false }
    override var shouldRemovePresentersView: Bool { false }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
