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
}

@MainActor
final class StubNewsService: NewsService {
    var feed = NewsFeed()

    func feed(cacheMode: CacheMode) async throws -> NewsFeed { feed }

    func article(id: NewsItem.ID, cacheMode: CacheMode) async throws -> NewsArticle {
        NewsArticle(item: NewsItem(id: id, kind: .article, title: "Title"))
    }
}
