import EFAAPI
import UIKit

final class TransitHeadingCell: UICollectionViewListCell {
    private let title = UILabel.transit(.title2)
    private let detail = UILabel.transit(.subheadline, color: .secondaryLabel)
    private let duration = UILabel.transit(.body, color: .secondaryLabel)
    private let badge = TransitLineBadge()
    private let heading = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityTraits = .header
        title.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .systemFont(ofSize: 22, weight: .bold))
        title.setContentHuggingPriority(.defaultLow, for: .horizontal)
        duration.textAlignment = .right
        duration.setContentHuggingPriority(.init(999), for: .horizontal)
        duration.setContentCompressionResistancePriority(.init(999), for: .horizontal)
        heading.addArrangedSubview(badge)
        heading.addArrangedSubview(title)
        heading.addArrangedSubview(duration)
        let content = UIStackView.transit([heading, detail], spacing: 5)
        contentView.directionalLayoutMargins = .init(top: 14, leading: 20, bottom: 9, trailing: 20)
        contentView.pinTransitContent(content, to: contentView.layoutMarginsGuide)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TransitHeadingCell, _) in cell.adapt() }
        adapt()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func adapt() {
        let vertical = traitCollection.preferredContentSizeCategory >= .extraExtraLarge
        heading.axis = vertical ? .vertical : .horizontal
        heading.alignment = vertical ? .leading : .center
        heading.spacing = vertical ? 6 : 12
    }

    func apply(trip: CachedEFATrip, saved: Bool) {
        badge.isHidden = true
        duration.isHidden = trip.response.route == nil
        accessibilityIdentifier = "transit.details.summary"
        if let route = trip.response.route {
            let summary = TripSummary(route: route)
            title.text = summary.times
            duration.text = summary.duration
            let date = route.targetStartDate.map(TransitFormat.day)
            var text = [date, summary.changes, summary.cancelled ? summary.status : nil].compactMap { $0 }.joined(separator: " · ")
            if saved, let date = trip.response.updatedAt {
                let when = "\(TransitFormat.day(date)) · \(TransitFormat.time(date))"
                text += "\n" + String(localized: "Saved timetable from \(when)", bundle: .module)
            }
            detail.text = text
            detail.textColor = summary.cancelled ? .systemRed : .secondaryLabel
        } else {
            title.text = "\(TransitName.display(trip.request.origin.name)) → \(TransitName.display(trip.request.destination.name))"
            detail.text = nil
        }
        detail.isHidden = detail.text == nil
        accessibilityLabel = [title.text, duration.text, detail.text].compactMap { $0 }.joined(separator: ", ")
    }

    func apply(departure: DepartureRow, calls: [ITDPoint], stop: String, showsFullLine: Bool) {
        badge.isHidden = false
        badge.apply(departure.line, type: departure.type)
        title.text = departure.direction
        duration.isHidden = true
        detail.textColor = departure.isCancelled ? .systemRed : .secondaryLabel
        if departure.isCancelled {
            detail.text = [departure.status, stop, departure.time].compactMap { $0 }.joined(separator: " · ")
        } else if calls.isEmpty {
            detail.text = [stop, departure.platform, departure.time].compactMap { $0 }.joined(separator: " · ")
        } else {
            let count = String(localized: "\(calls.count) stops", bundle: .module)
            if let start = departure.expected, let end = calls.last?.estimatedArrival, end >= start {
                detail.text = "\(count) · \(TransitFormat.duration(Int(end.timeIntervalSince(start) / 60)))"
            } else {
                detail.text = count
            }
        }
        if showsFullLine {
            detail.text = [detail.text, String(localized: "Full line", bundle: .module)].compactMap { $0 }.joined(separator: "\n")
        }
        detail.isHidden = detail.text == nil
        accessibilityIdentifier = "transit.line.summary"
        accessibilityLabel = [badge.accessibilityLabel, title.text, detail.text].compactMap { $0 }.joined(separator: ", ")
    }

    nonisolated deinit {}
}
