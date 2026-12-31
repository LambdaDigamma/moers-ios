#if os(iOS)
import AVKit
import Core
import SafariServices
import UIKit

final class RadioDetailViewController: UIViewController {
    enum Content {
        case track(RadioTrack)
        case broadcast(RadioBroadcast)

        var page: URL {
            switch self {
            case .track(let track): track.page
            case .broadcast(let show):
                RadioFormat.programmeURL(show.url) ?? URL(string: "https://www.buergerfunk-moers.de/events/")!
            }
        }
    }

    static let hours = String(
        localized: "Community radio starts at 8:04 pm Monday to Saturday and at 7:04 pm on Sundays and public holidays on Radio K.W. (local time in Moers).",
        bundle: .module
    )

    private let content: Content
    private let player: RadioPlayer
    private let actionArea = UIStackView.radio([])
    private var reminderTask: Task<Void, Never>?
    private var timeTask: Task<Void, Never>?

    init(_ content: Content, player: RadioPlayer) {
        self.content = content
        self.player = player
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    static func present(_ content: Content, player: RadioPlayer, from parent: UIViewController) {
        let controller = RadioDetailViewController(content, player: player)
        let navigation = UINavigationController(rootViewController: controller)
        navigation.modalPresentationStyle = .formSheet
        navigation.sheetPresentationController?.prefersGrabberVisible = true
        parent.present(navigation, animated: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        let share = UIBarButtonItem(systemItem: .action, primaryAction: UIAction { [weak self] _ in self?.share() })
        let body = makeBody()
        let artwork = RadioArtwork(cornerRadius: 16)
        let headline = UILabel.radio(.title2, bold: true)
        headline.accessibilityTraits = .header
        let date = UILabel.radio(.subheadline, color: .secondaryLabel)
        let summary = UILabel.radio(.body)
        let info = UIStackView.radio([headline, date], spacing: 6)
        let stack = UIStackView.radio([artwork, info, actionArea, summary], spacing: 20)
        body.pinRadioContent(stack, to: body.readableContentGuide)

        let link = configureContent(artwork: artwork, headline: headline, date: date, summary: summary, share: share)
        summary.isHidden = summary.text?.isEmpty != false
        date.isHidden = date.text?.isEmpty != false
        if !artwork.isHidden {
            artwork.heightAnchor.constraint(equalTo: artwork.widthAnchor, multiplier: 9.0 / 16).isActive = true
        }
        stack.addArrangedSubview(sourceButton(title: link, url: content.page))
        if case .track(.live) = content {
            stack.addArrangedSubview(sourceButton(
                title: String(localized: "Contact Bürgerfunk Moers", bundle: .module),
                url: URL(string: "https://www.buergerfunk-moers.de/")!
            ))
        }
    }

    private func configureContent(
        artwork: RadioArtwork, headline: UILabel, date: UILabel, summary: UILabel, share: UIBarButtonItem
    ) -> String {
        let link: String
        switch content {
        case .track(let track):
            let route = AVRoutePickerView(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
            route.activeTintColor = .systemPink
            navigationItem.rightBarButtonItems = [share, UIBarButtonItem(customView: route)]
            headline.text = track.title
            actionArea.addArrangedSubview(RadioTransportView(track: track, player: player))
            if case .episode(let episode, _) = track {
                navigationItem.title = "NRWision"
                artwork.display(episode.artwork, width: 500)
                date.text = RadioFormat.episode(episode)
                summary.text = episode.summary
                link = String(localized: "Open on NRWision", bundle: .module)
            } else {
                navigationItem.title = AppStrings.Buergerfunk.title
                headline.textAlignment = .center
                date.textAlignment = .center
                artwork.display(nil, width: 160, station: true)
                date.text = String(localized: "Live stream", bundle: .module)
                summary.text = Self.hours
                link = String(localized: "Open Radio K.W.", bundle: .module)
            }
        case .broadcast(let broadcast):
            navigationItem.title = AppStrings.Buergerfunk.title
            navigationItem.rightBarButtonItem = share
            artwork.display(RadioFormat.programmeURL(broadcast.attach), width: 500)
            artwork.isHidden = RadioFormat.programmeURL(broadcast.attach) == nil
            headline.text = broadcast.title
            date.text = RadioFormat.schedule(broadcast)
            summary.text = broadcast.description?.trimmingCharacters(in: .whitespacesAndNewlines)
            link = String(localized: "View on Bürgerfunk Moers", bundle: .module)
            configureBroadcast(broadcast)
            NotificationCenter.default.addObserver(self, selector: #selector(resume), name: UIApplication.didBecomeActiveNotification, object: nil)
        }
        return link
    }

    private func makeBody() -> UIView {
        let scroll = UIScrollView()
        scroll.accessibilityIdentifier = "radio.detail"
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        let body = UIView()
        body.directionalLayoutMargins = .init(top: 16, leading: 24, bottom: 30, trailing: 24)
        scroll.pinRadioContent(body, to: scroll.contentLayoutGuide)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            body.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor)
        ])
        return body
    }

    @objc private func resume() {
        if case .broadcast(let show) = content, reminderTask == nil { configureBroadcast(show) }
    }

    private func configureBroadcast(_ show: RadioBroadcast) {
        timeTask?.cancel()
        actionArea.isHidden = false
        actionArea.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let now = Date()
        let service = RadioService.shared
        if show.isAiring(at: now) {
            actionArea.addArrangedSubview(RadioTransportView(track: .live, player: player))
        } else if let trigger = service.reminderTrigger(for: show, now: now) {
            let reminder = UIButton(type: .system)
            reminder.accessibilityIdentifier = "radio.reminder"
            reminder.isEnabled = false
            updateReminder(reminder, enabled: false)
            reminder.addAction(UIAction { [weak self, weak reminder] _ in
                guard let self, let reminder else { return }
                self.toggleReminder(show, button: reminder)
            }, for: .touchUpInside)
            actionArea.addArrangedSubview(reminder)
            reminderTask = Task { [weak self, weak reminder] in
                let enabled = await service.hasReminder(for: show)
                guard let self, let reminder, !Task.isCancelled else { return }
                updateReminder(reminder, enabled: enabled)
                reminder.isEnabled = true
                reminderTask = nil
            }
            if let date = trigger.nextTriggerDate() { update(at: date, show: show); return }
        }
        actionArea.isHidden = actionArea.arrangedSubviews.isEmpty
        if let next = [show.startsAt, show.endsAt].compactMap({ $0 }).filter({ $0 > now }).min() {
            update(at: next, show: show)
        }
    }

    private func update(at date: Date, show: RadioBroadcast) {
        timeTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, date.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            self?.configureBroadcast(show)
        }
    }

    private func toggleReminder(_ show: RadioBroadcast, button: UIButton) {
        button.isEnabled = false
        reminderTask = Task { [weak self] in
            defer { button.isEnabled = true; self?.reminderTask = nil }
            do {
                let enabled = try await RadioService.shared.toggleReminder(for: show)
                self?.updateReminder(button, enabled: enabled)
            } catch {
                guard let self, !Task.isCancelled else { return }
                let message: String
                switch error {
                case RadioService.ReminderError.denied:
                    message = String(localized: "Allow notifications for Mein Moers in Settings.", bundle: .module)
                case RadioService.ReminderError.tooLate:
                    message = String(localized: "Reminders need at least five minutes’ notice.", bundle: .module)
                default:
                    message = String(localized: "Couldn’t change the reminder. Try again.", bundle: .module)
                }
                let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: AppStrings.Common.okay, style: .default))
                present(alert, animated: true)
            }
        }
    }

    private func updateReminder(_ button: UIButton, enabled: Bool) {
        var style = UIButton.Configuration.tinted()
        style.cornerStyle = .capsule
        style.buttonSize = .large
        style.title = enabled ? String(localized: "Remove reminder", bundle: .module) : AppStrings.Buergerfunk.remindMeAction
        style.subtitle = enabled ? AppStrings.Buergerfunk.reminderActiveAction : String(localized: "5 minutes before the start", bundle: .module)
        style.titleLineBreakMode = .byWordWrapping
        style.subtitleLineBreakMode = .byWordWrapping
        style.image = UIImage(systemName: enabled ? "bell.slash.fill" : "bell.fill")
        style.imagePadding = 10
        style.baseBackgroundColor = .systemPink
        style.baseForegroundColor = .label
        button.configuration = style
    }

    private func sourceButton(title: String, url: URL) -> UIButton {
        var style = UIButton.Configuration.plain()
        style.title = title
        style.titleLineBreakMode = .byWordWrapping
        style.image = UIImage(systemName: "arrow.up.right.square")
        style.imagePadding = 8
        style.buttonSize = .large
        return UIButton(configuration: style, primaryAction: UIAction { [weak self] _ in
            self?.present(SFSafariViewController(url: url), animated: true)
        })
    }

    private func share() {
        let activity = UIActivityViewController(activityItems: [content.page], applicationActivities: nil)
        activity.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItems?.first
        present(activity, animated: true)
    }

    nonisolated deinit {
        timeTask?.cancel()
        reminderTask?.cancel()
    }
}

#Preview("Radio K.W.") {
    UINavigationController(rootViewController: RadioDetailViewController(.track(.live), player: RadioPlayer()))
}
#endif
