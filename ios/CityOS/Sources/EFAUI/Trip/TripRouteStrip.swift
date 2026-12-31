import EFAAPI
import UIKit

/// Keep the legs in travel order on a single line. Simplify the symbols before
/// dropping any service numbers. The result cell reads the complete itinerary.
final class TripRouteStrip: UIStackView {
    private var badges: [TransitLineBadge] = []
    private var proportions: [NSLayoutConstraint] = []
    private var segments: [TripSegment] = []
    private var availableWidth: CGFloat = 0
    private var isCancelled = false
    private var textSize: UIContentSizeCategory?

    override init(frame: CGRect) {
        super.init(frame: frame)
        axis = .horizontal
        spacing = 4
        accessibilityElementsHidden = true
    }

    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ values: [TripSegment], cancelled: Bool, width: CGFloat) {
        let size = traitCollection.preferredContentSizeCategory
        guard values != segments || width != availableWidth || cancelled != isCancelled || size != textSize else { return }
        segments = values
        availableWidth = width
        isCancelled = cancelled
        textSize = size
        NSLayoutConstraint.deactivate(proportions)
        proportions.removeAll(keepingCapacity: true)
        setCount(values.count)
        // In a dense strip, leave room to show which part of the trip takes the longest.
        let compact = values.count >= 5 && width < CGFloat(values.count) * 76
        for (badge, leg) in zip(badges, values) {
            let reduced: TransitLineBadge.Content = leg.type == nil ? .symbol : .text
            badge.apply(leg.name, type: leg.type, cancelled: cancelled, content: compact ? reduced : .full)
        }
        if !compact && !fits { simplifySymbols() }
        if !fits { shortenLongLabels() }
        if !fits { summarize() }
        sizeSegments()
    }

    private func setCount(_ count: Int) {
        while badges.count > count { badges.removeLast().removeFromSuperview() }
        while badges.count < count {
            let badge = TransitLineBadge(style: .segment)
            badges.append(badge)
            addArrangedSubview(badge)
        }
    }

    private var fits: Bool {
        let gaps = CGFloat(max(0, badges.count - 1)) * spacing
        return badges.reduce(gaps) { $0 + $1.minimumWidth } <= availableWidth
    }

    private func simplifySymbols() {
        for (badge, leg) in zip(badges, segments) where leg.type == nil {
            badge.apply(leg.name, type: nil, cancelled: isCancelled, content: .symbol)
        }
        guard !fits else { return }
        for (badge, leg) in zip(badges, segments) where leg.type != nil {
            badge.apply(leg.name, type: leg.type, cancelled: isCancelled, content: .text)
        }
    }

    private func shortenLongLabels() {
        for (badge, leg) in zip(badges, segments) where leg.type != nil && leg.name.count > 5 {
            let prefix = leg.name.prefix(while: \.isLetter)
            if !prefix.isEmpty && prefix.count <= 4 && prefix.count < leg.name.count {
                badge.apply(String(prefix), type: leg.type, cancelled: isCancelled, content: .text)
            }
        }
    }

    private func summarize() {
        // A walk at either end must not turn a long journey into “walk … walk”.
        let rides = segments.filter { $0.type != nil }
        if segments.count > 3, rides.count >= 2, let first = rides.first, let last = rides.last {
            setCount(3)
            badges[0].apply(first.name, type: first.type, cancelled: isCancelled, content: .text)
            badges[1].apply("…", type: nil, content: .text)
            badges[2].apply(last.name, type: last.type, cancelled: isCancelled, content: .text)
            if !fits {
                badges[0].apply(first.name, type: first.type, cancelled: isCancelled, content: .symbol)
                badges[2].apply(last.name, type: last.type, cancelled: isCancelled, content: .symbol)
            }
        } else {
            for (badge, leg) in zip(badges, segments) {
                badge.apply(leg.name, type: leg.type, cancelled: isCancelled, content: .symbol)
            }
        }
    }

    private func sizeSegments() {
        guard badges.count == segments.count else {
            let gap = badges[1].widthAnchor.constraint(equalToConstant: badges[1].minimumWidth)
            let ends = badges[0].widthAnchor.constraint(equalTo: badges[2].widthAnchor)
            gap.priority = .init(998)
            ends.priority = .defaultHigh
            proportions = [gap, ends]
            NSLayoutConstraint.activate(proportions)
            return
        }
        guard let longest = segments.indices.max(by: { segments[$0].minutes < segments[$1].minutes }) else { return }
        for index in segments.indices where index != longest {
            let scale = CGFloat(max(1, segments[index].minutes)) / CGFloat(max(1, segments[longest].minutes))
            let width = badges[index].widthAnchor.constraint(equalTo: badges[longest].widthAnchor, multiplier: scale)
            width.priority = .defaultHigh
            proportions.append(width)
        }
        NSLayoutConstraint.activate(proportions)
    }

    nonisolated deinit {}
}

#Preview("Moers to Aachen", traits: .fixedLayout(width: 342, height: 24)) {
    let strip = TripRouteStrip()
    strip.apply([
        .init(name: "912", type: .cityBus, minutes: 9), .init(name: "RB31", type: .regionalTrain, minutes: 18),
        .init(name: "RE1", type: .regionalTrain, minutes: 105), .init(name: "5 Min.", type: nil, minutes: 5),
        .init(name: "51", type: .cityBus, minutes: 5), .init(name: "55", type: .cityBus, minutes: 1)
    ], cancelled: false, width: 342)
    return strip
}
