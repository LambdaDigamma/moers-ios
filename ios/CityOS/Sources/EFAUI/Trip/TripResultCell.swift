import UIKit

final class TripResultCell: UICollectionViewListCell {
    private let departure = UILabel.transit(.title3, digits: true)
    private let arrival = UILabel.transit(.title3, digits: true)
    private let arrow = UIImageView()
    private let clocks = UIStackView()
    private let duration = UILabel.transit(.callout)
    private let changes = UILabel.transit(.footnote, color: .secondaryLabel)
    private let facts = UIStackView()
    private let heading = UIStackView()
    private let day = UILabel.transit(.footnote, color: .secondaryLabel)
    private let strip = TripRouteStrip()
    private let body = UIStackView()
    private let clockSpace = UIView()
    private var summary: TripSummary?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityIdentifier = "transit.connection"
        accessibilityTraits = .button
        contentView.directionalLayoutMargins = .init(top: 12, leading: 20, bottom: 12, trailing: 20)
        arrow.tintColor = .secondaryLabel
        arrow.preferredSymbolConfiguration = .init(textStyle: .footnote)
        arrow.contentMode = .center
        arrow.setContentHuggingPriority(.required, for: .horizontal)
        for label in [departure, arrival] {
            label.numberOfLines = 1
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.85
            label.setContentCompressionResistancePriority(.init(999), for: .horizontal)
            label.setContentHuggingPriority(.init(999), for: .horizontal)
        }
        for element in [departure, arrow, arrival, clockSpace] { clocks.addArrangedSubview(element) }
        clocks.spacing = 5
        clocks.alignment = .center
        for label in [duration, changes] {
            label.numberOfLines = 1
            label.setContentCompressionResistancePriority(.init(999), for: .horizontal)
            label.setContentHuggingPriority(.init(999), for: .horizontal)
            facts.addArrangedSubview(label)
        }
        heading.addArrangedSubview(clocks)
        heading.addArrangedSubview(facts)
        heading.spacing = 10
        body.addArrangedSubview(day)
        body.addArrangedSubview(heading)
        body.addArrangedSubview(strip)
        body.axis = .vertical
        body.spacing = 7
        contentView.pinTransitContent(body, to: contentView.layoutMarginsGuide)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TripResultCell, _) in
            if let summary = cell.summary { cell.apply(summary) }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ summary: TripSummary) {
        self.summary = summary
        setTime(departure, value: summary.departure, minutes: summary.departureDelay, cancelled: summary.cancelled)
        setTime(arrival, value: summary.arrival, minutes: summary.arrivalDelay, cancelled: summary.cancelled)
        changes.textColor = summary.cancelled ? .systemRed : .secondaryLabel
        let date = [summary.day, summary.arrivalDay].compactMap { $0 }.joined(separator: " → ")
        day.text = date
        day.isHidden = date.isEmpty
        accessibilityLabel = summary.speech
        if bounds.width > 0 { adapt(width: bounds.width) }
    }

    private func setTime(_ label: UILabel, value: String, minutes: Int, cancelled: Bool) {
        let font = UIFontMetrics(forTextStyle: .title3).scaledFont(for: .monospacedDigitSystemFont(ofSize: 20, weight: .semibold), compatibleWith: traitCollection)
        let text = NSMutableAttributedString(string: value, attributes: [
            .font: font, .foregroundColor: cancelled ? UIColor.secondaryLabel : UIColor.label
        ])
        if cancelled {
            text.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: 0, length: text.length))
        } else if minutes != 0 {
            let delta = minutes > 0 ? "+\(minutes)" : "−\(abs(minutes))"
            let small = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13, weight: .semibold), compatibleWith: traitCollection)
            text.append(NSAttributedString(string: "\u{2009}" + delta, attributes: [
                .font: small, .foregroundColor: UIColor.systemRed, .baselineOffset: (font.capHeight - small.capHeight) * 0.7
            ]))
        }
        label.attributedText = text
    }

    override func preferredLayoutAttributesFitting(_ attributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        adapt(width: attributes.size.width)
        return super.preferredLayoutAttributesFitting(attributes)
    }

    private func adapt(width: CGFloat) {
        guard let summary else { return }
        let space = width - contentView.directionalLayoutMargins.leading - contentView.directionalLayoutMargins.trailing
        guard space > 0 else { return }
        strip.apply(summary.lines, cancelled: summary.cancelled, width: space)
        let range = departure.intrinsicContentSize.width + arrival.intrinsicContentSize.width + 36
        let meta = fitFacts(summary, space: space - range - 10)
        let stacked = range + meta + 10 > space
        let separateTimes = range > space
        if clocks.axis == .horizontal && separateTimes || clocks.axis == .vertical && !separateTimes || arrow.image == nil {
            clocks.axis = separateTimes ? .vertical : .horizontal
            clocks.alignment = separateTimes ? .leading : .center
            clocks.spacing = separateTimes ? 3 : 5
            clockSpace.isHidden = separateTimes
            arrow.image = UIImage(systemName: separateTimes ? "arrow.down" : "arrow.right")
        }
        heading.axis = stacked ? .vertical : .horizontal
        heading.alignment = stacked ? .fill : .center
        heading.spacing = stacked ? 3 : 10
        let separateFacts = meta > space
        duration.numberOfLines = separateFacts ? 0 : 1
        changes.numberOfLines = separateFacts ? 0 : 1
        facts.axis = separateFacts ? .vertical : .horizontal
        facts.alignment = separateFacts ? .leading : .firstBaseline
        facts.spacing = separateFacts ? 2 : 10
        if stacked {
            duration.setContentHuggingPriority(.defaultLow, for: .horizontal)
        } else {
            duration.setContentHuggingPriority(.init(999), for: .horizontal)
        }
    }

    private func fitFacts(_ summary: TripSummary, space: CGFloat) -> CGFloat {
        duration.text = summary.compactDuration
        changes.text = summary.cancelled ? summary.status : summary.changes
        changes.isHidden = false
        var width: CGFloat { duration.intrinsicContentSize.width + changes.intrinsicContentSize.width + 10 }
        guard !traitCollection.preferredContentSizeCategory.isAccessibilityCategory, width > space else { return width }
        guard !summary.cancelled else { return width }
        changes.text = summary.compactChanges
        if width > space && duration.intrinsicContentSize.width <= space {
            changes.isHidden = true
            return duration.intrinsicContentSize.width
        }
        return width
    }

    nonisolated deinit {}
}

#Preview("Delayed connection", traits: .fixedLayout(width: 382, height: 80)) {
    let cell = TripResultCell(frame: CGRect(x: 0, y: 0, width: 382, height: 80))
    cell.apply(TripSummary(
        departure: "11:13", arrival: "11:46", arrivalDay: nil, departureDelay: 2, arrivalDelay: 0, cancelled: false,
        times: "11:13 → 11:46", day: nil, duration: "33 Min.", compactDuration: "33 Min.", transferCount: 1, status: nil,
        lines: [.init(name: "912", type: .cityBus, minutes: 5), .init(name: "RB31", type: .regionalTrain, minutes: 19)],
        speech: "11:13 → 11:46"
    ))
    return cell
}
