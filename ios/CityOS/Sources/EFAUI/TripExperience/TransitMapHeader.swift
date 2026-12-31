import UIKit

/// The area above the first row belongs to the collection view's top inset.
/// The map follows its lower edge as it scrolls and stretches on overscroll.
final class TransitMapHeader: UIButton {
    private let map = TransitRouteMapView()
    private let expand = UIButton()

    init(content: TransitMapContent, in controller: UICollectionViewController) {
        super.init(frame: .zero)
        isAccessibilityElement = true
        accessibilityIdentifier = "transit.map"
        accessibilityLabel = String(localized: "Open route map", bundle: .module)
        accessibilityTraits = .button
        map.isUserInteractionEnabled = false
        map.accessibilityElementsHidden = true
        map.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(map)
        map.display(content, interactive: false)

        var configuration: UIButton.Configuration
        if #available(iOS 26, *) {
            configuration = .glass()
        } else {
            configuration = .filled()
            configuration.baseBackgroundColor = .secondarySystemGroupedBackground
        }
        configuration.image = UIImage(systemName: "arrow.up.left.and.arrow.down.right")
        configuration.preferredSymbolConfigurationForImage = .init(textStyle: .body, scale: .medium)
        configuration.cornerStyle = .capsule
        configuration.baseForegroundColor = .label
        configuration.contentInsets = .zero
        expand.configuration = configuration
        // Both the preview and the glass control open the same map. VoiceOver gets one target.
        expand.isAccessibilityElement = false
        expand.addAction(UIAction { [weak self] _ in self?.sendActions(for: .primaryActionTriggered) }, for: .primaryActionTriggered)
        expand.translatesAutoresizingMaskIntoConstraints = false
        addSubview(expand)
        NSLayoutConstraint.activate([
            expand.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
            expand.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -14),
            expand.widthAnchor.constraint(equalToConstant: 44),
            expand.heightAnchor.constraint(equalTo: expand.widthAnchor)
        ])

        addAction(UIAction { [weak controller, weak self] _ in
            let detail = TransitMapViewController(content: content)
            if #available(iOS 18, *), !UIAccessibility.isReduceMotionEnabled {
                detail.preferredTransition = .zoom { [weak self] _ in self }
            }
            controller?.navigationController?.pushViewController(detail, animated: true)
        }, for: .primaryActionTriggered)
        controller.navigationItem.title = nil
        let collection = controller.collectionView!
        collection.alwaysBounceVertical = true
        collection.addSubview(self)
        resize(in: collection)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isHighlighted: Bool {
        didSet { expand.isHighlighted = isHighlighted }
    }

    func resize(in scroll: UIScrollView) {
        let inset = max(148, min(248, (scroll.bounds.height * 0.26).rounded()))
        if scroll.contentInset.top != inset {
            let atTop = scroll.contentOffset.y <= -scroll.adjustedContentInset.top + 1
            scroll.contentInset.top = inset
            if atTop { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
        }
        map.setPreviewFrame(height: scroll.adjustedContentInset.top,
                            coveredTop: max(0, scroll.adjustedContentInset.top - scroll.contentInset.top))
        follow(scroll)
    }

    func follow(_ scroll: UIScrollView) {
        let height = max(scroll.adjustedContentInset.top, -scroll.contentOffset.y)
        frame = CGRect(x: scroll.bounds.minX, y: -height, width: scroll.bounds.width, height: height)
    }

    nonisolated deinit {}
}
