import EFAAPI
import UIKit

/// Mode, line number and color stay together, including in monochrome and high contrast.
final class TransitLineBadge: UIView {
    private let icon = UIImageView()
    private let number: UILabel
    private let segment: Bool

    init(segment: Bool = false) {
        self.segment = segment
        number = .transit(segment ? .footnote : .subheadline, color: .white, digits: true)
        super.init(frame: .zero)
        layer.cornerRadius = segment ? 7 : 8
        layer.cornerCurve = .continuous
        icon.preferredSymbolConfiguration = .init(textStyle: .footnote, scale: .small)
        icon.contentMode = .scaleAspectFit
        icon.setContentHuggingPriority(.required, for: .horizontal)
        icon.setContentCompressionResistancePriority(.init(999), for: .horizontal)
        number.numberOfLines = 1
        number.adjustsFontSizeToFitWidth = true
        number.minimumScaleFactor = 0.8
        number.setContentHuggingPriority(.init(999), for: .horizontal)
        number.setContentCompressionResistancePriority(.init(999), for: .horizontal)
        number.textAlignment = .center
        let content = UIStackView.transit([icon, number], axis: .horizontal, spacing: 4)
        content.translatesAutoresizingMaskIntoConstraints = false
        content.alignment = .center
        addSubview(content)
        let inset: CGFloat = segment ? 4 : 5
        NSLayoutConstraint.activate([
            content.centerXAnchor.constraint(equalTo: centerXAnchor),
            content.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 7),
            content.topAnchor.constraint(equalTo: topAnchor, constant: inset),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -inset)
        ])
        if !segment {
            let ideal = widthAnchor.constraint(equalTo: content.widthAnchor, constant: 14)
            ideal.priority = .init(998)
            ideal.isActive = true
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ line: String, type: TransportType?, cancelled: Bool = false) {
        let color = type?.routeColor ?? .secondaryLabel
        if cancelled || type == nil {
            backgroundColor = .tertiarySystemFill
            icon.tintColor = .secondaryLabel
        } else if segment {
            backgroundColor = UIColor { traits in color.withAlphaComponent(traits.userInterfaceStyle == .dark ? 0.30 : 0.12) }
            icon.tintColor = UIColor { traits in
                if traits.accessibilityContrast == .high { return .label }
                return traits.userInterfaceStyle == .dark ? .white : color
            }
        } else {
            backgroundColor = color
            icon.tintColor = .white
        }
        icon.image = UIImage(systemName: type?.symbolName ?? "figure.walk")
        icon.isHidden = type != nil && line.count > 5
        number.textColor = icon.tintColor
        number.text = line
        accessibilityLabel = [type?.localizedName, line].compactMap { $0 }.joined(separator: " ")
    }

    nonisolated deinit {}
}

#Preview("Bus") {
    let badge = TransitLineBadge()
    badge.apply("SB 30", type: .rapidBus)
    return badge
}
