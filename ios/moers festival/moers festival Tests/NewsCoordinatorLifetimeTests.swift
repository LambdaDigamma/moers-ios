import FactoryKit
import Feeds
import GRDB
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class NewsCoordinatorLifetimeTests: XCTestCase {
    func testPostSelectionCallbackDoesNotRetainCoordinator() async throws {
        let queue = try DatabaseQueue()
        let database = try AppDatabase(queue)
        let repository = PostRepository(
            service: MockPostService(result: .success(Post.stub(withID: 1)), results: .success([])),
            store: PostStore(writer: database.dbWriter, reader: database.reader)
        )
        Container.shared.postRepository.register { repository }
        defer { Container.shared.postRepository.reset() }

        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                XCTAssertTrue(withUnsafeCurrentTask { $0 == nil })
                weak var releasedCoordinator: NewsCoordinator?
                var retainedPostsController: UIViewController?
                autoreleasepool {
                    var coordinator: NewsCoordinator? = NewsCoordinator()
                    releasedCoordinator = coordinator
                    retainedPostsController = coordinator?.navigationController.viewControllers.first
                    coordinator = nil
                }

                XCTAssertNotNil(retainedPostsController)
                XCTAssertNil(releasedCoordinator, "The post-selection callback must not retain the coordinator.")
                retainedPostsController = nil
                continuation.resume()
            }
        }
    }
}
