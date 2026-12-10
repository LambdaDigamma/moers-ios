import FactoryKit
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class NewsArticleCoverTests: XCTestCase {
    func testOpeningFromFeedFitsPreviewAndExtendsOnlyTheBackgroundWhenPulled() throws {
        guard #available(iOS 26, *) else { throw XCTSkip("Background extension requires iOS 26.") }
        Container.shared.newsService.register { StubNewsService() }
        defer { Container.shared.newsService.reset() }

        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIViewController()
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }

        // The API can omit dimensions. Only the image already visible in the feed is available on tap.
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 80, height: 160)).image { _ in }
        let image = ContentImage(url: URL.temporaryDirectory.appending(path: UUID().uuidString))
        let item = NewsItem(id: 1, kind: .instagram, title: "Festival", image: image)
        let article = NewsArticleViewController(item: item, preview: photo)
        host.addChild(article)
        host.view.addSubview(article.view)
        article.view.frame = CGRect(x: 0, y: 100, width: 360, height: 300)
        article.additionalSafeAreaInsets.right = 60
        article.didMove(toParent: host)
        window.layoutIfNeeded()

        let list = try XCTUnwrap(article.view as? UICollectionView)
        list.layoutIfNeeded()
        let cell = try XCTUnwrap(list.cellForItem(at: IndexPath(item: 0, section: 0)) as? NewsCoverCell)
        let backdrop = try XCTUnwrap(cell.contentView.subviews.compactMap { $0 as? UIBackgroundExtensionView }.first)
        let foreground = try XCTUnwrap(backdrop.contentView as? UIImageView)
        XCTAssertIdentical(foreground.image, photo)
        let frame = foreground.convert(foreground.bounds, to: list)
        XCTAssertEqual(frame.width / frame.height, 0.5, accuracy: 0.001)
        XCTAssertTrue(list.safeAreaLayoutGuide.layoutFrame.insetBy(dx: -1, dy: -1).contains(frame))
        XCTAssertEqual(backdrop.convert(backdrop.bounds, to: list).maxX, list.bounds.maxX, accuracy: 1)

        let thumbnail = UIImageView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        thumbnail.contentMode = .scaleAspectFill
        let aligned = try XCTUnwrap(article.coverAlignmentRect(for: thumbnail))
        XCTAssertEqual(aligned.width, frame.width, accuracy: 1)
        XCTAssertEqual(aligned.height, frame.width, accuracy: 1)
        XCTAssertEqual(aligned.midY, frame.midY, accuracy: 1)

        let oldHeight = backdrop.bounds.height
        list.contentOffset.y -= 50
        article.scrollViewDidScroll(list)
        cell.layoutIfNeeded()
        XCTAssertEqual(foreground.bounds.size, frame.size)
        XCTAssertEqual(backdrop.bounds.height, oldHeight + 50, accuracy: 1)
    }
}
