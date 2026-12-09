import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class NewsFeedViewControllerTests: XCTestCase {

    /// The news tab loads before it is first shown, so the cached copy is never laid out
    /// before the loaded page replaces it.
    func testLoadedPageReplacesTheCachedCopyBeforeTheTabIsShown() async throws {
        let cache = NewsFeedCache(fileURL: URL.temporaryDirectory.appending(path: UUID().uuidString))
        await cache.save(page([
            section("featured", .hero, items: 1...5),
            section("latest", .list, title: "More news", items: 6...40),
            section("instagram", .grid, title: "Instagram", items: 41...41),
        ]))
        let service = StubNewsService()
        service.page = page([
            section("latest", .list, title: "News", items: 6...11),
            section("instagram", .grid, title: "Instagram", items: 41...58),
        ])

        let controller = NewsFeedViewController(service: service, cache: cache, onOpen: { _ in })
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

    func testSectionOnScreenThatChangesItsTitleShowsTheNewTitle() async throws {
        let cache = NewsFeedCache(fileURL: URL.temporaryDirectory.appending(path: UUID().uuidString))
        await cache.save(page([
            section("latest", .list, title: "More news", items: 1...20),
            section("instagram", .grid, title: "Instagram", items: 21...24),
        ]))
        let service = GatedNewsService(page: page([
            section("latest", .list, title: "News", items: 1...20),
            section("instagram", .grid, title: "Instagram", items: 21...24),
        ]))

        let controller = NewsFeedViewController(service: service, cache: cache, onOpen: { _ in })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        let collectionView = try XCTUnwrap(controller.view as? UICollectionView)

        try await waitUntil {
            collectionView.layoutIfNeeded()
            return headerTitle(in: collectionView, section: 0) == "More news"
        }
        service.open()
        try await waitUntil {
            collectionView.layoutIfNeeded()
            return headerTitle(in: collectionView, section: 0) == "News"
        }
        XCTAssertEqual(collectionView.numberOfSections, 2)
        XCTAssertEqual(collectionView.numberOfItems(inSection: 0), 20)
    }

    func testPageShowsTextAndBannersAndOnlyBannersWithATargetCanBeTapped() async throws {
        let arrival = NewsPageTarget.page(NewsPageReference(id: "arrival", title: "Anreise"))
        let service = StubNewsService()
        service.page = page([
            .text(NewsTextBlock(id: "welcome", heading: "Willkommen", text: RichText(plainText: "Hier findest du alles Neue."))),
            .banner(NewsBanner(id: "arrival", image: nil, title: "Anreise", subtitle: "Wie du zum Festival kommst", target: arrival)),
            .banner(NewsBanner(id: "poster", image: nil, title: "Plakat")),
            section("latest", .list, title: "Neuigkeiten", items: 1...3),
            // A second block with the identifier of the first is left out.
            .text(NewsTextBlock(id: "welcome", text: RichText(plainText: "Twice"))),
            .text(NewsTextBlock(id: "closing", text: RichText(plainText: "Hallo Moers"))),
        ])
        var opened: [NewsPageTarget] = []
        let controller = NewsFeedViewController(service: service, cache: nil, onOpen: { opened.append($0) })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        let collectionView = try XCTUnwrap(controller.view as? UICollectionView)

        try await waitUntil {
            collectionView.layoutIfNeeded()
            return collectionView.numberOfSections == 5
        }
        XCTAssertEqual((0..<5).map { collectionView.numberOfItems(inSection: $0) }, [1, 1, 1, 3, 1])
        XCTAssertEqual(headerTitle(in: collectionView, section: 0), "Willkommen")

        let welcome = try XCTUnwrap(collectionView.cellForItem(at: IndexPath(item: 0, section: 0)) as? NewsTextCell)
        XCTAssertEqual(textViews(in: welcome).first?.text, "Hier findest du alles Neue.")
        let banner = try XCTUnwrap(collectionView.cellForItem(at: IndexPath(item: 0, section: 1)) as? NewsBannerCell)
        XCTAssertTrue(banner.accessibilityTraits.contains(.button))
        XCTAssertEqual(banner.accessibilityLabel, "Anreise, Wie du zum Festival kommst")
        let poster = try XCTUnwrap(collectionView.cellForItem(at: IndexPath(item: 0, section: 2)) as? NewsBannerCell)
        XCTAssertFalse(poster.accessibilityTraits.contains(.button))

        let delegate = try XCTUnwrap(collectionView.delegate)
        XCTAssertEqual(delegate.collectionView?(collectionView, shouldSelectItemAt: IndexPath(item: 0, section: 0)), false)
        XCTAssertEqual(delegate.collectionView?(collectionView, shouldSelectItemAt: IndexPath(item: 0, section: 1)), true)
        XCTAssertEqual(delegate.collectionView?(collectionView, shouldHighlightItemAt: IndexPath(item: 0, section: 2)), false)
        XCTAssertEqual(delegate.collectionView?(collectionView, shouldSelectItemAt: IndexPath(item: 0, section: 3)), true)

        delegate.collectionView?(collectionView, didSelectItemAt: IndexPath(item: 0, section: 1))
        delegate.collectionView?(collectionView, didSelectItemAt: IndexPath(item: 1, section: 3))
        XCTAssertEqual(opened, [arrival, .post(NewsItem(id: 2, kind: .article, title: "Story 2"))])
    }

    func testNewsTabWithoutAPageForgetsTheCachedCopy() async throws {
        let cache = NewsFeedCache(fileURL: URL.temporaryDirectory.appending(path: UUID().uuidString))
        await cache.save(page([section("latest", .list, items: 1...3)]))
        let service = StubNewsService()
        service.page = nil

        let controller = NewsFeedViewController(service: service, cache: cache, onOpen: { _ in })
        controller.view.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
        let collectionView = try XCTUnwrap(controller.view as? UICollectionView)

        try await waitUntil { service.loads == 1 && collectionView.numberOfSections == 0 }
        try await waitUntil { FileManager.default.fileExists(atPath: cache.fileURL.path()) == false }
    }

    private func textViews(in view: UIView) -> [UITextView] {
        view.subviews.flatMap { subview in [subview as? UITextView].compactMap { $0 } + textViews(in: subview) }
    }

    private func headerTitle(in collectionView: UICollectionView, section: Int) -> String? {
        let header = collectionView.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: section))
        return header.flatMap { labels(in: $0).first { $0.accessibilityTraits.contains(.header) }?.text }
    }

    private func labels(in view: UIView) -> [UILabel] {
        view.subviews.flatMap { subview in [subview as? UILabel].compactMap { $0 } + labels(in: subview) }
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<300 where !condition() {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertTrue(condition())
    }

    private func page(_ blocks: [NewsPageBlock]) -> NewsPage {
        NewsPage(id: "news", title: "News", blocks: blocks)
    }

    private func section(_ id: String, _ layout: NewsSection.Layout, title: String? = nil, items: ClosedRange<Int>) -> NewsPageBlock {
        .section(NewsSection(id: id, layout: layout, title: title, items: items.map { NewsItem(id: $0, kind: .article, title: "Story \($0)") }))
    }

}

/// Delivers its page once the test opens it.
@MainActor
private final class GatedNewsService: NewsService {

    private let page: NewsPage
    private var isOpen = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    init(page: NewsPage) {
        self.page = page
    }

    func open() {
        isOpen = true
        waiting.forEach { $0.resume() }
        waiting = []
    }

    func page(_ source: NewsPageSource, revalidating: Bool) async throws -> NewsPage? {
        if !isOpen {
            await withCheckedContinuation { waiting.append($0) }
        }
        return page
    }

    func article(id: NewsItem.ID) async throws -> NewsArticle {
        NewsArticle(item: NewsItem(id: id, kind: .article, title: "Title"))
    }

}
