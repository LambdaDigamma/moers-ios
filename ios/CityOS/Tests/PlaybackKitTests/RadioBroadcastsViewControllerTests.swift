#if os(iOS)
import Core
import UIKit
import XCTest
@testable import PlaybackKit

@MainActor
final class RadioBroadcastsViewControllerTests: XCTestCase {
    func testArchiveCanFailAndRetryWithoutBlockingTheProgrammeOrStartingAudio() async throws {
        let shows = (1...4).map {
            RadioBroadcast(id: $0, uid: "\($0)", title: "Test", startsAt: Date.now.addingTimeInterval(Double($0) * 600))
        }
        let player = RadioPlayer()
        let episodes = makeEpisodes()
        var attempts = 0
        let controller = RadioBroadcastsViewController(service: StaticRadioService(broadcasts: shows), player: player) {
            attempts += 1
            if attempts == 1 { throw URLError(.notConnectedToInternet) }
            return episodes
        }
        controller.loadViewIfNeeded()
        let list = try XCTUnwrap(controller.collectionView)
        let retry = IndexPath(item: 0, section: 2)
        try await waitFor { list.numberOfItems(inSection: 1) == 3 && controller.collectionView(list, shouldSelectItemAt: retry) }
        XCTAssertEqual(list.numberOfItems(inSection: 0), 1)
        controller.collectionView(list, didSelectItemAt: IndexPath(item: 2, section: 1))
        XCTAssertEqual(list.numberOfItems(inSection: 1), 4)

        controller.collectionView(list, didSelectItemAt: retry)
        try await waitFor { list.numberOfItems(inSection: 2) == 3 }
        XCTAssertEqual(attempts, 2)
        XCTAssertEqual(list.numberOfItems(inSection: 1), 4)
        XCTAssertNil(player.playback)
    }

    func testSearchUsesTitleAndSummaryAndClearingRestoresTheProgramme() async throws {
        let episodes = makeEpisodes()
        let controller = RadioBroadcastsViewController(service: StaticRadioService(broadcasts: []), player: RadioPlayer()) {
            episodes
        }
        controller.loadViewIfNeeded()
        let list = try XCTUnwrap(controller.collectionView)
        let search = try XCTUnwrap(controller.navigationItem.searchController)
        try await waitFor { list.numberOfItems(inSection: 2) == 3 }
        search.searchBar.text = "  moers "
        controller.updateSearchResults(for: search)
        XCTAssertEqual(list.numberOfSections, 1)
        XCTAssertEqual(list.numberOfItems(inSection: 0), 2)
        search.searchBar.text = "Wesel"
        controller.updateSearchResults(for: search)
        XCTAssertEqual(list.numberOfItems(inSection: 0), 1)
        let first = IndexPath(item: 0, section: 0)
        XCTAssertTrue(controller.collectionView(list, shouldSelectItemAt: first))
        search.searchBar.text = "No results"
        controller.updateSearchResults(for: search)
        XCTAssertFalse(controller.collectionView(list, shouldSelectItemAt: first))
        // Older recordings may only be available in the full web archive.
        XCTAssertEqual(list.numberOfItems(inSection: 0), 2)
        XCTAssertTrue(controller.collectionView(list, shouldSelectItemAt: IndexPath(item: 1, section: 0)))
        search.searchBar.text = ""
        controller.updateSearchResults(for: search)
        XCTAssertEqual(list.numberOfSections, 3)
        XCTAssertEqual(list.numberOfItems(inSection: 2), 3)
    }

    func testDismissedListReleasesWhileArchiveIsPendingOutsideASwiftTask() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                weak var released: RadioBroadcastsViewController?
                autoreleasepool {
                    let controller = RadioBroadcastsViewController(service: StaticRadioService(), player: RadioPlayer()) {
                        try await Task.sleep(for: .seconds(30))
                        return []
                    }
                    controller.loadViewIfNeeded()
                    released = controller
                }
                XCTAssertNil(released)
                continuation.resume()
            }
        }
    }

    private func makeEpisodes() -> [RadioEpisode] {
        ["Moers", "Wesel"].map { title in
            RadioEpisode(
                id: title, title: title, summary: "Bürgerfunk aus Moers", published: nil,
                duration: 30, artwork: nil, page: nil, audio: URL.temporaryDirectory.appending(path: title)
            )
        }
    }

    private func waitFor(file: StaticString = #filePath, line: UInt = #line, _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while !condition() && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertTrue(condition(), "The radio list did not finish loading", file: file, line: line)
    }
}
#endif
