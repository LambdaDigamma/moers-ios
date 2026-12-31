import EFAAPI
import UIKit

final class TripPlannerActionsCell: UICollectionViewListCell {
    private let time = UIButton()
    private let filters = UIButton()
    private let find = UIButton()
    private let space = UIView()
    private let actions = UIStackView()
    private lazy var clockWidth = time.widthAnchor.constraint(greaterThanOrEqualToConstant: 0)
    var onOptions: (() -> Void)?
    var onSearch: (() -> Void)?
    var onDate: ((TripDate?) -> Void)?
    var onEditDate: ((TripDate) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundConfiguration = .clear()
        isAccessibilityElement = false
        configureTime()
        configureFilters()
        configureSearch()
        let settings = UIStackView.transit([time, filters], axis: .horizontal, spacing: 8)
        settings.alignment = .center
        actions.addArrangedSubview(settings)
        actions.addArrangedSubview(space)
        actions.addArrangedSubview(find)
        actions.spacing = 8
        actions.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(actions)
        NSLayoutConstraint.activate([
            actions.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            actions.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            actions.topAnchor.constraint(equalTo: contentView.topAnchor),
            actions.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            time.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            find.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            filters.widthAnchor.constraint(equalToConstant: 44),
            filters.heightAnchor.constraint(equalTo: filters.widthAnchor)
        ])
        clockWidth.priority = .init(750)
        clockWidth.isActive = true
        find.setContentCompressionResistancePriority(.init(751), for: .horizontal)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TripPlannerActionsCell, _) in cell.adapt() }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (cell: TripPlannerActionsCell, _) in
            cell.updateFilterAppearance()
        }
        adapt()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func adapt() {
        time.setTransitTitleStyle(.subheadline, for: traitCollection)
        find.setTransitTitleStyle(.headline, for: traitCollection)
        let vertical = traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        space.isHidden = vertical
        actions.axis = vertical ? .vertical : .horizontal
        actions.alignment = vertical ? .fill : .center
        time.configuration?.titleLineBreakMode = vertical ? .byWordWrapping : .byTruncatingTail
        find.configuration?.titleLineBreakMode = vertical ? .byWordWrapping : .byTruncatingTail
        updateButtonWidths(for: bounds.width)
        invalidateIntrinsicContentSize()
    }

    override func preferredLayoutAttributesFitting(_ attributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        updateButtonWidths(for: attributes.size.width)
        return super.preferredLayoutAttributesFitting(attributes)
    }

    private func updateButtonWidths(for width: CGFloat) {
        guard width > 0, let title = time.configuration?.title, let search = find.configuration?.title else { return }
        let font = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traitCollection)
        let headline = UIFont.preferredFont(forTextStyle: .headline, compatibleWith: traitCollection)
        let text = ceil(title.size(withAttributes: [.font: font]).width) + 4
        let searchText = ceil(search.size(withAttributes: [.font: headline]).width)
        // Glass buttons can keep a wrapped intrinsic size after a fold. Reserve the full
        // title first, then include the two decorative symbols if both fit on this row.
        let clock = ceil(font.pointSize * 1.3) + 6
        let magnifier = ceil(headline.pointSize * 1.3) + 6
        let required = text + clock + 28 + searchText + magnifier + 30 + 44 + 3 * actions.spacing
        let vertical = actions.axis == .vertical
        let compact = !vertical && width < required
        clockWidth.constant = vertical ? 0 : text + (compact ? 20 : clock + 28)
        guard compact != (time.configuration?.image == nil) else { return }
        let inset: CGFloat = compact ? 10 : 14
        time.configuration?.contentInsets = .init(top: 7, leading: inset, bottom: 7, trailing: inset)
        time.configuration?.image = compact ? nil : UIImage(systemName: "clock")
        find.configuration?.contentInsets = .init(top: 9, leading: inset + 1, bottom: 9, trailing: inset + 1)
        find.configuration?.image = compact ? nil : UIImage(systemName: "magnifyingglass")
    }

    private func configureTime() {
        var config: UIButton.Configuration = if #available(iOS 26, *) { .glass() } else { .gray() }
        config.cornerStyle = .capsule
        config.baseForegroundColor = .label
        config.image = UIImage(systemName: "clock")
        config.imagePadding = 6
        config.preferredSymbolConfigurationForImage = .init(textStyle: .subheadline)
        config.contentInsets = .init(top: 7, leading: 14, bottom: 7, trailing: 14)
        time.configuration = config
        time.accessibilityIdentifier = "transit.time"
        time.accessibilityLabel = String(localized: "Date and time", bundle: .module)
        time.showsMenuAsPrimaryAction = true
    }

    private func configureFilters() {
        filters.accessibilityIdentifier = "transit.options"
        filters.accessibilityLabel = String(localized: "Route options", bundle: .module)
        filters.addAction(UIAction { [weak self] _ in self?.onOptions?() }, for: .primaryActionTriggered)
    }

    private func configureSearch() {
        var config: UIButton.Configuration = if #available(iOS 26, *) { .prominentGlass() } else { .filled() }
        config.baseBackgroundColor = .systemYellow
        config.baseForegroundColor = .black
        config.cornerStyle = .capsule
        config.title = String(localized: "Search", bundle: .module)
        config.image = UIImage(systemName: "magnifyingglass")
        config.imagePadding = 6
        config.contentInsets = .init(top: 9, leading: 15, bottom: 9, trailing: 15)
        find.configuration = config
        find.accessibilityIdentifier = "transit.search"
        find.accessibilityLabel = String(localized: "Find connections", bundle: .module)
        find.addAction(UIAction { [weak self] _ in self?.onSearch?() }, for: .primaryActionTriggered)
    }

    func apply(_ options: TripSearchOptions) {
        var config = time.configuration
        switch options.date {
        case nil: config?.title = String(localized: "Leave now", bundle: .module)
        case .arrival(let date): config?.title = String(localized: "Arrival \(TransitFormat.time(date))", bundle: .module)
        case .departure(let date): config?.title = String(localized: "Departure \(TransitFormat.time(date))", bundle: .module)
        }
        config?.subtitle = options.date.flatMap { TransitFormat.calendar.isDateInToday($0.date) ? nil : TransitFormat.day($0.date) }
        time.configuration = config
        updateButtonWidths(for: bounds.width)
        time.accessibilityValue = options.title
        time.menu = timeMenu(for: options.date)
        filters.isSelected = options.hasFilters
        updateFilterAppearance()
    }

    private func updateFilterAppearance() {
        let active = filters.isSelected
        var filter: UIButton.Configuration
        if #available(iOS 26, *) {
            filter = active ? .prominentGlass() : .glass()
        } else {
            filter = active ? .filled() : .gray()
        }
        if active {
            // Resolve against the cell. Prominent glass can give its image the opposite interface style.
            let ink: UIColor = traitCollection.userInterfaceStyle == .dark ? .black : .white
            filter.baseBackgroundColor = .label
            filter.imageColorTransformer = .init { _ in ink }
        } else {
            filter.baseForegroundColor = .label
        }
        filter.cornerStyle = .capsule
        filter.contentInsets = .zero
        filter.image = UIImage(systemName: active ? "line.3.horizontal.decrease" : "slider.horizontal.3")
        filter.preferredSymbolConfigurationForImage = .init(pointSize: 18, weight: .medium)
        filters.configuration = filter
        filters.accessibilityValue = active ? String(localized: "Filters active", bundle: .module) : nil
    }

    private func timeMenu(for date: TripDate?) -> UIMenu {
        let now = UIAction(title: String(localized: "Leave now", bundle: .module), state: date == nil ? .on : .off) { [weak self] _ in
            self?.onDate?(nil)
        }
        now.accessibilityIdentifier = "transit.time.now"
        let presets = [15, 30].map { minutes in
            let action = UIAction(title: String(localized: "Leave in \(minutes) minutes", bundle: .module)) { [weak self] _ in
                self?.onDate?(.departure(Date.now.addingTimeInterval(Double(minutes) * 60)))
            }
            action.accessibilityIdentifier = "transit.time.in\(minutes)"
            return action
        }
        let departure = UIAction(title: String(localized: "Leave at…", bundle: .module), image: UIImage(systemName: "clock")) { [weak self] _ in
            self?.onEditDate?(.departure(date?.date ?? .now))
        }
        departure.accessibilityIdentifier = "transit.time.departure"
        let arrival = UIAction(title: String(localized: "Arrive by…", bundle: .module), image: UIImage(systemName: "flag")) { [weak self] _ in
            self?.onEditDate?(.arrival(date?.date ?? .now))
        }
        arrival.accessibilityIdentifier = "transit.time.arrival"
        if case .departure = date { departure.state = .on }
        if case .arrival = date { arrival.state = .on }
        return UIMenu(children: [
            UIMenu(options: .displayInline, children: [now] + presets),
            UIMenu(options: .displayInline, children: [departure, arrival])
        ])
    }

    nonisolated deinit {}
}

#Preview("Planner actions", traits: .fixedLayout(width: 350, height: 48)) {
    let cell = TripPlannerActionsCell()
    cell.apply(TripSearchOptions())
    return cell
}
