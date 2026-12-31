import EFAAPI
import UIKit

final class TransitDepartureCell: UICollectionViewListCell {
    private let badge = TransitLineBadge()
    private let destination = UILabel.transit(.body)
    private let platform = UILabel.transit(.subheadline, color: .secondaryLabel)
    private let time = UILabel.transit(.headline, digits: true)
    private let status = UILabel.transit(.footnote, color: .secondaryLabel)
    private let row = UIStackView()
    private let times = UIStackView()
    private var badgeWidth: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        contentView.directionalLayoutMargins = .init(top: 9, leading: 20, bottom: 9, trailing: 20)
        time.numberOfLines = 1
        times.addArrangedSubview(time)
        times.addArrangedSubview(status)
        for label in [status, time] {
            label.setContentCompressionResistancePriority(.init(999), for: .horizontal)
            label.setContentHuggingPriority(.init(999), for: .horizontal)
        }
        destination.setContentHuggingPriority(.init(240), for: .horizontal)
        platform.setContentHuggingPriority(.init(240), for: .horizontal)
        row.addArrangedSubview(badge)
        row.addArrangedSubview(UIStackView.transit([destination, platform], spacing: 2))
        row.addArrangedSubview(times)
        contentView.pinTransitContent(row, to: contentView.layoutMarginsGuide)
        badgeWidth = badge.widthAnchor.constraint(equalToConstant: 74)
        updateLayout()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TransitDepartureCell, _) in
            cell.updateLayout()
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func updateLayout() {
        let vertical = traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        row.axis = vertical ? .vertical : .horizontal
        row.alignment = vertical ? .leading : .center
        row.spacing = vertical ? 6 : 13
        times.axis = vertical && !traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? .horizontal : .vertical
        times.alignment = vertical ? .firstBaseline : .fill
        time.textAlignment = vertical ? .natural : .right
        status.textAlignment = time.textAlignment
        times.spacing = vertical ? 10 : 2
        badgeWidth.isActive = !vertical
    }

    func apply(_ value: DepartureRow, stale: Bool = false) {
        badge.apply(value.line, type: value.type, cancelled: value.isCancelled)
        destination.text = value.direction
        platform.text = value.platform
        platform.isHidden = value.platform == nil
        platform.textColor = value.platformChanged ? .systemRed : .secondaryLabel
        time.attributedText = NSAttributedString(string: value.time, attributes: value.isCancelled ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue] : [:])
        time.textColor = value.isCancelled ? .secondaryLabel : .label
        status.text = value.displayStatus(stale: stale)
        status.isHidden = status.text == nil
        status.textColor = value.isCancelled || value.isDelayed ? .systemRed : .secondaryLabel
        let hasLine = !value.id.line.isEmpty
        accessibilityHint = hasLine ? String(localized: "Show stops and route", bundle: .module) : nil
        accessibilityIdentifier = "transit.departure"
        accessibilityLabel = value.spoken(stale: stale)
        accessibilityTraits = hasLine ? .button : .staticText
    }

    nonisolated deinit {}
}

#Preview("Long destination", traits: .fixedLayout(width: 382, height: 82)) {
    var departure = ITDDeparture.stub()
    departure.servingLine.direction = "Neukirchen-Vl. Vluyner Südring"
    departure.servingLine.symbol = "929"
    departure.actualDateTime = .stub(date: Date().addingTimeInterval(120))
    let cell = TransitDepartureCell()
    cell.apply(DepartureRow(departure: DepartureViewModel(departure: departure), now: .now))
    return cell
}
