import UIKit

final class EventQuickFilterCell: UICollectionViewCell {
    private let button = UIButton()

    override init(frame: CGRect) {
        super.init(frame: frame)
        button.isUserInteractionEnabled = false
        button.isAccessibilityElement = false
        button.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(button)
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            button.topAnchor.constraint(equalTo: contentView.topAnchor),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with filter: EventQuickFilter, isSelected: Bool) {
        var config: UIButton.Configuration = isSelected ? .filled() : .gray()
        config.cornerStyle = .capsule
        config.baseForegroundColor = isSelected ? .systemBackground : .label
        if isSelected { config.baseBackgroundColor = .label }
        config.title = filter.title
        config.image = UIImage(systemName: filter.systemImageName)
        config.imagePadding = 6
        config.preferredSymbolConfigurationForImage = .init(textStyle: .subheadline)
        config.titleLineBreakMode = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
            ? .byWordWrapping : .byTruncatingTail
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var attributes = incoming
            attributes.font = UIFont.mmEventPreferredFont(forTextStyle: .subheadline, weight: .semibold)
            return attributes
        }
        button.configuration = config
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        accessibilityLabel = filter.title
        accessibilityIdentifier = "events.quickFilter.\(filter.id)"
        accessibilityTraits = isSelected ? [.button, .selected] : [.button]
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        button.isHighlighted = state.isHighlighted
    }

    nonisolated deinit {}
}

#Preview("Event filter", traits: .fixedLayout(width: 180, height: 44)) {
    let cell = EventQuickFilterCell()
    cell.configure(with: .withImages, isSelected: true)
    return cell
}

#Preview("Event filter · Accessibility", traits: .fixedLayout(width: 320, height: 160)) {
    let cell = EventQuickFilterCell()
    cell.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
    cell.configure(with: .withImages, isSelected: true)
    return cell
}
