import UIKit

final class TransitTransferCell: UICollectionViewListCell {
    private let time = UILabel.transit(.footnote, color: .secondaryLabel)
    private let instruction = UILabel.transit(.footnote, color: .secondaryLabel)
    private let icon = UIImageView()
    private lazy var timeline = TransitTimelineView(leading: time, content: instruction, connector: icon)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundConfiguration = .clear()
        isAccessibilityElement = true
        accessibilityIdentifier = "transit.transfer"
        accessibilityTraits = .staticText
        contentView.directionalLayoutMargins = .init(top: 0, leading: 20, bottom: 0, trailing: 20)
        contentView.pinTransitContent(timeline, to: contentView.layoutMarginsGuide)
        icon.preferredSymbolConfiguration = .init(textStyle: .footnote)
        icon.contentMode = .scaleAspectFit
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ transfer: TransitTransfer) {
        timeline.apply(position: .transfer, color: .clear, emphasized: false, padding: 11)
        let symbol = transfer.walk > 0 ? "figure.walk" : "arrow.triangle.swap"
        icon.image = UIImage(systemName: transfer.atRisk ? "exclamationmark.triangle.fill" : symbol)
        icon.tintColor = transfer.atRisk ? .systemRed : .secondaryLabel
        let minutes = transfer.minutes
        time.text = minutes >= 0 ? TransitFormat.compactDuration(minutes) : nil
        instruction.text = transfer.instruction
        instruction.textColor = icon.tintColor
        accessibilityLabel = [time.text, instruction.text].compactMap { $0 }.joined(separator: ", ")
    }

    nonisolated deinit {}
}

#Preview("Change platforms") {
    let cell = TransitTransferCell()
    cell.apply(.init(minutes: 9, walk: 3))
    return cell
}
