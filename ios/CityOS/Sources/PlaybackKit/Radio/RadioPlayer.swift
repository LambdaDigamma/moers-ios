#if os(iOS)
import AVFoundation
import Combine
import Core
import MediaPlayer
import Nuke
import UIKit

/// One audio session for the list, the player sheet and the tab bar. Opening a screen never activates audio.
final class RadioPlayer {
    enum Status {
        case buffering, playing, paused, failed

        var isActive: Bool { self == .buffering || self == .playing }
    }

    struct Playback: Equatable {
        let track: RadioTrack
        let status: Status
    }

    static let shared = RadioPlayer()
    @Published private(set) var playback: Playback?

    private let stationURL: URL
    private lazy var player = AVPlayer()
    private lazy var nowPlaying = makeSession()
    private var observations: [NSKeyValueObservation] = []
    private var notifications = Set<AnyCancellable>()
    private var artworkTask: ImageTask?

    init(stationURL: URL = RadioService.shared.url) {
        self.stationURL = stationURL
    }

    var duration: TimeInterval? {
        guard case .episode = playback?.track,
              let seconds = player.currentItem?.duration.seconds, seconds.isFinite, seconds > 0 else { return nil }
        return seconds
    }

    var elapsed: TimeInterval {
        guard playback != nil else { return 0 }
        let seconds = player.currentTime().seconds
        return seconds.isFinite ? max(seconds, 0) : 0
    }

    func status(for track: RadioTrack) -> Status? {
        playback?.track == track ? playback?.status : nil
    }

    func toggle(_ track: RadioTrack) {
        if status(for: track)?.isActive == true {
            pause()
        } else {
            play(track)
        }
    }

    func play(_ track: RadioTrack) {
        guard status(for: track)?.isActive != true else { return }
        let resume = status(for: track) == .paused && track != .live
        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playback)
            try audio.setActive(true)
        } catch {
            finish(failed: track)
            return
        }

        playback = Playback(track: track, status: .buffering)
        if !resume {
            let url: URL
            switch track {
            case .live: url = stationURL
            case .episode(let episode, _): url = episode.audio
            }
            let item = AVPlayerItem(url: url)
            prepareMetadata(for: item, track: track)
            observe(item)
            nowPlaying.remoteCommandCenter.changePlaybackPositionCommand.isEnabled = track != .live
            nowPlaying.remoteCommandCenter.skipBackwardCommand.isEnabled = track != .live
            nowPlaying.remoteCommandCenter.skipForwardCommand.isEnabled = track != .live
            player.replaceCurrentItem(with: item)
        }
        nowPlaying.remoteCommandCenter.nextTrackCommand.isEnabled = track.next != nil
        player.play()
    }

    func playNext() {
        guard let next = playback?.track.next else { return }
        play(next)
    }

    func pause() {
        guard let track = playback?.track, playback?.status.isActive == true else { return }
        // Reconnecting to an internet radio stream must start at the live edge.
        guard track != .live else { stop(); return }
        player.pause()
        playback = Playback(track: track, status: .paused)
    }

    func stop() { finish(failed: nil) }

    /// AVPlayer also calls this after a seek while the recording is paused.
    func observePosition(_ update: @escaping @MainActor () -> Void) -> AnyCancellable {
        let player = self.player
        let interval = CMTime(value: 1, timescale: 2)
        let token = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { _ in
            MainActor.assumeIsolated { update() }
        }
        return AnyCancellable { player.removeTimeObserver(token) }
    }

    func seek(to seconds: TimeInterval) {
        guard let duration, seconds.isFinite else { return }
        let time = CMTime(seconds: min(duration, max(0, seconds)), preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    private func finish(failed track: RadioTrack?) {
        observations.removeAll()
        notifications.removeAll()
        artworkTask?.cancel()
        artworkTask = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        playback = track.map { Playback(track: $0, status: .failed) }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func observe(_ item: AVPlayerItem) {
        observations = [
            item.observe(\.status, options: [.new]) { [weak self] _, _ in
                Task { @MainActor [weak self] in self?.updateStatus() }
            },
            player.observe(\.timeControlStatus, options: [.new]) { [weak self] _, _ in
                Task { @MainActor [weak self] in self?.updateStatus() }
            }
        ]
        notifications.removeAll()
        for name in [AVPlayerItem.didPlayToEndTimeNotification, AVPlayerItem.failedToPlayToEndTimeNotification] {
            NotificationCenter.default.publisher(for: name, object: item)
                .receive(on: DispatchQueue.main)
                .sink { [weak self, weak item] notification in
                    guard let self, let item, player.currentItem === item, let track = playback?.track else { return }
                    let failed = notification.name == AVPlayerItem.failedToPlayToEndTimeNotification || track == .live
                    finish(failed: failed ? track : nil)
                }
                .store(in: &notifications)
        }
    }

    private func updateStatus() {
        guard let track = playback?.track, let item = player.currentItem else { return }
        guard item.status != .failed else { finish(failed: track); return }
        let status: Status
        switch player.timeControlStatus {
        case .playing: status = .playing
        case .waitingToPlayAtSpecifiedRate: status = .buffering
        case .paused: status = .paused
        @unknown default: return
        }
        if playback?.status != status { playback = Playback(track: track, status: status) }
    }

    private func prepareMetadata(for item: AVPlayerItem, track: RadioTrack) {
        artworkTask?.cancel()
        item.nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.source,
            MPNowPlayingInfoPropertyIsLiveStream: track == .live,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
            MPMediaItemPropertyArtwork: Self.artwork(RadioArtwork.station)
        ]
        guard let url = track.artwork else { return }
        artworkTask = ImagePipeline.shared.loadImage(with: url) { [weak item] result in
            guard let image = try? result.get().image else { return }
            item?.nowPlayingInfo?[MPMediaItemPropertyArtwork] = Self.artwork(image)
        }
    }

    private static func artwork(_ image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { @Sendable _ in image }
    }

    private func makeSession() -> MPNowPlayingSession {
        let session = MPNowPlayingSession(players: [player])
        session.automaticallyPublishesNowPlayingInfo = true
        let commands = session.remoteCommandCenter
        commands.playCommand.addTarget { @Sendable [weak self] _ in
            Task { @MainActor [weak self] in
                if let self, let track = playback?.track { play(track) }
            }
            return .success
        }
        commands.pauseCommand.addTarget { @Sendable [weak self] _ in
            Task { @MainActor [weak self] in self?.pause() }
            return .success
        }
        commands.togglePlayPauseCommand.addTarget { @Sendable [weak self] _ in
            Task { @MainActor [weak self] in
                if let self, let track = playback?.track { toggle(track) }
            }
            return .success
        }
        commands.nextTrackCommand.addTarget { @Sendable [weak self] _ in
            Task { @MainActor [weak self] in self?.playNext() }
            return .success
        }
        commands.stopCommand.addTarget { @Sendable [weak self] _ in
            Task { @MainActor [weak self] in self?.stop() }
            return .success
        }
        commands.changePlaybackPositionCommand.addTarget { @Sendable [weak self] event in
            guard let position = (event as? MPChangePlaybackPositionCommandEvent)?.positionTime else { return .commandFailed }
            Task { @MainActor [weak self] in self?.seek(to: position) }
            return .success
        }
        for (command, direction) in [(commands.skipBackwardCommand, -1.0), (commands.skipForwardCommand, 1.0)] {
            command.preferredIntervals = [15]
            command.addTarget { @Sendable [weak self] event in
                guard let interval = (event as? MPSkipIntervalCommandEvent)?.interval else { return .commandFailed }
                Task { @MainActor [weak self] in
                    if let self { seek(to: elapsed + direction * interval) }
                }
                return .success
            }
        }
        return session
    }

    nonisolated deinit {}
}
#endif
