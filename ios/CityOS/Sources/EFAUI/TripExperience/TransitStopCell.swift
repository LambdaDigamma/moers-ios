import EFAAPI
import UIKit

final class TransitStopCell: UICollectionViewListCell {
    typealias Position = TransitTimelineView.Position

    private let name = UILabel.transit(.body)
    private let platform = UILabel.transit(.footnote, color: .secondaryLabel)
    private let time = UILabel.transit(.body, digits: true)
    private let planned = UILabel.transit(.caption1, color: .secondaryLabel)
    private let times = UIStackView()
    private lazy var station = UIStackView.transit([name, platform], spacing: 2)
    private lazy var timeline = TransitTimelineView(leading: times, content: station, centeredOn: name)
    private var detail: String?
    private var compactPlatform: String?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityTraits = .staticText
        name.lineBreakMode = .byWordWrapping
        name.setContentCompressionResistancePriority(.init(740), for: .horizontal)
        name.setContentHuggingPriority(.init(240), for: .horizontal)
        platform.setContentCompressionResistancePriority(.init(999), for: .horizontal)
        platform.setContentHuggingPriority(.init(999), for: .horizontal)
        times.addArrangedSubview(time)
        times.addArrangedSubview(planned)
        for label in [time, planned] {
            label.numberOfLines = 1
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.85
        }
        contentView.directionalLayoutMargins = .init(top: 0, leading: 20, bottom: 0, trailing: 20)
        contentView.pinTransitContent(timeline, to: contentView.layoutMarginsGuide)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TransitStopCell, _) in cell.updateLayout() }
        updateLayout()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func updateLayout() {
        let large = traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        times.spacing = large ? 8 : 1
        times.axis = large ? .horizontal : .vertical
        times.alignment = large ? .firstBaseline : .leading

        let inline = !large && compactPlatform != nil
        station.axis = inline ? .horizontal : .vertical
        station.alignment = inline ? .firstBaseline : .fill
        station.spacing = inline ? 6 : 2
        platform.numberOfLines = inline ? 1 : 0
        platform.text = inline ? compactPlatform : detail
        platform.isHidden = platform.text == nil
    }

    func apply(name title: String, position: Position, color: UIColor, emphasized: Bool, detail: String? = nil,
               compactPlatform: String? = nil, expected: Date? = nil, scheduled: Date? = nil, cancelled: Bool = false, platformChanged: Bool = false) {
        let changed = expected != nil && scheduled != nil && scheduled != expected && !cancelled
        let hasTimes = expected != nil || scheduled != nil
        let isEndpoint = position == .start || position == .end
        timeline.apply(position: position, color: cancelled ? .systemGray3 : color, emphasized: emphasized || isEndpoint,
                       padding: emphasized || isEndpoint ? 11 : 6, hasTimes: hasTimes)
        name.text = title
        name.font = .preferredFont(forTextStyle: emphasized || isEndpoint ? .headline : .subheadline, compatibleWith: traitCollection)
        name.textColor = cancelled ? .secondaryLabel : .label
        let status = cancelled ? String(localized: "Stop cancelled", bundle: .module) : detail
        self.detail = status
        self.compactPlatform = cancelled ? nil : compactPlatform
        let boarding = position == .start && compactPlatform != nil
        platform.font = .preferredFont(forTextStyle: boarding ? .subheadline : .footnote, compatibleWith: traitCollection)
        platform.textColor = platformChanged || cancelled ? .systemRed : (boarding ? .label : .secondaryLabel)
        updateLayout()
        let actualTime = TransitFormat.time(cancelled ? scheduled : expected ?? scheduled)
        time.attributedText = NSAttributedString(string: actualTime, attributes: cancelled ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue] : [:])
        time.textColor = changed ? .systemRed : (emphasized && !cancelled ? .label : .secondaryLabel)
        let font = UIFont.monospacedDigitSystemFont(ofSize: emphasized ? 17 : 15, weight: emphasized ? .semibold : .regular)
        time.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: font, compatibleWith: traitCollection)
        planned.isHidden = !changed
        planned.attributedText = NSAttributedString(string: TransitFormat.time(scheduled), attributes: [.strikethroughStyle: NSUnderlineStyle.single.rawValue])
        let scheduledTime = changed ? String(localized: "Scheduled \(TransitFormat.time(scheduled))", bundle: .module) : nil
        accessibilityLabel = [title, status, hasTimes ? time.text : nil, scheduledTime].compactMap { $0 }.joined(separator: ", ")
    }

    nonisolated deinit {}
}

#Preview("Boarding") {
    let cell = TransitStopCell()
    cell.apply(name: "Moers Steinschen", position: .start, color: .systemBlue, emphasized: true, detail: "Steig 3", compactPlatform: "St. 3", expected: .now)
    return cell
}
