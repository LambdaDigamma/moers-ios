#if os(iOS)
import Core
import UIKit

final class RadioStationCell: UICollectionViewListCell {
    private let headline = UILabel.radio(.title2, color: .white, bold: true)
    private let subtitle = UILabel.radio(.subheadline, color: .white)
    private let icon = UIImageView()
    private let background = RadioSignalView()
    private lazy var labels = UIStackView.radio([headline, subtitle], spacing: 3)
    private lazy var row = UIStackView.radio([labels, icon], axis: .horizontal, spacing: 14)

    override init(frame: CGRect) {
        super.init(frame: frame)
        var style = UIBackgroundConfiguration.clear()
        style.customView = background
        backgroundConfiguration = style
        contentView.directionalLayoutMargins = .init(top: 22, leading: 22, bottom: 22, trailing: 19)
        contentView.pinRadioContent(row, to: contentView.layoutMarginsGuide)
        row.alignment = .center
        icon.tintColor = .white
        icon.contentMode = .scaleAspectFit
        icon.preferredSymbolConfiguration = .init(pointSize: 44, weight: .medium)
        icon.widthAnchor.constraint(equalToConstant: 48).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 48).isActive = true
        isAccessibilityElement = true
        accessibilityIdentifier = "radio.live"
        accessibilityTraits = [.button, .startsMediaSession]
        configurationUpdateHandler = { cell, state in cell.contentView.alpha = state.isHighlighted ? 0.65 : 1 }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(current: RadioBroadcast?, status: RadioPlayer.Status?) {
        let title = current?.title ?? "Radio K.W."
        headline.text = title
        let detail = current == nil
            ? String(localized: "Live stream", bundle: .module)
            : String(localized: "Community radio live on Radio K.W.", bundle: .module)
        switch status {
        case .buffering: subtitle.text = String(localized: "Connecting…", bundle: .module)
        case .playing: subtitle.text = current == nil ? String(localized: "Playing live", bundle: .module) : detail
        case .failed: subtitle.text = String(localized: "Connection failed. Try again.", bundle: .module)
        default: subtitle.text = detail
        }
        let symbol = status == .failed ? "arrow.clockwise.circle.fill" : (status?.isActive == true ? "stop.circle.fill" : "play.circle.fill")
        icon.image = UIImage(systemName: symbol)
        accessibilityLabel = [current?.title, status.action("Radio K.W.", live: true)].compactMap { $0 }.joined(separator: ", ")
        accessibilityValue = subtitle.text
    }

    nonisolated deinit {}
}

#Preview("Radio K.W.", traits: .fixedLayout(width: 350, height: 100)) {
    let cell = RadioStationCell()
    cell.configure(current: nil, status: nil)
    return cell
}
#endif
