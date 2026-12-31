import UIKit

final class TransitBoardHeaderCell: UICollectionViewListCell {
    private let title = UILabel.transit(.title3)
    private let add = UIButton(configuration: .plain())
    private var onAdd: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundConfiguration = .clear()
        isAccessibilityElement = false
        title.font = UIFontMetrics(forTextStyle: .title3).scaledFont(for: .systemFont(ofSize: 20, weight: .bold))
        title.accessibilityTraits.insert(.header)
        add.configuration?.image = UIImage(systemName: "plus.circle")
        add.configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .title3)
        add.maximumContentSizeCategory = .extraExtraExtraLarge
        add.configuration?.baseForegroundColor = .label
        add.configuration?.contentInsets = .zero
        add.contentHorizontalAlignment = .trailing
        add.accessibilityLabel = String(localized: "Add stop", bundle: .module)
        add.accessibilityIdentifier = "transit.board.add"
        add.addAction(UIAction { [weak self] _ in self?.onAdd?() }, for: .primaryActionTriggered)
        let heading = UIStackView.transit([title, add], axis: .horizontal, spacing: 8)
        heading.alignment = .center
        let addWidth = add.widthAnchor.constraint(equalToConstant: 44)
        addWidth.priority = .init(999)
        addWidth.isActive = true
        heading.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        add.heightAnchor.constraint(equalTo: heading.heightAnchor).isActive = true
        contentView.directionalLayoutMargins = .init(top: 0, leading: 8, bottom: 0, trailing: 8)
        contentView.pinTransitContent(heading, to: contentView.layoutMarginsGuide)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(title: String, onAdd: (() -> Void)? = nil) {
        self.title.text = title
        self.onAdd = onAdd
        add.isHidden = onAdd == nil
    }

    nonisolated deinit {}
}

#Preview("Departure section", traits: .fixedLayout(width: 350, height: 44)) {
    let header = TransitBoardHeaderCell()
    header.apply(title: String(localized: "Departures", bundle: .module)) {}
    return header
}
