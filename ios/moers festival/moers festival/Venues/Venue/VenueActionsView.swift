import UIKit

/// The row of action buttons below the title in a place card: one filled primary action followed by tinted ones.
/// As in Apple Maps the buttons keep one compact size, however many there are.
final class VenueActionsView: UIView {
    struct Action {
        let title: String
        let symbol: String
        let handler: () -> Void
    }

    private let stackView = UIStackView()
    /// A place has at most this many actions; fewer leave the rest of the row empty.
    private let slots = 3

    override init(frame: CGRect) {
        super.init(frame: frame)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.spacing = 8
        addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with actions: [Action]) {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, action) in actions.enumerated() {
            var configuration: UIButton.Configuration = index == 0 ? .filled() : .tinted()
            configuration.title = action.title
            configuration.image = UIImage(systemName: action.symbol)
            configuration.imagePlacement = .top
            configuration.imagePadding = 3
            // The app's tint is black, which makes a filled button the heaviest thing on the card. This is the colour of the map's pins.
            configuration.baseBackgroundColor = index == 0 ? .systemPink : nil
            configuration.baseForegroundColor = index == 0 ? .white : .systemPink
            configuration.cornerStyle = .fixed
            configuration.background.cornerRadius = 16
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 4, bottom: 6, trailing: 4)
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(font: .preferredFont(forTextStyle: .body), scale: .medium)
            configuration.titleLineBreakMode = .byTruncatingTail
            configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                var attributes = attributes
                attributes.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
                return attributes
            }
            let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action.handler() })
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true
            button.accessibilityIdentifier = "VenueAction-\(index)"
            stackView.addArrangedSubview(button)
        }
        for _ in actions.count..<max(actions.count, slots) { stackView.addArrangedSubview(UIView()) }
    }

    nonisolated deinit {}
}
