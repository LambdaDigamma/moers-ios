import EFAAPI
import UIKit

/// Each leg gets its share of riding time. A short ride still needs room for its line number.
final class TripRouteStrip: UIStackView {
    private var segments: [TripSegment] = []
    private var proportions: [NSLayoutConstraint] = []
    private var badges: [TransitLineBadge] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        spacing = 4
        accessibilityElementsHidden = true
    }

    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ values: [TripSegment], cancelled: Bool) {
        if segments != values {
            NSLayoutConstraint.deactivate(proportions)
            proportions.removeAll(keepingCapacity: true)
            while badges.count > values.count { badges.removeLast().removeFromSuperview() }
            while badges.count < values.count {
                let badge = TransitLineBadge(segment: true)
                badges.append(badge)
                addArrangedSubview(badge)
            }
            segments = values
            if let longest = values.indices.max(by: { values[$0].minutes < values[$1].minutes }) {
                for index in values.indices where index != longest {
                    let scale = CGFloat(max(1, values[index].minutes)) / CGFloat(max(1, values[longest].minutes))
                    let width = badges[index].widthAnchor.constraint(equalTo: badges[longest].widthAnchor, multiplier: scale)
                    width.priority = .defaultHigh
                    proportions.append(width)
                }
            }
        }
        for (badge, leg) in zip(badges, values) {
            badge.apply(leg.name, type: leg.type, cancelled: cancelled)
        }
        arrange(vertical: axis == .vertical)
    }

    func arrange(vertical: Bool) {
        axis = vertical ? .vertical : .horizontal
        if vertical {
            NSLayoutConstraint.deactivate(proportions)
        } else {
            NSLayoutConstraint.activate(proportions)
        }
    }

    var minimumWidth: CGFloat {
        badges.reduce(CGFloat(max(0, badges.count - 1)) * spacing) { width, badge in
            width + badge.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).width.rounded(.up)
        }
    }

    nonisolated deinit {}
}

#Preview("Change at Moers") {
    let strip = TripRouteStrip()
    strip.apply([.init(name: "912", type: .cityBus, minutes: 8), .init(name: "RB31", type: .regionalTrain, minutes: 17)], cancelled: false)
    return strip
}
