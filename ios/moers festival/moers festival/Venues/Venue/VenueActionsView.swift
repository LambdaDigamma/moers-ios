import UIKit

/// The row of action buttons below the title in a place card: one filled primary action followed by tinted ones.
final class VenueActionsView: UIView {
    struct Action {
        let title: String
        let symbol: String
        let handler: () -> Void
    }

    private let stackView = UIStackView()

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
            configuration.imagePadding = 6
            configuration.cornerStyle = .fixed
            configuration.background.cornerRadius = 16
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4)
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(font: .preferredFont(forTextStyle: .title3))
            configuration.titleLineBreakMode = .byTruncatingTail
            configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                var attributes = attributes
                attributes.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
                return attributes
            }
            let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in action.handler() })
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 53).isActive = true
            button.accessibilityIdentifier = "VenueAction-\(index)"
            stackView.addArrangedSubview(button)
        }
    }

    nonisolated deinit {}
}
