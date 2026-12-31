import EFAAPI
import UIKit

final class DepartureBoardCell: UICollectionViewListCell {
    private let name = UIButton(configuration: .plain())
    private let options = UIButton(configuration: .plain())
    private let notice = UIButton(configuration: .plain())
    private let stack = UIStackView()
    private let rows = [DepartureBoardRow(), DepartureBoardRow(), DepartureBoardRow()]
    var onOpen: (() -> Void)?
    var onRetry: (() -> Void)?
    var onSelect: ((DepartureRow) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = false
        stack.axis = .vertical
        // The grouped list already insets the card. Only the rows inset their content.
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
        configureHeader()
        configureNotice()
        for row in rows {
            row.onOpen = { [weak self] value in self?.onSelect?(value) }
            stack.addArrangedSubview(row)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func preferredLayoutAttributesFitting(_ attributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        for row in rows { row.adapt(width: attributes.size.width) }
        return super.preferredLayoutAttributesFitting(attributes)
    }

    private func configureHeader() {
        name.configuration?.baseForegroundColor = .label
        name.configuration?.imageColorTransformer = .init { _ in .tertiaryLabel }
        name.configuration?.subtitleTextAttributesTransformer = .init { incoming in
            var attributes = incoming
            attributes.foregroundColor = .secondaryLabel
            attributes.font = .preferredFont(forTextStyle: .footnote)
            return attributes
        }
        name.configuration?.image = UIImage(systemName: "chevron.forward")
        name.configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .caption1, scale: .small)
        name.configuration?.imagePlacement = .trailing
        name.configuration?.imagePadding = 6
        name.configuration?.titleLineBreakMode = .byWordWrapping
        name.configuration?.contentInsets = .init(top: 11, leading: 20, bottom: 11, trailing: 0)
        name.configuration?.titleTextAttributesTransformer = .init { incoming in
            var attributes = incoming
            attributes.font = .preferredFont(forTextStyle: .headline)
            return attributes
        }
        name.contentHorizontalAlignment = .leading
        name.addAction(UIAction { [weak self] _ in self?.onOpen?() }, for: .primaryActionTriggered)
        name.accessibilityHint = String(localized: "Show all departures", bundle: .module)
        name.accessibilityTraits.insert(.header)
        options.showsMenuAsPrimaryAction = true
        options.configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .body)
        options.maximumContentSizeCategory = .extraExtraExtraLarge
        options.configuration?.contentInsets = .init(top: 0, leading: 0, bottom: 0, trailing: 12)
        options.accessibilityLabel = String(localized: "Stop options", bundle: .module)
        let header = UIStackView.transit([name, options], axis: .horizontal, spacing: 4)
        options.widthAnchor.constraint(equalToConstant: 56).isActive = true
        options.heightAnchor.constraint(greaterThanOrEqualToConstant: 46).isActive = true
        stack.addArrangedSubview(header)
    }

    private func configureNotice() {
        notice.configuration?.baseForegroundColor = .secondaryLabel
        notice.configuration?.imagePadding = 7
        notice.configuration?.titleLineBreakMode = .byWordWrapping
        notice.configuration?.contentInsets = .init(top: 12, leading: 20, bottom: 12, trailing: 20)
        notice.contentHorizontalAlignment = .leading
        notice.accessibilityIdentifier = "transit.board.status"
        notice.addAction(UIAction { [weak self] _ in self?.onRetry?() }, for: .primaryActionTriggered)
        stack.addArrangedSubview(notice)
    }

    func apply(_ board: StopDepartureViewModel, menu: UIMenu) {
        let filter = board.filterDescription
        name.configuration?.title = board.stop.displayName
        name.configuration?.subtitle = filter
        name.accessibilityIdentifier = "transit.board.stop.\(board.stop.transitID)"
        name.accessibilityLabel = board.stop.displayName
        let date = board.updatedAt.map { String(localized: "Updated at \(TransitFormat.time($0))", bundle: .module) }
        name.accessibilityValue = [filter, date].compactMap { $0 }.joined(separator: ", ")
        options.configuration?.image = UIImage(systemName: filter == nil ? "ellipsis.circle" : "line.3.horizontal.decrease.circle.fill")
        options.configuration?.baseForegroundColor = filter == nil ? .secondaryLabel : .label
        options.accessibilityIdentifier = "transit.board.options.\(board.stop.transitID)"
        options.accessibilityValue = filter
        options.menu = menu
        let values = board.visibleIDs.prefix(rows.count).compactMap { board.departures[$0] }
        for (index, row) in rows.enumerated() {
            if index < values.count { row.apply(values[index], stale: board.failed) }
            row.isHidden = index >= values.count
        }
        notice.isHidden = !board.failed && !values.isEmpty
        notice.configuration?.image = board.failed ? UIImage(systemName: "arrow.clockwise") : nil
        notice.configuration?.subtitle = board.failed ? date : nil
        notice.isUserInteractionEnabled = board.failed
        notice.accessibilityTraits = board.failed ? .button : .staticText
        if board.failed {
            notice.configuration?.title = String(localized: "Couldn’t update departures", bundle: .module)
            notice.accessibilityHint = String(localized: "Tap to try again", bundle: .module)
        } else {
            notice.accessibilityHint = nil
            notice.configuration?.title = board.updatedAt == nil
                ? String(localized: "Loading departures…", bundle: .module)
                : String(localized: "No upcoming departures", bundle: .module)
        }
    }

    nonisolated deinit {}
}

#Preview("Departure board", traits: .fixedLayout(width: 390, height: 245)) {
    let board = StopDepartureViewModel(service: EFAAPI.StaticTransitService())
    let cell = DepartureBoardCell()
    cell.apply(board, menu: UIMenu(children: []))
    Task {
        await board.refresh()
        cell.apply(board, menu: UIMenu(children: []))
    }
    return cell
}
