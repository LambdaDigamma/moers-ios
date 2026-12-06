import FactoryKit
import ModernNetworking
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class NewsCoordinatorLifetimeTests: XCTestCase {
    func testItemSelectionCallbackDoesNotRetainCoordinator() async throws {
        Container.shared.newsService.register { StubNewsService() }
        Container.shared.newsFeedCache.register { NewsFeedCache(fileURL: URL.temporaryDirectory.appending(path: UUID().uuidString)) }
        defer {
            Container.shared.newsService.reset()
            Container.shared.newsFeedCache.reset()
        }

        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                XCTAssertTrue(withUnsafeCurrentTask { $0 == nil })
                weak var releasedCoordinator: NewsCoordinator?
                var retainedFeedController: UIViewController?
                autoreleasepool {
                    var coordinator: NewsCoordinator? = NewsCoordinator()
                    releasedCoordinator = coordinator
                    retainedFeedController = coordinator?.navigationController.viewControllers.first
                    coordinator = nil
                }

                XCTAssertNotNil(retainedFeedController)
                XCTAssertNil(releasedCoordinator, "The item-selection callback must not retain the coordinator.")
                retainedFeedController = nil
                continuation.resume()
            }
        }
    }

    func testOpeningAPagePushesItWithItsTitleAndWithoutRetainingTheCoordinator() async throws {
        let service = StubNewsService()
        service.page = NewsPage(id: "01a24c06-f161-701c-be69-4c919f287973", title: "Anreise", blocks: [
            .text(NewsTextBlock(id: "text", text: RichText(plainText: "Mit dem Zug")))
        ])
        Container.shared.newsService.register { service }
        Container.shared.newsFeedCache.register { NewsFeedCache(fileURL: URL.temporaryDirectory.appending(path: UUID().uuidString)) }
        defer {
            Container.shared.newsService.reset()
            Container.shared.newsFeedCache.reset()
        }

        let pageController: NewsFeedViewController? = await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                weak var releasedCoordinator: NewsCoordinator?
                var pageController: NewsFeedViewController?
                autoreleasepool {
                    var coordinator: NewsCoordinator? = NewsCoordinator()
                    releasedCoordinator = coordinator
                    coordinator?.open(.page(NewsPageReference(id: "01a24c06-f161-701c-be69-4c919f287973", title: "Anreise")), animated: false)

                    XCTAssertEqual(coordinator?.navigationController.viewControllers.count, 2)
                    pageController = coordinator?.navigationController.topViewController as? NewsFeedViewController
                    coordinator = nil
                }
                XCTAssertNil(releasedCoordinator, "The callback of a pushed page must not retain the coordinator.")
                continuation.resume(returning: pageController)
            }
        }
        let page = try XCTUnwrap(pageController)
        XCTAssertEqual(page.title, "Anreise")

        page.loadViewIfNeeded()
        let collectionView = try XCTUnwrap(page.view as? UICollectionView)
        for _ in 0..<300 where collectionView.numberOfSections == 0 {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(collectionView.numberOfSections, 1)
        XCTAssertEqual(service.sources.last, .page("01a24c06-f161-701c-be69-4c919f287973"))
    }
}

@MainActor
final class StubNewsService: NewsService {
    var page: NewsPage? = NewsPage(id: "news", title: "News")
    private(set) var sources: [NewsPageSource] = []
    var loads: Int { sources.count }

    func page(_ source: NewsPageSource, revalidating: Bool) async throws -> NewsPage? {
        sources.append(source)
        return page
    }

    func article(id: NewsItem.ID) async throws -> NewsArticle {
        NewsArticle(item: NewsItem(id: id, kind: .article, title: "Title"))
    }
}
