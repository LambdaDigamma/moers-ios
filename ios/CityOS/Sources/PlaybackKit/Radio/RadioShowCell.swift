#if os(iOS)
import Core
import UIKit

final class RadioShowCell: UICollectionViewListCell {
    private let artwork = RadioArtwork(cornerRadius: 9)
    private let headline = UILabel.radio(.subheadline, bold: true)
    private let detail = UILabel.radio(.footnote, color: .secondaryLabel)
    private let play = UIButton(type: .system)
    private lazy var labels = UIStackView.radio([headline, detail], spacing: 5)
    private lazy var row = UIStackView.radio([artwork, labels], axis: .horizontal, spacing: 13)
    private var onPlay: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.directionalLayoutMargins = .init(top: 14, leading: 16, bottom: 14, trailing: 12)
        contentView.pinRadioContent(row, to: contentView.layoutMarginsGuide)
        labels.setContentHuggingPriority(.defaultLow, for: .horizontal)
        artwork.widthAnchor.constraint(equalToConstant: 78).isActive = true
        artwork.heightAnchor.constraint(equalToConstant: 58).isActive = true
        play.widthAnchor.constraint(equalToConstant: 44).isActive = true
        play.heightAnchor.constraint(equalToConstant: 44).isActive = true
        play.addAction(UIAction { [weak self] _ in self?.onPlay?() }, for: .touchUpInside)
        play.accessibilityIdentifier = "radio.episode.play"
        play.accessibilityTraits.insert(.startsMediaSession)
        isAccessibilityElement = true
        accessibilityTraits = .button
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: RadioShowCell, _) in cell.adapt() }
        adapt()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func prepareForReuse() {
        super.prepareForReuse()
        artwork.cancel()
        onPlay = nil
    }

    private func adapt() {
        let large = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        row.axis = large ? .vertical : .horizontal
        row.alignment = large ? .leading : .center
        row.spacing = large ? 8 : 13
    }

    func configure(_ show: RadioBroadcast) {
        headline.text = show.title
        detail.text = RadioFormat.schedule(show)
        artwork.display(RadioFormat.programmeURL(show.attach), width: 100)
        accessories = [.disclosureIndicator()]
        accessibilityIdentifier = "radio.programme.\(show.id)"
        accessibilityLabel = "\(show.title), \(detail.text ?? "")"
        accessibilityCustomActions = nil
        onPlay = nil
    }

    func configure(_ episode: RadioEpisode, status: RadioPlayer.Status?, playAction: @escaping () -> Void) {
        headline.text = episode.title
        switch status {
        case .failed: detail.text = String(localized: "Playback failed. Try again.", bundle: .module)
        case .buffering: detail.text = String(localized: "Connecting…", bundle: .module)
        default: detail.text = RadioFormat.episode(episode)
        }
        artwork.display(episode.artwork, width: 100)
        onPlay = playAction
        let label = status.action(episode.title, live: false)
        play.accessibilityLabel = label
        var style = UIButton.Configuration.plain()
        style.baseForegroundColor = .systemPink
        style.image = UIImage(systemName: status == .failed ? "arrow.clockwise.circle.fill" : (status?.isActive == true ? "pause.circle.fill" : "play.circle.fill"))
        style.preferredSymbolConfigurationForImage = .init(pointSize: 28, weight: .regular)
        style.contentInsets = .zero
        play.configuration = style
        accessories = [.customView(configuration: .init(customView: play, placement: .trailing()))]
        accessibilityIdentifier = "radio.episode.\(episode.id)"
        accessibilityLabel = "\(episode.title), \(detail.text ?? "")"
        accessibilityCustomActions = [UIAccessibilityCustomAction(name: label) { [weak self] _ in
            self?.onPlay?()
            return true
        }]
    }

    nonisolated deinit {}
}

#Preview("Programme", traits: .fixedLayout(width: 350, height: 100)) {
    let cell = RadioShowCell()
    cell.configure(RadioBroadcast(id: 1, uid: "preview", title: "Was ist los im Kreis Wesel?", startsAt: .now, endsAt: .now.addingTimeInterval(3120)))
    return cell
}
#endif
