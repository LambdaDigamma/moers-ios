#if os(iOS)
import Combine
import UIKit

final class RadioTransportView: UIView {
    private let player: RadioPlayer
    private let track: RadioTrack
    private let slider = UISlider()
    private let elapsed = UILabel.radio(.caption1, color: .secondaryLabel)
    private let remaining = UILabel.radio(.caption1, color: .secondaryLabel)
    private let message = UILabel.radio(.footnote, color: .secondaryLabel)
    private let play = UIButton(type: .system)
    private let back = UIButton(type: .system)
    private let forward = UIButton(type: .system)
    private var stateSubscription: AnyCancellable?
    private var progress: AnyCancellable?

    init(track: RadioTrack, player: RadioPlayer) {
        self.track = track
        self.player = player
        super.init(frame: .zero)
        let times = UIStackView.radio([elapsed, remaining], axis: .horizontal)
        times.distribution = .fillEqually
        for label in [elapsed, remaining] {
            label.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(for: .monospacedDigitSystemFont(ofSize: 12, weight: .regular))
            label.numberOfLines = 1
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.75
        }
        remaining.textAlignment = .right
        let timeline = UIStackView.radio([slider, times], spacing: 0)
        timeline.isHidden = track == .live
        timeline.semanticContentAttribute = .playback
        slider.semanticContentAttribute = .playback
        slider.accessibilityLabel = String(localized: "Playback position", bundle: .module)
        slider.accessibilityIdentifier = "radio.position"
        slider.tintColor = .systemPink
        slider.isContinuous = false
        slider.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.player.seek(to: TimeInterval(slider.value))
            setTimes(TimeInterval(slider.value))
        }, for: .valueChanged)

        configureSkip(back, seconds: -15)
        configureSkip(forward, seconds: 15)
        play.accessibilityIdentifier = "radio.player.toggle"
        play.accessibilityTraits.insert(.startsMediaSession)
        play.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.player.toggle(self.track)
        }, for: .touchUpInside)
        let buttons = UIStackView.radio([back, play, forward], axis: .horizontal, spacing: 24)
        buttons.semanticContentAttribute = .playback
        buttons.alignment = .center
        let center = UIStackView.radio([buttons])
        center.alignment = .center
        message.textAlignment = .center
        let content = UIStackView.radio([timeline, center, message], spacing: 12)
        directionalLayoutMargins = .zero
        pinRadioContent(content, to: layoutMarginsGuide)
        render()
        stateSubscription = player.$playback.receive(on: DispatchQueue.main).sink { [weak self] _ in self?.render() }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func configureSkip(_ button: UIButton, seconds: Int) {
        button.isHidden = track == .live
        var style = UIButton.Configuration.plain()
        style.baseForegroundColor = .label
        style.image = UIImage(systemName: seconds > 0 ? "goforward.15" : "gobackward.15")
        style.preferredSymbolConfigurationForImage = .init(pointSize: 24, weight: .medium)
        style.contentInsets = .zero
        button.configuration = style
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).radioPreferred.isActive = true
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        button.accessibilityLabel = seconds > 0
            ? String(localized: "Skip forward 15 seconds", bundle: .module)
            : String(localized: "Skip back 15 seconds", bundle: .module)
        button.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            player.seek(to: player.elapsed + TimeInterval(seconds))
        }, for: .touchUpInside)
    }

    private func render() {
        let status = player.status(for: track)
        let live = track == .live
        var style = UIButton.Configuration.filled()
        style.baseBackgroundColor = .systemPink
        style.baseForegroundColor = .white
        style.cornerStyle = .capsule
        style.preferredSymbolConfigurationForImage = .init(pointSize: live ? 17 : 24, weight: .semibold)
        style.image = UIImage(systemName: status.symbol(live: live))
        style.imagePadding = 8
        style.contentInsets = .init(top: 15, leading: 18, bottom: 15, trailing: 18)
        if live {
            style.title = status?.isActive == true
                ? String(localized: "Stop live radio", bundle: .module)
                : String(localized: "Listen live", bundle: .module)
            style.titleLineBreakMode = .byWordWrapping
        }
        play.configuration = style
        play.accessibilityLabel = status.action(track.title, live: live)

        switch status {
        case .failed: message.text = String(localized: "Playback failed. Try again.", bundle: .module)
        case .buffering: message.text = String(localized: "Connecting…", bundle: .module)
        default: message.text = nil
        }
        message.isHidden = message.text == nil
        guard !live else { return }
        updateTime()
        if status == nil || status == .failed {
            progress = nil
        } else if progress == nil {
            progress = player.observePosition { [weak self] in self?.updateTime() }
        }
    }

    private func updateTime() {
        guard case .episode(let episode, _) = track, !slider.isTracking else { return }
        let selected = player.status(for: track) != nil
        let duration = selected ? player.duration : nil
        slider.isEnabled = duration != nil
        back.isEnabled = slider.isEnabled
        forward.isEnabled = slider.isEnabled
        slider.maximumValue = Float(duration ?? episode.duration ?? 0)
        slider.value = selected ? Float(player.elapsed) : 0
        setTimes(TimeInterval(slider.value))
    }

    private func setTimes(_ position: TimeInterval) {
        elapsed.text = RadioFormat.clock(position)
        let total = TimeInterval(slider.maximumValue)
        remaining.text = total > 0 ? "−" + RadioFormat.clock(max(total - position, 0)) : nil
        slider.accessibilityValue = elapsed.text
    }

    nonisolated deinit {}
}

#Preview("Live controls", traits: .fixedLayout(width: 350, height: 75)) {
    RadioTransportView(track: .live, player: RadioPlayer())
}
#endif
