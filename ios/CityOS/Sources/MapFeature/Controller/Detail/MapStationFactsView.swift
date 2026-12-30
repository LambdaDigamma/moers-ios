import UIKit

/// The two facts available for a station. Keep each label and its value together for VoiceOver.
final class MapStationFactsView: UIStackView {
    init(fuel: String, price: Double?, isOpen: Bool) {
        super.init(frame: .zero)
        spacing = 12
        let value = price?.formatted(.currency(code: "EUR")) ?? String(localized: "n/a", bundle: .module)
        let status = isOpen ? String(localized: "open", bundle: .module) : String(localized: "closed", bundle: .module)
        addArrangedSubview(fact(fuel, value: value))
        addArrangedSubview(fact(String(localized: "Opening hours", bundle: .module),
                                value: status.localizedCapitalized, color: isOpen ? .label : .systemRed))
        updateLayout()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: MapStationFactsView, _) in
            view.updateLayout()
        }
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateLayout() {
        let vertical = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        axis = vertical ? .vertical : .horizontal
        distribution = vertical ? .fill : .fillEqually
        alignment = vertical ? .fill : .top
    }

    private func fact(_ title: String, value: String, color: UIColor = .label) -> UIView {
        let caption = UILabel()
        caption.text = title
        caption.font = .preferredFont(forTextStyle: .footnote)
        caption.textColor = .secondaryLabel
        let detail = UILabel()
        detail.text = value
        detail.font = .preferredFont(forTextStyle: .headline)
        detail.textColor = color
        for label in [caption, detail] {
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
        let column = UIStackView(arrangedSubviews: [caption, detail])
        column.axis = .vertical
        column.spacing = 2
        column.isAccessibilityElement = true
        column.accessibilityLabel = title
        column.accessibilityValue = value
        column.accessibilityTraits = .staticText
        return column
    }

    nonisolated deinit {}
}

#Preview("Station", traits: .fixedLayout(width: 358, height: 48)) {
    MapStationFactsView(fuel: "Diesel", price: 2.05, isOpen: true)
}
