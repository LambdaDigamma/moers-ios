#if os(iOS)
import AVKit
import Combine
import UIKit

/// A single transport for every tab. UIKit supplies the glass, placement and safe area.
public final class RadioPlayerBar: UIView {
    public var onVisibilityChange: (() -> Void)?
    public private(set) var hasTrack = false

    private let player: RadioPlayer
    private weak var presenter: UIViewController?
    private let artwork = RadioArtwork(cornerRadius: 6)
    private let title = UILabel.radio(.subheadline, bold: true)
    private let source = UILabel.radio(.footnote)
    private let open = UIButton(type: .custom)
    private let toggle = UIButton(type: .system)
    private let nextButton = UIButton(type: .system)
    private let route = AVRoutePickerView()
    private var subscription: AnyCancellable?

    public convenience init(presenter: UIViewController) {
        self.init(presenter: presenter, player: .shared)
    }

    init(presenter: UIViewController?, player: RadioPlayer) {
        self.presenter = presenter
        self.player = player
        super.init(frame: .zero)
        accessibilityIdentifier = "radio.bar"
        insetsLayoutMarginsFromSafeArea = false
        configureOpenButton()
        configureTransport()
        let stack = UIStackView.radio([open, toggle, nextButton, route], axis: .horizontal, spacing: 0)
        directionalLayoutMargins = .init(top: 0, leading: 14, bottom: 0, trailing: 8)
        pinRadioContent(stack, to: layoutMarginsGuide)

        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (bar: RadioPlayerBar, _) in
            bar.adapt(to: bar.player.playback)
        }
        if #available(iOS 26, *) {
            registerForTraitChanges([UITraitTabAccessoryEnvironment.self]) { (bar: RadioPlayerBar, _) in
                bar.adapt(to: bar.player.playback)
            }
        } else {
            backgroundColor = .secondarySystemGroupedBackground
            layer.cornerCurve = .continuous
            layer.cornerRadius = 16
        }
        subscription = player.$playback.sink { [weak self] in self?.render($0) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func configureOpenButton() {
        for label in [title, source] {
            label.numberOfLines = 1
            label.maximumContentSizeCategory = .accessibilityMedium
            label.lineBreakMode = .byTruncatingTail
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        }
        source.maximumContentSizeCategory = .extraExtraLarge
        let labels = UIStackView.radio([title, source], spacing: 0)
        let description = UIStackView.radio([artwork, labels], axis: .horizontal, spacing: 9)
        description.isUserInteractionEnabled = false
        description.alignment = .center
        description.translatesAutoresizingMaskIntoConstraints = false
        open.addSubview(description)
        open.accessibilityIdentifier = "radio.bar.open"
        open.addAction(UIAction { [weak self] _ in
            guard let self, let presenter = self.presenter, let track = self.player.playback?.track else { return }
            RadioDetailViewController.present(.track(track), player: self.player, from: presenter)
        }, for: .touchUpInside)
        let stop = String(localized: "Close player", bundle: .module)
        open.menu = UIMenu(children: [
            UIAction(title: stop, image: UIImage(systemName: "xmark.circle")) { [weak player] _ in player?.stop() }
        ])
        open.accessibilityCustomActions = [UIAccessibilityCustomAction(name: stop) { [weak player] _ in
            player?.stop()
            return true
        }]
        // Side tabs size the accessory to fit its contents. Keep the title readable when
        // the connection status changes, but let it shrink before either transport button.
        let preferredWidth = open.widthAnchor.constraint(greaterThanOrEqualToConstant: 180)
        preferredWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            preferredWidth,
            artwork.widthAnchor.constraint(equalToConstant: 32),
            artwork.heightAnchor.constraint(equalToConstant: 32),
            description.leadingAnchor.constraint(equalTo: open.leadingAnchor),
            description.trailingAnchor.constraint(equalTo: open.trailingAnchor, constant: -4),
            description.centerYAnchor.constraint(equalTo: open.centerYAnchor)
        ])
    }

    private func configureTransport() {
        for button in [toggle, nextButton] {
            button.widthAnchor.constraint(equalToConstant: 44).radioPreferred.isActive = true
            button.tintColor = .label
            button.setPreferredSymbolConfiguration(.init(pointSize: 18, weight: .semibold), forImageIn: .normal)
            button.accessibilityTraits.insert(.startsMediaSession)
        }
        toggle.accessibilityIdentifier = "radio.bar.toggle"
        toggle.addAction(UIAction { [weak player] _ in
            if let track = player?.playback?.track { player?.toggle(track) }
        }, for: .touchUpInside)
        nextButton.setImage(UIImage(systemName: "forward.fill"), for: .normal)
        nextButton.accessibilityLabel = String(localized: "Next recording", bundle: .module)
        nextButton.accessibilityIdentifier = "radio.bar.next"
        nextButton.addAction(UIAction { [weak player] _ in player?.playNext() }, for: .touchUpInside)
        route.widthAnchor.constraint(equalToConstant: 44).radioPreferred.isActive = true
        route.tintColor = .label
        route.activeTintColor = .systemPink
    }

    fileprivate func render(_ playback: RadioPlayer.Playback?) {
        if let playback {
            let track = playback.track
            let status: RadioPlayer.Status? = playback.status
            let live = track == .live
            artwork.display(track.artwork, width: 48, station: live)
            title.text = track.title
            switch status {
            case .failed: source.text = String(localized: "Playback failed. Try again.", bundle: .module)
            case .buffering: source.text = String(localized: "Connecting…", bundle: .module)
            default: source.text = track.source
            }
            open.accessibilityLabel = playback.status == .playing
                ? String(localized: "Now playing: \(track.title)", bundle: .module)
                : track.title
            open.accessibilityValue = source.text
            toggle.accessibilityLabel = status.action(track.title, live: live)
            toggle.setImage(UIImage(systemName: status.symbol(live: live)), for: .normal)
            adapt(to: playback)
        } else {
            artwork.cancel()
        }
        let visible = playback != nil
        guard visible != hasTrack else { return }
        hasTrack = visible
        onVisibilityChange?()
    }

    private func adapt(to playback: RadioPlayer.Playback?) {
        var inline = false
        if #available(iOS 26, *) { inline = traitCollection.tabAccessoryEnvironment == .inline }
        source.isHidden = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let hasNext = playback?.track.next != nil
        nextButton.isHidden = inline || !hasNext
        route.isHidden = inline || hasNext
    }

    nonisolated deinit {}
}

#Preview("Mini player", traits: .fixedLayout(width: 290, height: 48)) {
    let bar = RadioPlayerBar(presenter: nil, player: RadioPlayer())
    bar.render(.init(track: .live, status: .playing))
    return bar
}
#endif
