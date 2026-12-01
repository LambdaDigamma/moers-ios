//
//  NewsVideoPlayback.swift
//  moers festival
//

import UIKit
import AVFoundation

/// A view backed by a player layer. It stays transparent until the first frame is ready,
/// so the poster below it shows through while the clip loads.
final class NewsPlayerView: UIView {

    override class var layerClass: AnyClass { AVPlayerLayer.self }

    private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    private var readyObservation: NSKeyValueObservation?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        alpha = 0
        playerLayer.videoGravity = .resizeAspectFill
        readyObservation = playerLayer.observe(\.isReadyForDisplay) { [weak self] layer, _ in
            let isReady = layer.isReadyForDisplay
            Task { @MainActor in
                UIView.animate(withDuration: 0.2) { self?.alpha = isReady ? 1 : 0 }
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var player: AVPlayer? {
        get { playerLayer.player }
        set { playerLayer.player = newValue }
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

/// Plays one clip of the feed at a time, in place, muted and looping.
///
/// The feed tells it which clip is in focus. Clips do not start on their own when the person
/// has turned off video autoplay or the device is in Low Power Mode.
final class NewsVideoPlayback {

    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private var currentURL: URL?
    private weak var currentView: NewsPlayerView?

    init() {
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
    }

    static var isAutoplayAllowed: Bool {
        UIAccessibility.isVideoAutoplayEnabled && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    /// Plays `video` in `view`, or stops when either is nil.
    func focus(_ video: ContentVideo?, in view: NewsPlayerView?) {
        guard let video, let view, Self.isAutoplayAllowed else {
            stop()
            return
        }

        if currentView !== view {
            currentView?.player = nil
            currentView = view
            view.player = player
        }

        if currentURL != video.url {
            currentURL = video.url
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: video.url))
        }

        // A muted clip must not stop music from another app.
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        player.play()
    }

    func pause() {
        player.pause()
    }

    func stop() {
        guard currentURL != nil else { return }
        player.pause()
        looper = nil
        player.removeAllItems()
        currentView?.player = nil
        currentView = nil
        currentURL = nil
        try? AVAudioSession.sharedInstance().setCategory(.playback)
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}
