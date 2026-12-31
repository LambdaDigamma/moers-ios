import EFAAPI
import UIKit

final class TripEndpointsView: UIView {
    private let origin = UIButton(configuration: .plain())
    private let destination = UIButton(configuration: .plain())
    private let swap = UIButton(configuration: .gray())
    var select: ((TransitLocationSearchMode) -> Void)?
    var onSwap: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        let line = UIView()
        line.backgroundColor = .separator
        line.heightAnchor.constraint(equalToConstant: 1 / max(1, traitCollection.displayScale)).isActive = true
        let divider = UIView()
        divider.directionalLayoutMargins = .init(top: 0, leading: 36, bottom: 0, trailing: 0)
        divider.pinTransitContent(line, to: divider.layoutMarginsGuide)
        let waypoints = UIStackView.transit([origin, divider, destination], spacing: 0)
        let endpoints = UIStackView.transit([waypoints, swap], axis: .horizontal, spacing: 10)
        endpoints.alignment = .center

        directionalLayoutMargins = .zero
        pinTransitContent(endpoints, to: layoutMarginsGuide)
        configureWaypoints()
        accessibilityElements = [origin, destination, swap]
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func configureWaypoints() {
        let symbol = UIImage.SymbolConfiguration(textStyle: .title3, scale: .medium)
        origin.configuration?.image = UIImage(systemName: "a.circle.fill", withConfiguration: symbol)
        destination.configuration?.image = UIImage(systemName: "b.circle.fill", withConfiguration: symbol)
        origin.configuration?.imageColorTransformer = .init { _ in .systemBlue }
        destination.configuration?.imageColorTransformer = .init { _ in .systemRed }
        swap.widthAnchor.constraint(equalToConstant: 44).isActive = true
        swap.heightAnchor.constraint(equalTo: swap.widthAnchor).isActive = true
        for button in [origin, destination] {
            button.contentHorizontalAlignment = .leading
            button.configuration?.contentInsets = .init(top: 9, leading: 0, bottom: 9, trailing: 0)
            button.configuration?.imagePadding = 12
            button.configuration?.titleLineBreakMode = .byWordWrapping
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 46).isActive = true
            button.titleLabel?.adjustsFontForContentSizeCategory = true
        }
        origin.accessibilityIdentifier = "transit.origin"
        destination.accessibilityIdentifier = "transit.destination"
        origin.addAction(UIAction { [weak self] _ in self?.select?(.departure) }, for: .primaryActionTriggered)
        destination.addAction(UIAction { [weak self] _ in self?.select?(.arrival) }, for: .primaryActionTriggered)

        swap.configuration?.image = UIImage(systemName: "arrow.up.arrow.down")
        swap.configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .body, scale: .medium)
        swap.configuration?.contentInsets = .zero
        swap.configuration?.cornerStyle = .capsule
        swap.configuration?.baseForegroundColor = .label
        swap.accessibilityIdentifier = "transit.swap"
        swap.accessibilityLabel = String(localized: "Swap starting point and destination", bundle: .module)
        swap.addAction(UIAction { [weak self] _ in self?.onSwap?() }, for: .primaryActionTriggered)
    }

    func apply(_ model: TripSearchViewModel) {
        set(origin, location: model.origin, placeholder: String(localized: "Choose starting point", bundle: .module),
            label: String(localized: "From", bundle: .module))
        set(destination, location: model.destination, placeholder: String(localized: "Choose destination", bundle: .module),
            label: String(localized: "To", bundle: .module))
        swap.isEnabled = model.origin != nil || model.destination != nil
    }

    func animateSwap() {
        UISelectionFeedbackGenerator().selectionChanged()
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let distance = destination.center.y - origin.center.y
        origin.titleLabel?.transform = CGAffineTransform(translationX: 0, y: distance)
        destination.titleLabel?.transform = CGAffineTransform(translationX: 0, y: -distance)
        UIView.animate(springDuration: 0.35, bounce: 0.12) {
            self.origin.titleLabel?.transform = .identity
            self.destination.titleLabel?.transform = .identity
        }
        swap.imageView?.addSymbolEffect(.bounce)
    }

    private func set(_ button: UIButton, location: TransitLocation?, placeholder: String, label: String) {
        button.configuration?.title = location?.displayName ?? placeholder
        button.configuration?.baseForegroundColor = location == nil ? .secondaryLabel : .label
        button.configuration?.titleTextAttributesTransformer = .init { incoming in
            var attributes = incoming
            attributes.font = .preferredFont(forTextStyle: .body)
            return attributes
        }
        button.accessibilityLabel = label
        button.accessibilityValue = location?.displayName ?? placeholder
    }

    nonisolated deinit {}
}

#Preview("Choose stops", traits: .fixedLayout(width: 315, height: 94)) {
    let endpoints = TripEndpointsView()
    endpoints.apply(TripSearchViewModel(transitService: StaticTransitService()))
    return endpoints
}
