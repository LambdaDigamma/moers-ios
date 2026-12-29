import Events
import UIKit

/// The same event is available from the photo carousel and the chronological list.
final class EventSummaryView: UIStackView {
    private let titleLabel = UILabel()
    private let dateLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let metadataLabel = UILabel()
    private let favorite = UIImageView(image: UIImage(systemName: "heart.fill"))
    private let spotlight: Bool

    init(spotlight: Bool) {
        self.spotlight = spotlight
        super.init(frame: .zero)
        axis = .vertical
        spacing = 3

        titleLabel.font = .mmEventPreferredFont(forTextStyle: spotlight ? .title3 : .headline, weight: .semibold)
        dateLabel.font = .mmEventPreferredFont(forTextStyle: .subheadline, weight: .semibold)
        subtitleLabel.font = .preferredFont(forTextStyle: .subheadline)
        metadataLabel.font = .preferredFont(forTextStyle: .footnote)
        for label in [titleLabel, dateLabel, subtitleLabel, metadataLabel] {
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
            label.lineBreakMode = .byWordWrapping
            label.textColor = label === titleLabel ? .label : .secondaryLabel
        }
        favorite.tintColor = .systemRed
        favorite.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .subheadline)
        favorite.setContentCompressionResistancePriority(.required, for: .horizontal)
        favorite.setContentHuggingPriority(.required, for: .horizontal)
        let titleRow = UIStackView(arrangedSubviews: [titleLabel, favorite])
        titleRow.alignment = .firstBaseline
        titleRow.spacing = 8

        if spotlight { addArrangedSubview(dateLabel) }
        addArrangedSubview(titleRow)
        addArrangedSubview(subtitleLabel)
        if !spotlight { addArrangedSubview(metadataLabel) }
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(_ event: Event, in cell: UICollectionViewCell, calendar: Calendar, showsDayBadge: Bool = false) {
        let date = EventFormatter.dateRange(for: event, calendar: calendar)
        let place = EventFormatter.location(for: event)
        let time = showsDayBadge ? EventPresentation.dateRange(for: event, calendar: calendar, includesStartDay: false) : date
        let attendance = event.resolvedAttendanceMode == EventAttendanceMode.offline.rawValue && place != nil
            ? nil : event.attendanceTitle
        let info = [event.category, attendance, event.extras?.isFree == true ? String(localized: "Free") : nil]
        let subtitle = spotlight ? [place ?? event.category ?? attendance] : [time, place]
        let liked = EventDetailsViewModel.isLiked(id: event.id)

        titleLabel.text = event.name
        favorite.isHidden = !liked
        dateLabel.text = date
        dateLabel.isHidden = date == nil
        set(subtitle, on: subtitleLabel)
        set(info, on: metadataLabel)

        cell.isAccessibilityElement = true
        cell.accessibilityIdentifier = "events.\(spotlight ? "spotlight" : "event").\(event.id)"
        cell.accessibilityTraits = .button
        cell.accessibilityLabel = ([event.name, date, place] + info).compactMap { $0 }.joined(separator: ", ")
        cell.accessibilityValue = liked ? String(localized: "Favorite") : nil
    }

    private func set(_ parts: [String?], on label: UILabel) {
        let text = parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        label.text = text
        label.isHidden = text.isEmpty
    }

    func fittingHeight(in content: UIView, width: CGFloat) -> CGFloat {
        // The title shares its row with an optional heart. Measure after that row has its final width.
        content.bounds.size.width = width
        content.setNeedsLayout()
        content.layoutIfNeeded()
        for label in [titleLabel, dateLabel, subtitleLabel, metadataLabel] where label.superview != nil && !label.isHidden {
            label.preferredMaxLayoutWidth = label.bounds.width
        }
        let size = content.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        return ceil(size.height)
    }

    nonisolated deinit {}
}
