#if os(iOS)
import UIKit

extension NSLayoutConstraint {
    /// An arranged subview can collapse when the accessory is inline.
    var radioPreferred: NSLayoutConstraint {
        priority = .init(999)
        return self
    }
}

extension UILabel {
    static func radio(_ style: UIFont.TextStyle, color: UIColor = .label, bold: Bool = false) -> UILabel {
        let label = UILabel()
        let font = UIFont.preferredFont(forTextStyle: style)
        if bold, let descriptor = font.fontDescriptor.withSymbolicTraits(.traitBold) {
            label.font = UIFont(descriptor: descriptor, size: 0)
        } else {
            label.font = font
        }
        label.numberOfLines = 0
        label.textColor = color
        label.adjustsFontForContentSizeCategory = true
        label.setContentCompressionResistancePriority(.init(999), for: .vertical)
        return label
    }
}

extension UIStackView {
    static func radio(_ views: [UIView], axis: NSLayoutConstraint.Axis = .vertical, spacing: CGFloat = 4) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.axis = axis
        stack.spacing = spacing
        return stack
    }
}

extension UIView {
    func pinRadioContent(_ child: UIView, to guide: UILayoutGuide) {
        child.translatesAutoresizingMaskIntoConstraints = false
        addSubview(child)
        NSLayoutConstraint.activate([
            child.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            child.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            child.topAnchor.constraint(equalTo: guide.topAnchor),
            child.bottomAnchor.constraint(equalTo: guide.bottomAnchor)
        ])
    }
}

extension RadioPlayer.Status? {
    func symbol(live: Bool) -> String {
        if self == .failed { return "arrow.clockwise" }
        if self?.isActive == true { return live ? "stop.fill" : "pause.fill" }
        return "play.fill"
    }

    func action(_ title: String, live: Bool) -> String {
        if self == .failed { return String(localized: "Retry \(title)", bundle: .module) }
        if self?.isActive == true {
            return live ? String(localized: "Stop live radio", bundle: .module) : String(localized: "Pause \(title)", bundle: .module)
        }
        return live ? String(localized: "Listen to Radio K.W. live", bundle: .module) : String(localized: "Play \(title)", bundle: .module)
    }
}
#endif
