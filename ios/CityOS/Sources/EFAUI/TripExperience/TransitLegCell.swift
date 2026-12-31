import EFAAPI
import UIKit

/// The line and its headsign belong together, even if the rider gets off before the terminus.
final class TransitLegCell: UICollectionViewListCell {
    private let badge = TransitLineBadge()
    private let direction = UILabel.transit(.subheadline)
    private lazy var row = UIStackView.transit([badge, direction], axis: .horizontal, spacing: 10)

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        direction.lineBreakMode = .byWordWrapping
        direction.setContentCompressionResistancePriority(.init(740), for: .horizontal)
        direction.setContentHuggingPriority(.init(240), for: .horizontal)
        contentView.directionalLayoutMargins = .init(top: 10, leading: 20, bottom: 8, trailing: 20)
        contentView.pinTransitContent(row, to: contentView.layoutMarginsGuide)
        contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TransitLegCell, _) in cell.adapt() }
        adapt()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func adapt() {
        let vertical = traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        row.axis = vertical ? .vertical : .horizontal
        row.alignment = vertical ? .leading : .center
        row.spacing = vertical ? 5 : 10
    }

    func apply(_ state: TransitLeg) {
        let leg = state.value
        let mode = leg.meansOfTransport.motType
        let destination = TransitName.display(leg.meansOfTransport.destination)
        let title: String
        if leg.isCancelled {
            title = String(localized: "Cancelled", bundle: .module)
        } else if mode == nil {
            title = [TransitFormat.walkingDistance(leg.distance), TransitFormat.duration(leg.timeMinute)].compactMap { $0 }.joined(separator: " · ")
        } else {
            title = destination.isEmpty ? TransitFormat.duration(leg.timeMinute) : destination
        }
        let line = mode == nil ? String(localized: "Walk", bundle: .module) : leg.lineName
        configure(line: line, mode: mode, title: title, cancelled: leg.isCancelled, hasInformation: !state.messages.isEmpty,
                  hasDirection: !destination.isEmpty)
    }

    fileprivate func configure(line: String, mode: TransportType?, title: String, cancelled: Bool, hasInformation: Bool, hasDirection: Bool = true) {
        badge.apply(line, type: mode, cancelled: cancelled)
        direction.text = title
        direction.textColor = cancelled ? .systemRed : .label
        accessories = hasInformation ? [.disclosureIndicator()] : []
        accessibilityIdentifier = hasInformation ? "transit.leg.info" : "transit.leg"
        accessibilityTraits = hasInformation ? [.header, .button] : [.header]
        let spoken = mode == nil || cancelled || !hasDirection ? title : String(localized: "Towards \(title)", bundle: .module)
        let action = hasInformation ? String(localized: "Travel information", bundle: .module) : nil
        accessibilityLabel = [badge.accessibilityLabel, spoken, action].compactMap { $0 }.joined(separator: ", ")
    }

    nonisolated deinit {}
}

#Preview("Bus headsign", traits: .fixedLayout(width: 350, height: 52)) {
    let cell = TransitLegCell()
    cell.configure(line: "912", mode: .cityBus, title: "Duisburg Rheinhausen Markt", cancelled: false, hasInformation: false)
    return cell
}
