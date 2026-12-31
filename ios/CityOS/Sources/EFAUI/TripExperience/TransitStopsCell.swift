import UIKit

/// A disclosure on the same rail as the stops it reveals. The entire row is selectable.
final class TransitStopsCell: UICollectionViewListCell {
    private let duration = UILabel.transit(.footnote, color: .secondaryLabel)
    private let title = UILabel.transit(.subheadline, color: .secondaryLabel)
    private let chevron = UIImageView()
    private let spinner = UIActivityIndicatorView(style: .medium)
    private lazy var row = UIStackView.transit([title, chevron, spinner], axis: .horizontal, spacing: 8)
    private lazy var timeline = TransitTimelineView(leading: duration, content: row)

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityIdentifier = "transit.intermediate"
        contentView.directionalLayoutMargins = .init(top: 0, leading: 20, bottom: 0, trailing: 20)
        chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .small)
            .applying(UIImage.SymbolConfiguration(weight: .semibold))
        chevron.setContentHuggingPriority(.init(999), for: .horizontal)
        chevron.setContentCompressionResistancePriority(.init(999), for: .horizontal)
        chevron.tintColor = .secondaryLabel
        chevron.contentMode = .scaleAspectFit
        duration.numberOfLines = 1
        duration.adjustsFontSizeToFitWidth = true
        duration.minimumScaleFactor = 0.85
        title.lineBreakMode = .byWordWrapping
        row.alignment = .center
        contentView.pinTransitContent(timeline, to: contentView.layoutMarginsGuide)
        contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ state: TransitLeg) {
        updateDisclosure(state, animated: false)
    }

    fileprivate func configure(minutes: Int, color: UIColor, title: String, failed: Bool = false) {
        self.title.text = title
        self.title.textColor = failed ? .systemBlue : .secondaryLabel
        chevron.image = UIImage(systemName: failed ? "arrow.clockwise" : "chevron.down")
        timeline.apply(position: .ride, color: color, emphasized: false, padding: 5)
        duration.text = TransitFormat.compactDuration(minutes)
    }

    func updateDisclosure(_ state: TransitLeg, animated: Bool) {
        let loading = state.stops.loading
        let failed = state.stops.error != nil
        let color = state.value.meansOfTransport.motType?.routeColor ?? .systemGray
        configure(minutes: state.value.timeMinute, color: color, title: state.disclosureTitle, failed: failed)
        chevron.isHidden = !state.canExpand
        if loading { spinner.startAnimating() } else { spinner.stopAnimating() }
        let rotation = state.expanded ? CGAffineTransform(rotationAngle: .pi) : .identity
        if animated && window != nil {
            UIView.animate(withDuration: 0.25, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseInOut]) {
                self.chevron.transform = rotation
            }
        } else {
            chevron.transform = rotation
        }
        let action: String?
        if loading {
            action = String(localized: "Loading stops…", bundle: .module)
        } else if failed {
            action = String(localized: "Couldn’t load stops. Try again", bundle: .module)
        } else {
            action = title.text
        }
        accessibilityTraits = state.canExpand ? .button : .staticText
        accessibilityLabel = [state.value.lineName, duration.text, action].compactMap { $0 }.joined(separator: ", ")
        if #available(iOS 18, *) {
            accessibilityExpandedStatus = state.canExpand && !failed ? (state.expanded ? .expanded : .collapsed) : .unsupported
        } else {
            accessibilityHint = state.expanded ? String(localized: "Hide stops", bundle: .module) : nil
        }
    }

    nonisolated deinit {}
}

#Preview("Intermediate stops", traits: .fixedLayout(width: 350, height: 44)) {
    let cell = TransitStopsCell()
    cell.configure(minutes: 18, color: .systemRed, title: "3 Zwischenhalte")
    return cell
}
