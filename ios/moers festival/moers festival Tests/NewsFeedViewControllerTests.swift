import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class NewsFeedViewControllerTests: XCTestCase {

    /// The news tab loads before it is first shown, so the cached copy is never laid out
    /// before the loaded feed replaces it.
    func testLoadedFeedReplacesTheCachedCopyBeforeTheTabIsShown() async throws {
        let cache = NewsFeedCache(fileURL: URL.temporaryDirectory.appending(path: UUID().uuidString))
        await cache.save(NewsFeed(sections: [
            section("featured", .hero, items: 1...5),
            section("latest", .list, title: "More news", items: 6...40),
            section("instagram", .grid, title: "Instagram", items: 41...41),
        ]))
        let service = StubNewsService()
        service.feed = NewsFeed(sections: [
            section("latest", .list, title: "News", items: 6...11),
            section("instagram", .grid, title: "Instagram", items: 41...58),
        ])

        let controller = NewsFeedViewController(service: service, cache: cache, onSelect: { _ in })
        controller.view.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
        let collectionView = try XCTUnwrap(controller.view as? UICollectionView)
        try await waitUntil { collectionView.numberOfSections == 2 }

        let window = UIWindow(frame: controller.view.frame)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        collectionView.layoutIfNeeded()

        XCTAssertEqual(collectionView.numberOfItems(inSection: 0), 6)
        XCTAssertEqual(collectionView.numberOfItems(inSection: 1), 18)
        let header = collectionView.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: 0))
        XCTAssertNotNil(header)
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<300 where !condition() {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertTrue(condition())
    }

    private func section(_ id: String, _ layout: NewsSection.Layout, title: String? = nil, items: ClosedRange<Int>) -> NewsSection {
        NewsSection(id: id, layout: layout, title: title, items: items.map { NewsItem(id: $0, kind: .article, title: "Story \($0)") })
    }

}
