import UIKit

/// Make the entire row the menu button, including the label and the current value.
final class TripChoiceCell: UICollectionViewListCell {
    private let button = UIButton(configuration: .plain())
    private let content = UIListContentView(configuration: .valueCell())

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = false
        button.showsMenuAsPrimaryAction = true
        button.contentHorizontalAlignment = .trailing
        button.configuration?.indicator = .popup
        button.configuration?.baseForegroundColor = .secondaryLabel
        button.configuration?.contentInsets = .init(top: 0, leading: 0, bottom: 0, trailing: 20)
        content.isUserInteractionEnabled = false
        content.accessibilityElementsHidden = true
        button.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(button)
        content.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(content)
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            button.topAnchor.constraint(equalTo: contentView.topAnchor),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -24),
            content.topAnchor.constraint(equalTo: button.topAnchor),
            content.bottomAnchor.constraint(equalTo: button.bottomAnchor),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 52)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(title: String, value: String, identifier: String, menu: UIMenu) {
        var config = UIListContentConfiguration.valueCell()
        config.text = title
        config.secondaryText = value
        config.textProperties.numberOfLines = 0
        config.secondaryTextProperties.numberOfLines = 0
        config.directionalLayoutMargins = .init(top: 12, leading: 20, bottom: 12, trailing: 18)
        content.configuration = config
        button.accessibilityIdentifier = identifier
        button.accessibilityLabel = title
        button.accessibilityValue = value
        button.menu = menu
    }

    nonisolated deinit {}
}

#Preview("Transfers") {
    let choice = TripChoiceCell()
    choice.apply(title: "Transfers", value: "Direct", identifier: "transfers", menu: UIMenu(children: [UIAction(title: "Any") { _ in }]))
    return choice
}
