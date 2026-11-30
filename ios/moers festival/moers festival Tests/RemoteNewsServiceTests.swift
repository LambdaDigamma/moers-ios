import Core
import ModernNetworking
import XCTest
@testable import moers_festival

@MainActor
final class RemoteNewsServiceTests: XCTestCase {

    /// Answers by path; a path without an answer gets a 404.
    private final class StubClient: HTTPClient, @unchecked Sendable {
        var answers: [String: String] = [:]
        private(set) var paths: [String] = []

        func load(_ request: HTTPRequest) async -> HTTPResult {
            paths.append(request.path)
            let body = answers.first { request.path.hasSuffix($0.key) }?.value
            let response = HTTPURLResponse(url: URL(string: "https://example.com")!, statusCode: body == nil ? 404 : 200, httpVersion: nil, headerFields: nil)!
            return .success(HTTPResponse(request, response, Data((body ?? "{}").utf8)))
        }
    }

    func testFeedDecodesTheServerEnvelopeAndOffsetDates() async throws {
        let client = StubClient()
        client.answers["news/feed"] = """
        {"data": {"sections": [{"id": "latest", "layout": "list", "title": "News", "link": null, "items": [
          {"id": 78, "kind": "instagram", "title": "T", "summary": "S", "published_at": "2026-03-14T09:02:45+00:00",
           "image": {"url": "https://example.com/a-phone.jpg", "width": 1080, "height": 1350, "alt": null},
           "video": null, "url": "https://www.instagram.com/p/abc"}]}]}}
        """

        let feed = try await RemoteNewsService(client: client).feed(cacheMode: .cached)

        let item = try XCTUnwrap(feed.sections.first?.items.first)
        XCTAssertEqual(item.id, 78)
        XCTAssertEqual(item.publishedAt, Date(timeIntervalSince1970: 1_773_478_965))
        XCTAssertEqual(item.image?.aspectRatio, 0.8)
        XCTAssertEqual(client.paths.count, 1)
    }

    func testArticleDecodesItemAndBlocks() async throws {
        let client = StubClient()
        client.answers["news/78"] = """
        {"data": {"item": {"id": 78, "kind": "article", "title": "T", "summary": null, "published_at": null, "image": null, "video": null, "url": null},
          "blocks": [{"type": "text", "text": {"type": "doc", "content": [{"type": "paragraph", "content": [{"type": "text", "text": "Body"}]}]}}]}}
        """

        let article = try await RemoteNewsService(client: client).article(id: 78, cacheMode: .cached)

        XCTAssertEqual(article.item.title, "T")
        XCTAssertEqual(article.blocks, [.text(RichText(type: "doc", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: "Body")])]))])
    }

    func testFeedComesFromThePreviousEndpointWhenTheServerHasNoSections() async throws {
        let client = StubClient()
        client.answers["news"] = """
        {"data": [{"id": 1, "title": "Old endpoint", "summary": "S", "published_at": "2026-11-29T09:00:13.000000Z",
                   "extras": [], "media_collections": {"header": [{"full_url": "https://example.com/a.jpg"}]}}],
         "meta": {"last_page": 1}}
        """

        let feed = try await RemoteNewsService(client: client).feed(cacheMode: .cached)

        XCTAssertEqual(feed.sections.map(\.id), ["featured"])
        XCTAssertEqual(feed.sections.first?.items.first?.title, "Old endpoint")
    }

}
