import Events
import UIKit

final class EventSpotlightCell: UICollectionViewCell {
    private let imageView = EventAsyncImageView()
    private let summary = EventSummaryView(spotlight: true)

    override init(frame: CGRect) {
        super.init(frame: frame)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 18
        imageView.layer.cornerCurve = .continuous
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let stack = UIStackView(arrangedSubviews: [imageView, summary])
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        let aspect = imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor, multiplier: 9.0 / 16)
        aspect.priority = .defaultHigh
        NSLayoutConstraint.activate([
            aspect,
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
        ])

        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: EventSpotlightCell, _) in
            cell.updateImageVisibility()
        }
        updateImageVisibility()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.layer.borderWidth = 1 / max(1, traitCollection.displayScale)
        imageView.layer.borderColor = UIColor.separator.resolvedColor(with: traitCollection).cgColor
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageView.cancelImageLoad()
        imageView.image = nil
    }

    func configure(with event: Event, calendar: Calendar = .autoupdatingCurrent) {
        imageView.setImage(url: event.image)
        summary.configure(event, in: self, calendar: calendar)
    }

    private func updateImageVisibility() {
        imageView.isHidden = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    }

    override func preferredLayoutAttributesFitting(_ layoutAttributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        let attributes = super.preferredLayoutAttributesFitting(layoutAttributes)
        attributes.size.height = summary.fittingHeight(in: contentView, width: layoutAttributes.size.width)
        return attributes
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        contentView.alpha = state.isHighlighted ? 0.65 : 1
    }

    nonisolated deinit {}
}

#Preview("Event spotlight", traits: .fixedLayout(width: 350, height: 300)) {
    let cell = EventSpotlightCell()
    cell.configure(with: Event(id: 1, name: "Museum tour: art and local history", startDate: Date(), category: "Exhibition"))
    return cell
}

#Preview("Event spotlight · Accessibility", traits: .fixedLayout(width: 350, height: 650)) {
    let cell = EventSpotlightCell()
    cell.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
    cell.configure(with: Event(id: 1, name: "Museum tour: art and local history", startDate: Date(), category: "Exhibition"))
    return cell
}
