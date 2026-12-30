import UIKit

/// A two-line title for the bar, or a wrapping title in the expanded place card.
final class MapPlaceTitleView: UIStackView {
    private let nameLabel = UILabel()
    private let categoryLabel = UILabel()
    private var actionsExpanded: Bool?

    init(multiline: Bool) {
        super.init(frame: .zero)
        axis = .vertical
        spacing = 2
        for label in [nameLabel, categoryLabel] {
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = multiline ? 0 : 1
            label.textAlignment = .center
            addArrangedSubview(label)
        }
        nameLabel.accessibilityTraits.insert(.header)
        nameLabel.textColor = .label
        categoryLabel.textColor = .secondaryLabel
        categoryLabel.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13, weight: .medium))
        setLarge(false)
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setLarge(_ large: Bool) {
        let font = UIFont.systemFont(ofSize: large ? 28 : 20, weight: .bold)
        nameLabel.font = UIFontMetrics(forTextStyle: large ? .title1 : .title3).scaledFont(for: font)
    }

    func configure(title: String, subtitle: String) {
        nameLabel.text = title
        categoryLabel.text = subtitle
        categoryLabel.isHidden = subtitle.isEmpty
        invalidateIntrinsicContentSize()
    }

    // Both camera detents can be small enough for UIKit to describe them as collapsed.
    func setCameraActionsExpanded(_ expanded: Bool?, toggle: @escaping () -> Bool) {
        guard actionsExpanded != expanded else { return }
        actionsExpanded = expanded
        if #available(iOS 18, *) {
            nameLabel.accessibilityExpandedStatus = expanded.map { $0 ? .expanded : .collapsed } ?? .unsupported
        }
        guard let expanded else {
            nameLabel.accessibilityCustomActions = nil
            return
        }
        let name = expanded ? String(localized: "Hide actions", bundle: .module) : String(localized: "Show actions", bundle: .module)
        nameLabel.accessibilityCustomActions = [UIAccessibilityCustomAction(name: name) { _ in toggle() }]
    }

    override var intrinsicContentSize: CGSize {
        guard nameLabel.numberOfLines == 1 else { return super.intrinsicContentSize }
        let name = nameLabel.intrinsicContentSize
        guard !categoryLabel.isHidden else { return name }
        let category = categoryLabel.intrinsicContentSize
        return CGSize(width: max(name.width, category.width), height: name.height + spacing + category.height)
    }

    nonisolated deinit {}
}

#Preview("Map title", traits: .fixedLayout(width: 230, height: 44)) {
    let title = MapPlaceTitleView(multiline: false)
    title.configure(title: "Kastell", subtitle: "360°-Kamera")
    return title
}
