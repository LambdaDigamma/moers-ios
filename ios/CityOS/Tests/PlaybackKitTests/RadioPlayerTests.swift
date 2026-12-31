#if os(iOS)
import AVFoundation
import UIKit
import XCTest
@testable import PlaybackKit

@MainActor
final class RadioPlayerTests: XCTestCase {
    func testPauseSeekResumeAndSwitchToLiveShareOnePlayerBar() async throws {
        let url = try makeSilence()
        defer { try? FileManager.default.removeItem(at: url) }
        let player = RadioPlayer(stationURL: url)
        defer { player.stop() }
        let track = recording(url)
        let bar = RadioPlayerBar(presenter: nil, player: player)
        var changes: [Bool] = []
        bar.onVisibilityChange = { [weak bar] in changes.append(bar?.hasTrack == true) }
        XCTAssertFalse(bar.hasTrack)
        XCTAssertNil(player.playback)

        player.toggle(track)
        try await waitFor { player.status(for: track) == .playing && player.duration != nil }
        player.toggle(track)
        XCTAssertEqual(player.status(for: track), .paused)
        var observed: TimeInterval = 0
        let position = player.observePosition { observed = player.elapsed }
        player.seek(to: 15)
        try await waitFor { abs(observed - 15) < 0.1 }
        position.cancel()
        player.play(track)
        try await waitFor { player.status(for: track) == .playing }
        XCTAssertGreaterThanOrEqual(player.elapsed, 14.9)

        player.toggle(.live)
        try await waitFor { player.status(for: .live) == .playing }
        XCTAssertNil(player.status(for: track))
        XCTAssertNil(player.duration)
        player.toggle(.live)
        XCTAssertNil(player.playback)
        XCTAssertEqual(changes, [true, false])
    }

    func testNextFollowsTheChosenResultsAndStopsAtTheLastRecording() async throws {
        let url = try makeSilence()
        defer { try? FileManager.default.removeItem(at: url) }
        let player = RadioPlayer(stationURL: url)
        defer { player.stop() }
        let bar = RadioPlayerBar(presenter: nil, player: player)
        let items = ["Moers", "Wesel", "Rheinberg"].map { name in
            RadioEpisode(id: name, title: name, summary: nil, published: nil, duration: 120, artwork: nil, page: nil, audio: url)
        }
        let first = RadioTrack.episode(items[0], upNext: items.dropFirst())
        player.play(first)
        try await waitFor { player.status(for: first) == .playing }
        let next = try XCTUnwrap(bar.subviews.flatMap(\.subviews).first { $0.accessibilityIdentifier == "radio.bar.next" } as? UIButton)
        XCTAssertFalse(next.isHidden)
        next.sendActions(for: .touchUpInside)
        XCTAssertEqual(player.playback?.track.title, "Wesel")
        XCTAssertTrue(bar.hasTrack)
        player.playNext()
        XCTAssertEqual(player.playback?.track.title, "Rheinberg")
        XCTAssertTrue(next.isHidden)
        player.playNext()
        XCTAssertEqual(player.playback?.track.title, "Rheinberg")
        XCTAssertNil(player.playback?.track.next)
    }

    func testMiniPlayerKeepsButtonsUsableAndFullTitleAccessibleWhenNarrow() async throws {
        let url = try makeSilence()
        defer { try? FileManager.default.removeItem(at: url) }
        let player = RadioPlayer(stationURL: url)
        defer { player.stop() }
        let episode = RadioEpisode(
            id: "local", title: "Weihnachtsmarkt in der Moerser Altstadt", summary: nil,
            published: nil, duration: 120, artwork: nil, page: nil, audio: url
        )
        let bar = RadioPlayerBar(presenter: nil, player: player)
        let controller = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 680))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.addSubview(bar)
        player.play(.episode(episode))
        try await waitFor { player.playback?.status == .playing }
        let buttons = bar.subviews.flatMap(\.subviews).compactMap { $0 as? UIButton }
        let open = try XCTUnwrap(buttons.first { $0.accessibilityIdentifier == "radio.bar.open" })
        let toggle = try XCTUnwrap(buttons.first { $0.accessibilityIdentifier == "radio.bar.toggle" })
        let fitting = bar.systemLayoutSizeFitting(
            CGSize(width: 0, height: 48), withHorizontalFittingPriority: .fittingSizeLevel, verticalFittingPriority: .required
        )
        bar.frame = CGRect(origin: .zero, size: fitting)
        bar.layoutIfNeeded()
        XCTAssertGreaterThan(open.bounds.width, 160, "The title must have room beside the cover.")
        for size in [UIContentSizeCategory.accessibilityExtraExtraExtraLarge, .large] {
            controller.traitOverrides.preferredContentSizeCategory = size
            bar.frame = CGRect(x: 0, y: 0, width: 214, height: 48)
            controller.view.layoutIfNeeded()
            XCTAssertGreaterThanOrEqual(toggle.bounds.width, 44)
            XCTAssertTrue(open.accessibilityLabel?.contains(episode.title) == true)
            XCTAssertEqual(open.accessibilityValue, "NRWision")
            XCTAssertFalse(open.frame.intersects(toggle.frame))
            let description = try XCTUnwrap(open.subviews.first { $0 is UIStackView })
            XCTAssertTrue(open.bounds.insetBy(dx: -1, dy: -1).contains(description.frame))
        }
    }

    func testFailureCanBeRetriedAndRecordingEndsWithoutRestarting() async throws {
        let url = URL.temporaryDirectory.appending(path: "\(UUID()).wav")
        let player = RadioPlayer(stationURL: url)
        defer { player.stop() }
        let track = recording(url)
        player.play(track)
        try await waitFor { player.status(for: track) == .failed }
        XCTAssertNil(player.duration)

        _ = try makeSilence(at: url)
        defer { try? FileManager.default.removeItem(at: url) }
        player.toggle(track)
        try await waitFor { player.status(for: track) == .playing && player.duration != nil }
        player.seek(to: 119.8)
        try await waitFor { player.playback == nil }
        XCTAssertEqual(player.elapsed, 0)
    }

    private func recording(_ url: URL) -> RadioTrack {
        .episode(RadioEpisode(
            id: "local", title: "Test", summary: nil, published: nil,
            duration: 120, artwork: nil, page: nil, audio: url
        ))
    }

    private func makeSilence(at url: URL = URL.temporaryDirectory.appending(path: "\(UUID()).wav")) throws -> URL {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1))
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8_000))
        buffer.frameLength = buffer.frameCapacity
        let samples = try XCTUnwrap(buffer.floatChannelData)
        samples[0].update(repeating: 0, count: Int(buffer.frameLength))
        for _ in 0..<120 { try file.write(from: buffer) }
        return url
    }

    private func waitFor(file: StaticString = #filePath, line: UInt = #line, _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
        while !condition() && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertTrue(condition(), "Timed out waiting for AVPlayer", file: file, line: line)
    }
}
#endif
