import EFAAPI
import UIKit

extension TransportType {
    var isBus: Bool {
        switch self {
        case .cityBus, .regionalBus, .rapidBus, .onCallBus, .communityBus, .railReplacementService: true
        default: false
        }
    }

    var symbolName: String {
        if isBus { return "bus.fill" }
        switch self {
        case .plane: return "airplane"
        case .cableCar, .suspensionRailway: return "cablecar.fill"
        case .subway, .metro, .tram: return "tram.fill"
        default: return "train.side.front.car"
        }
    }

    /// Use matching mode colors for detailed departures, journey summaries and maps.
    var routeColor: UIColor {
        switch self {
        case .suburbanRailway: UIColor(red: 0.02, green: 0.45, blue: 0.29, alpha: 1)
        case .subway, .tram, .metro: UIColor(red: 0.39, green: 0.26, blue: 0.75, alpha: 1)
        case .train, .regionalTrain, .nationalTrain, .internationalTrain, .highSpeedTrain, .shuttleTrain:
            UIColor(red: 0.77, green: 0.11, blue: 0.23, alpha: 1)
        default: UIColor(red: 0.05, green: 0.36, blue: 0.74, alpha: 1)
        }
    }
}

extension ITDPartialRoute {
    var lineName: String {
        let line = meansOfTransport
        let name = [line.symbol, line.shortName, line.name].first { !$0.isEmpty } ?? line.motType?.localizedName ?? ""
        return TransitName.line(name)
    }

    var startPoint: ITDPoint? { points.usageDeparture ?? points.first }
    var endPoint: ITDPoint? { points.usageArrival ?? points.last }
}

extension ITDPoint {
    /// Some bus operators supply the bay only in platform, as on departure boards.
    func displayPlatform(for type: TransportType?) -> String? {
        guard let type else { return nil }
        let name = platformName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return name }
        guard type.isBus, let bay = platform?.trimmingCharacters(in: .whitespacesAndNewlines),
              !bay.isEmpty, bay != "0" else { return nil }
        return bay
    }

    var scheduled: Date? { targetDateTime?.parsedDate ?? dateTime.parsedDate }
    var expected: Date? { dateTime.parsedDate ?? scheduled }
}

extension UIButton {
    // When Dynamic Type changes, update the configuration as well as the label.
    // Otherwise a multiline button can keep its previous intrinsic height.
    func setTransitTitleStyle(_ style: UIFont.TextStyle, for traits: UITraitCollection) {
        let font = UIFont.preferredFont(forTextStyle: style, compatibleWith: traits)
        configuration?.titleTextAttributesTransformer = .init { incoming in
            var attributes = incoming
            attributes.font = font
            return attributes
        }
        invalidateIntrinsicContentSize()
    }
}

extension UILabel {
    static func transit(_ style: UIFont.TextStyle, color: UIColor = .label, digits: Bool = false) -> UILabel {
        let label = UILabel()
        let font = UIFont.preferredFont(forTextStyle: style)
        if digits {
            let defaultSize = UIFont.preferredFont(forTextStyle: style, compatibleWith: .init(preferredContentSizeCategory: .large)).pointSize
            label.font = UIFontMetrics(forTextStyle: style).scaledFont(for: .monospacedDigitSystemFont(ofSize: defaultSize, weight: .semibold))
        } else {
            label.font = font
        }
        label.numberOfLines = 0
        label.setContentCompressionResistancePriority(.init(999), for: .vertical)
        label.textColor = color
        label.adjustsFontForContentSizeCategory = true
        return label
    }
}

extension UIView {
    func pinTransitContent(_ content: UIView, to guide: UILayoutGuide) {
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            content.topAnchor.constraint(equalTo: guide.topAnchor),
            content.bottomAnchor.constraint(equalTo: guide.bottomAnchor)
        ])
    }
}

extension UIStackView {
    static func transit(_ views: [UIView], axis: NSLayoutConstraint.Axis = .vertical, spacing: CGFloat = 4) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.axis = axis
        stack.spacing = spacing
        return stack
    }
}
