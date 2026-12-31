import EFAAPI
import UIKit

/// The overview uses neutral badges. The route strip and the journey details use mode colors.
final class TransitLineBadge: UIView {
    enum Content { case full, symbol, text }
    enum Style { case line, segment, board }

    private let icon = UIImageView()
    private let number: UILabel
    private let style: Style

    init(style: Style = .line) {
        self.style = style
        let compact = style != .line
        number = .transit(compact ? .footnote : .subheadline, color: .white, digits: true)
        super.init(frame: .zero)
        layer.cornerRadius = compact ? 7 : 8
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
        let inset: CGFloat = compact ? 4 : 5
        NSLayoutConstraint.activate([
            content.centerXAnchor.constraint(equalTo: centerXAnchor),
            content.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 7),
            content.topAnchor.constraint(equalTo: topAnchor, constant: inset),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -inset)
        ])
        if !compact {
            let ideal = widthAnchor.constraint(equalTo: content.widthAnchor, constant: 14)
            ideal.priority = .init(998)
            ideal.isActive = true
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ line: String, type: TransportType?, cancelled: Bool = false, content: Content = .full) {
        let color = type?.routeColor ?? .secondaryLabel
        let muted = cancelled || type == nil
        if muted || style == .board {
            backgroundColor = .tertiarySystemFill
            icon.tintColor = muted ? .secondaryLabel : .label
        } else if style == .segment {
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
        icon.isHidden = content == .text || (content == .full && type != nil && line.count > 5)
        number.isHidden = content == .symbol
        if type == nil && content == .symbol { backgroundColor = .clear }
        number.textColor = icon.tintColor
        number.text = line
        accessibilityLabel = [type?.localizedName, line].compactMap { $0 }.joined(separator: " ")
    }

    var minimumWidth: CGFloat {
        let symbol = icon.isHidden ? 0 : icon.intrinsicContentSize.width
        let text = number.isHidden ? 0 : number.intrinsicContentSize.width
        return ceil(symbol + text + (symbol > 0 && text > 0 ? 4 : 0)) + 14
    }

    nonisolated deinit {}
}

#Preview("Bus") {
    let badge = TransitLineBadge()
    badge.apply("SB 30", type: .rapidBus)
    return badge
}
