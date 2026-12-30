import UIKit

final class MapPlaceHeaderView: UIView {
    let summary = MapPlaceTitleView(multiline: true)
    private lazy var topSpacing = stack.topAnchor.constraint(equalTo: topAnchor)
    var usesNavigationTitle = false {
        didSet {
            guard oldValue != usesNavigationTitle else { return }
            summary.isHidden = usesNavigationTitle
            updateTopSpacing()
        }
    }
    private let actions = UIStackView()
    private var stationFacts: MapStationFactsView?
    private let stack = UIStackView()
    var performAction: ((MapPlaceAction) -> Void)?
    var showsActions = true {
        didSet {
            guard oldValue != showsActions else { return }
            actions.isHidden = !showsActions
            stationFacts?.isHidden = !showsActions
        }
    }
    private var routeButton: UIButton?
    var showsLargeTitle = false {
        didSet {
            if oldValue != showsLargeTitle { updatePresentation() }
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        actions.spacing = 8
        actions.distribution = .fillEqually
        stack.addArrangedSubview(summary)
        stack.addArrangedSubview(actions)
        addSubview(stack)
        // The inset-grouped rows already reserve the side bar. Use that space once.
        let leading = stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16)
        let trailing = stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16)
        leading.priority = .defaultHigh
        trailing.priority = .defaultHigh
        NSLayoutConstraint.activate([
            topSpacing, leading, trailing,
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // The light blue keeps the secondary actions legible against dark map material.
    private static let mapTint = UIColor { traits in
        traits.userInterfaceStyle == .dark && traits.accessibilityContrast == .normal ? .systemCyan : .systemBlue
    }

    private func updateTopSpacing() {
        // With the bar at the side, the large heading needs its own space below the grabber.
        if #available(iOS 27.1, *), showsLargeTitle, traitCollection.verticalBarEdge != .unspecified {
            topSpacing.constant = UIFont.preferredFont(forTextStyle: .title1, compatibleWith: traitCollection).lineHeight
        } else {
            topSpacing.constant = usesNavigationTitle ? 10 : 0
        }
    }

    private func updatePresentation() {
        summary.setLarge(showsLargeTitle)
        updateTopSpacing()
        let tint = showsLargeTitle ? UIColor.systemBlue : Self.mapTint
        for case let button as UIButton in actions.arrangedSubviews {
            button.configuration?.baseForegroundColor = button === routeButton ? .white : tint
            button.configuration?.baseBackgroundColor = tint
        }
    }

    func showTravelTime(minutes: Int) {
        let duration = String(localized: "\(minutes) min", bundle: .module)
        routeButton?.configuration?.title = duration
        routeButton?.accessibilityValue = duration
    }

    func configure(title: String, subtitle: String, availableActions: [MapPlaceAction], facts: MapStationFactsView? = nil) {
        stationFacts?.removeFromSuperview()
        stationFacts = facts
        if let facts {
            facts.isHidden = !showsActions
            stack.addArrangedSubview(facts)
        }
        summary.configure(title: title, subtitle: subtitle)
        actions.arrangedSubviews.forEach { actions.removeArrangedSubview($0); $0.removeFromSuperview() }
        routeButton = nil
        for action in availableActions {
            var configuration = actionConfiguration(primary: action == .route)
            switch action {
            case .route:
                configuration.title = String(localized: "Route", bundle: .module)
                configuration.image = UIImage(systemName: "car.fill")
            case .call:
                configuration.title = String(localized: "Call", bundle: .module)
                configuration.image = UIImage(systemName: "phone.fill")
            case .website:
                configuration.title = String(localized: "Website", bundle: .module)
                configuration.image = UIImage(systemName: "safari.fill")
            case .camera:
                configuration.title = String(localized: "View", bundle: .module)
                configuration.image = UIImage(systemName: "camera.fill")
            case .edit, .history: continue
            }
            let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
                self?.performAction?(action)
            })
            button.accessibilityIdentifier = action == .route ? "MapRouteButton" : "MapPlaceAction-\(action)"
            let height = button.heightAnchor.constraint(greaterThanOrEqualToConstant: 53)
            height.priority = .defaultHigh
            height.isActive = true
            if action == .route {
                button.accessibilityLabel = configuration.title
                routeButton = button
            }
            actions.addArrangedSubview(button)
        }
        if actions.arrangedSubviews.count == 1 {
            routeButton?.configuration?.cornerStyle = .capsule
        }
    }

    private func actionConfiguration(primary: Bool) -> UIButton.Configuration {
        var configuration: UIButton.Configuration = primary ? .filled() : .tinted()
        let tint = showsLargeTitle ? UIColor.systemBlue : Self.mapTint
        configuration.baseForegroundColor = primary ? .white : tint
        configuration.baseBackgroundColor = tint
        configuration.cornerStyle = .fixed
        configuration.background.cornerRadius = 16
        configuration.contentInsets = .init(top: 6, leading: 8, bottom: 6, trailing: 8)
        configuration.imagePlacement = .top
        configuration.imagePadding = 5
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .body, scale: .medium)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13, weight: .bold))
            return attributes
        }
        return configuration
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let axis: NSLayoutConstraint.Axis = traitCollection.preferredContentSizeCategory.isAccessibilityCategory || bounds.width < 340
            ? .vertical : .horizontal
        if actions.axis != axis { actions.axis = axis }
    }

    nonisolated deinit {}
}

#Preview("Map place", traits: .fixedLayout(width: 380, height: 190)) {
    let header = MapPlaceHeaderView()
    header.configure(title: "Moerser Schloss", subtitle: "Kastell 9, Moers", availableActions: [.route, .call, .website])
    return header
}
