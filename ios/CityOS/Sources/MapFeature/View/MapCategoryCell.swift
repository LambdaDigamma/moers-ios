import UIKit

final class MapCategoryCell: UICollectionViewCell {
    private let button = UIButton()

    override init(frame: CGRect) {
        super.init(frame: frame)
        // The collection view owns selection, including keyboard and VoiceOver activation.
        button.isUserInteractionEnabled = false
        button.isAccessibilityElement = false
        button.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(button)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: contentView.topAnchor),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            button.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(category: String, symbol: String) {
        var configuration: UIButton.Configuration
        if #available(iOS 26, *) {
            configuration = .glass()
        } else {
            configuration = .gray()
        }
        configuration.title = category
        configuration.image = UIImage(systemName: symbol)
        configuration.imagePadding = 8
        configuration.cornerStyle = .capsule
        configuration.baseForegroundColor = .label
        configuration.contentInsets = .init(top: 10, leading: 15, bottom: 10, trailing: 15)
        configuration.titleLineBreakMode = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
            ? .byWordWrapping : .byTruncatingTail
        button.configuration = configuration
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        accessibilityLabel = category
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        button.isHighlighted = state.isHighlighted
    }

    nonisolated deinit {}
}

#Preview("Map category", traits: .fixedLayout(width: 170, height: 48)) {
    let cell = MapCategoryCell()
    cell.configure(category: "360° Camera", symbol: "camera.fill")
    return cell
}
