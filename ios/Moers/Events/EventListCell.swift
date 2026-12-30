import Events
import UIKit

final class EventListCell: UICollectionViewCell {
    private let weekdayLabel = UILabel()
    private let dayLabel = UILabel()
    private let monthLabel = UILabel()
    private let dateStack = UIStackView()
    private let summary = EventSummaryView(spotlight: false)
    private var event: Event?
    private var calendar: Calendar = .autoupdatingCurrent

    override init(frame: CGRect) {
        super.init(frame: frame)
        dayLabel.font = .mmEventPreferredFont(forTextStyle: .title2, weight: .semibold)
        monthLabel.font = .mmEventPreferredFont(forTextStyle: .caption1, weight: .bold)
        weekdayLabel.font = monthLabel.font
        for label in [weekdayLabel, dayLabel, monthLabel] {
            label.adjustsFontForContentSizeCategory = true
            label.textAlignment = .center
            label.setContentCompressionResistancePriority(.required, for: .horizontal)
            dateStack.addArrangedSubview(label)
        }
        dateStack.isLayoutMarginsRelativeArrangement = true
        dateStack.directionalLayoutMargins = .init(top: 5, leading: 4, bottom: 5, trailing: 4)
        dateStack.layer.cornerRadius = 12
        dateStack.layer.cornerCurve = .continuous
        dateStack.axis = .vertical
        dateStack.alignment = .center
        dateStack.setContentHuggingPriority(.required, for: .horizontal)
        let dateWidth = dateStack.widthAnchor.constraint(equalToConstant: 54)
        dateWidth.priority = .defaultHigh

        let row = UIStackView(arrangedSubviews: [dateStack, summary])
        row.alignment = .top
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            dateWidth,
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            row.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -8)
        ])
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: EventListCell, _) in
            cell.updateSummary()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        dateStack.layer.borderWidth = 1 / max(1, traitCollection.displayScale)
        dateStack.layer.borderColor = UIColor.separator.resolvedColor(with: traitCollection).cgColor
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with event: Event, calendar: Calendar = .autoupdatingCurrent, today: Bool = false) {
        self.event = event
        self.calendar = calendar
        monthLabel.textColor = today ? .systemRed : .secondaryLabel
        dayLabel.textColor = today ? .systemRed : .label
        updateSummary()
    }

    private func updateSummary() {
        guard let event else { return }
        let badge = EventDayBadge(event: event, calendar: calendar)
        weekdayLabel.text = badge?.weekday
        weekdayLabel.textColor = monthLabel.textColor
        dayLabel.text = badge?.day
        monthLabel.text = badge?.month
        dateStack.isHidden = badge == nil
        summary.configure(event, in: self, calendar: calendar, showsDayBadge: !dateStack.isHidden)
    }

    override func preferredLayoutAttributesFitting(_ layoutAttributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        let attributes = super.preferredLayoutAttributesFitting(layoutAttributes)
        attributes.size.height = summary.fittingHeight(in: contentView, width: layoutAttributes.size.width)
        return attributes
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        contentView.alpha = state.isHighlighted ? 0.6 : 1
    }

    nonisolated deinit {}
}

#Preview("Event · Calendar", traits: .fixedLayout(width: 350, height: 130)) {
    let cell = EventListCell()
    cell.configure(with: Event(id: 1, name: "Museum tour: art and local history", startDate: Date(), category: "Exhibition"), today: true)
    return cell
}
