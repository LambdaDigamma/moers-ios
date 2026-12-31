import EFAAPI
import UIKit

final class TripPlannerCell: UICollectionViewListCell {
    let endpoints = TripEndpointsView()
    private let actions = UIStackView()
    private let options = UIButton(configuration: .plain())
    private let find = UIButton(configuration: .filled())
    var onOptions: (() -> Void)?
    var onSearch: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = false
        contentView.directionalLayoutMargins = .init(top: 3, leading: 16, bottom: 8, trailing: 12)
        actions.addArrangedSubview(options)
        actions.addArrangedSubview(find)
        actions.spacing = 8
        let separator = UIView()
        separator.backgroundColor = .separator
        separator.heightAnchor.constraint(equalToConstant: 1 / max(1, traitCollection.displayScale)).isActive = true
        let route = UIStackView.transit([endpoints, separator, actions], spacing: 0)
        route.setCustomSpacing(7, after: separator)
        contentView.pinTransitContent(route, to: contentView.layoutMarginsGuide)
        configureOptions()
        configureSearch()
        find.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        options.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        find.setContentHuggingPriority(.init(999), for: .horizontal)
        find.setContentCompressionResistancePriority(.init(999), for: .horizontal)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TripPlannerCell, _) in cell.adapt() }
        adapt()
    }

    private func adapt() {
        let vertical = traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        actions.axis = vertical ? .vertical : .horizontal
        actions.alignment = vertical ? .fill : .center
    }

    private func configureOptions() {
        options.accessibilityIdentifier = "transit.options"
        options.contentHorizontalAlignment = .leading
        options.configuration?.contentInsets = .init(top: 6, leading: 0, bottom: 6, trailing: 0)
        options.configuration?.image = UIImage(systemName: "slider.horizontal.3")
        options.configuration?.imagePadding = 12
        options.configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .body)
        options.configuration?.titleTextAttributesTransformer = .init { incoming in
            var attributes = incoming
            attributes.font = .preferredFont(forTextStyle: .subheadline)
            return attributes
        }
        options.configuration?.baseForegroundColor = .label
        options.configuration?.titleLineBreakMode = .byWordWrapping
        options.addAction(UIAction { [weak self] _ in self?.onOptions?() }, for: .primaryActionTriggered)
    }

    private func configureSearch() {
        if #available(iOS 26, *) { find.configuration = .prominentGlass() }
        find.accessibilityIdentifier = "transit.search"
        find.configuration?.baseBackgroundColor = .systemYellow
        find.configuration?.baseForegroundColor = .black
        find.configuration?.cornerStyle = .capsule
        find.configuration?.title = String(localized: "Search", bundle: .module)
        find.accessibilityLabel = String(localized: "Find connections", bundle: .module)
        find.configuration?.image = UIImage(systemName: "magnifyingglass")
        find.configuration?.imagePadding = 6
        find.configuration?.contentInsets = .init(top: 9, leading: 17, bottom: 9, trailing: 17)
        find.configuration?.titleLineBreakMode = .byWordWrapping
        find.configuration?.titleTextAttributesTransformer = .init { incoming in
            var attributes = incoming
            attributes.font = .preferredFont(forTextStyle: .headline)
            return attributes
        }
        find.addAction(UIAction { [weak self] _ in self?.onSearch?() }, for: .primaryActionTriggered)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ model: TripSearchViewModel) {
        endpoints.apply(model)
        options.configuration?.image = UIImage(systemName: model.options.hasFilters ? "line.3.horizontal.decrease.circle.fill" : "slider.horizontal.3")
        options.configuration?.title = model.options.title
        options.configuration?.subtitle = model.options.hasFilters ? String(localized: "Filters active", bundle: .module) : nil
        options.accessibilityLabel = String(localized: "Time and options", bundle: .module)
        options.accessibilityValue = [options.configuration?.title, options.configuration?.subtitle].compactMap { $0 }.joined(separator: ", ")
    }

    nonisolated deinit {}
}

#Preview("Trip search", traits: .fixedLayout(width: 350, height: 156)) {
    let cell = TripPlannerCell()
    cell.apply(TripSearchViewModel(transitService: StaticTransitService(), origin: TransitStops.moers, destination: TransitStops.suggestions.last))
    return cell
}
