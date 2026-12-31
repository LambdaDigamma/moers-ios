import EFAAPI
import UIKit

/// A single, tappable departure. The line and bay share a column, leaving the center for the destination.
final class DepartureBoardRow: UIButton {
    private let badge = TransitLineBadge(style: .board)
    private let bay = UILabel.transit(.caption1)
    private let direction = UILabel.transit(.subheadline)
    private let time = UILabel.transit(.callout, digits: true)
    private let status = UILabel.transit(.caption1)
    private let layout = UIStackView()
    private let service = UIStackView()
    private let times = UIStackView()
    private var lineWidth: NSLayoutConstraint!
    private lazy var compactTime = times.widthAnchor.constraint(equalToConstant: 0)
    private var departure: DepartureRow?
    var onOpen: ((DepartureRow) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        accessibilityIdentifier = "transit.board.departure"
        isAccessibilityElement = true
        service.addArrangedSubview(badge)
        service.addArrangedSubview(bay)
        service.axis = .vertical
        bay.textAlignment = .center
        lineWidth = service.widthAnchor.constraint(equalToConstant: 66)
        direction.lineBreakMode = .byWordWrapping
        direction.setContentHuggingPriority(.init(240), for: .horizontal)
        direction.setContentCompressionResistancePriority(.init(740), for: .horizontal)
        // Keep the time column at the width of its longer label. Both labels
        // resist compression more strongly than this preferred minimum width.
        compactTime.priority = .init(998)
        time.numberOfLines = 1
        for label in [time, status] {
            label.setContentCompressionResistancePriority(.init(999), for: .horizontal)
            times.addArrangedSubview(label)
        }
        layout.addArrangedSubview(service)
        layout.addArrangedSubview(direction)
        layout.addArrangedSubview(times)
        layout.isUserInteractionEnabled = false
        layout.accessibilityElementsHidden = true
        addDivider()
        directionalLayoutMargins = .init(top: 7, leading: 20, bottom: 7, trailing: 20)
        pinTransitContent(layout, to: layoutMarginsGuide)
        let minimum = heightAnchor.constraint(greaterThanOrEqualToConstant: 46)
        minimum.priority = .init(999)
        minimum.isActive = true
        addAction(UIAction { [weak self] _ in
            guard let self, let departure else { return }
            onOpen?(departure)
        }, for: .primaryActionTriggered)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (row: DepartureBoardRow, _) in row.adapt(width: row.bounds.width) }
        adapt(width: frame.width)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? .tertiarySystemFill : .clear }
    }

    private func addDivider() {
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.isUserInteractionEnabled = false
        divider.translatesAutoresizingMaskIntoConstraints = false
        addSubview(divider)
        NSLayoutConstraint.activate([
            divider.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            divider.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            divider.topAnchor.constraint(equalTo: topAnchor),
            divider.heightAnchor.constraint(equalToConstant: 1 / max(1, traitCollection.displayScale))
        ])
    }

    func adapt(width: CGFloat) {
        // Leave room for an AM/PM clock and a legible destination even in a narrow split view.
        let vertical = (width > 0 && width < 310) || traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        layout.axis = vertical ? .vertical : .horizontal
        layout.alignment = vertical ? .leading : .center
        layout.spacing = vertical ? 4 : 11
        service.axis = vertical ? .horizontal : .vertical
        service.alignment = vertical ? .center : .fill
        service.spacing = vertical ? 10 : 2
        status.numberOfLines = vertical ? 0 : 1
        times.axis = vertical && !traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? .horizontal : .vertical
        times.spacing = vertical ? 10 : 2
        times.alignment = times.axis == .horizontal ? .firstBaseline : (vertical ? .leading : .trailing)
        lineWidth.isActive = !vertical
        compactTime.isActive = !vertical
    }

    func apply(_ value: DepartureRow, stale: Bool) {
        departure = value
        badge.apply(value.line, type: value.type, cancelled: value.isCancelled)
        bay.text = value.platform
        bay.textColor = value.platformChanged ? .systemRed : .secondaryLabel
        bay.isHidden = value.platform == nil
        direction.text = value.direction
        direction.textColor = value.isCancelled ? .secondaryLabel : .label
        time.attributedText = NSAttributedString(string: value.time, attributes: value.isCancelled ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue] : [:])
        time.textColor = value.isCancelled ? .secondaryLabel : .label
        status.text = value.displayStatus(stale: stale)
        status.isHidden = status.text == nil
        status.textColor = value.isCancelled || value.isDelayed ? .systemRed : .secondaryLabel
        isEnabled = !value.id.line.isEmpty
        accessibilityLabel = value.spoken(stale: stale)
        accessibilityHint = isEnabled ? String(localized: "Show stops and route", bundle: .module) : nil
        accessibilityTraits = isEnabled ? .button : .staticText
    }

    nonisolated deinit {}
}

#Preview("Upcoming train", traits: .fixedLayout(width: 340, height: 60)) {
    var departure = ITDDeparture.stub()
    departure.servingLine.transportType = .regionalTrain
    departure.servingLine.symbol = "RB31"
    departure.servingLine.direction = "Duisburg Hbf"
    departure.actualDateTime = .stub(date: Date().addingTimeInterval(120))
    let row = DepartureBoardRow()
    row.apply(DepartureRow(departure: DepartureViewModel(departure: departure), now: .now), stale: false)
    return row
}
