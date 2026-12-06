import FestivalAPI
import Foundation
import HTTPTypes
import OpenAPIRuntime
import XCTest
@testable import moers_festival

@MainActor
final class APINewsServiceTests: XCTestCase {

    /// Answers every request with the given status and body and remembers which client was asked.
    private struct StubTransport: ClientTransport {
        let status: HTTPResponse.Status
        let body: String
        let onSend: @Sendable (HTTPRequest) -> Void

        func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
            onSend(request)
            return (HTTPResponse(status: status, headerFields: [.contentType: "application/json"]), HTTPBody(self.body))
        }
    }

    private final class Counter: @unchecked Sendable {
        var cached = 0
        var revalidating = 0
        var paths: [String] = []
    }

    private func service(answering body: String, status: HTTPResponse.Status = .ok, counter: Counter = Counter()) -> APINewsService {
        let url = URL(string: "https://moers.app/api")!
        return APINewsService(api: FestivalAPI(
            client: Client(serverURL: url, transport: StubTransport(status: status, body: body) { request in
                counter.cached += 1
                counter.paths.append(request.path ?? "")
            }),
            revalidatingClient: Client(serverURL: url, transport: StubTransport(status: status, body: body) { request in
                counter.revalidating += 1
                counter.paths.append(request.path ?? "")
            })
        ))
    }

    func testNewsScreenMapsEveryBlockType() async throws {
        let counter = Counter()
        let page = try await service(answering: """
        {"data": {"id": "60e949be-703c-4904-9327-b8d6dcbd25e3", "title": "News", "blocks": [
          {"type": "text", "id": "welcome", "heading": "Willkommen", "text": {"type": "doc", "content": [{"type": "paragraph", "content": [
            {"type": "text", "text": "Fett", "marks": [{"type": "bold"}]},
            {"type": "text", "text": "ein Link", "marks": [{"type": "link", "attrs": {"href": "https://www.moers-festival.de"}}]}]}]}},
          {"type": "banner", "id": "arrival", "image": {"url": "https://example.com/b.png", "width": 1600, "height": 900, "alt": null, "credits": null},
           "title": "Anreise", "subtitle": "Wie du zum Festival kommst", "page": {"id": "01a24c06-f161-701c-be69-4c919f287973", "title": "Anreise"}},
          {"type": "section", "id": "recaps", "layout": "videos", "title": "Daily recaps", "items": [
            {"id": 7, "kind": "video", "title": "Day 1", "summary": null, "published_at": "2026-11-29T09:00:13Z", "url": "https://www.instagram.com/reel/abc/",
             "image": {"url": "https://example.com/a.jpg", "width": 1080, "height": 1350, "alt": null},
             "video": {"url": "https://example.com/a.m3u8", "poster_url": "https://example.com/p.jpg", "width": 1080, "height": 1920, "duration": 34.5}}],
           "link": {"title": "@moersfestival", "url": "https://www.instagram.com/moersfestival/"}}
        ]}}
        """, counter: counter).page(.newsScreen, revalidating: true)

        XCTAssertEqual(page, NewsPage(id: "60e949be-703c-4904-9327-b8d6dcbd25e3", title: "News", blocks: [
            .text(NewsTextBlock(id: "welcome", heading: "Willkommen", text: RichText(type: "doc", content: [RichText(type: "paragraph", content: [
                RichText(type: "text", text: "Fett", marks: [.init(type: "bold")]),
                RichText(type: "text", text: "ein Link", marks: [.init(type: "link", attrs: .init(href: "https://www.moers-festival.de"))])
            ])]))),
            .banner(NewsBanner(
                id: "arrival",
                image: ContentImage(url: URL(string: "https://example.com/b.png")!, width: 1600, height: 900),
                title: "Anreise",
                subtitle: "Wie du zum Festival kommst",
                target: .page(NewsPageReference(id: "01a24c06-f161-701c-be69-4c919f287973", title: "Anreise"))
            )),
            .section(NewsSection(
                id: "recaps",
                layout: .videos,
                title: "Daily recaps",
                items: [NewsItem(
                    id: 7,
                    kind: .video,
                    title: "Day 1",
                    summary: nil,
                    publishedAt: Date(timeIntervalSince1970: 1_795_942_813),
                    image: ContentImage(url: URL(string: "https://example.com/a.jpg")!, width: 1080, height: 1350, alt: nil),
                    video: ContentVideo(url: URL(string: "https://example.com/a.m3u8")!, posterURL: URL(string: "https://example.com/p.jpg")!, width: 1080, height: 1920, duration: 34.5),
                    url: URL(string: "https://www.instagram.com/reel/abc/")
                )],
                link: ContentLink(title: "@moersfestival", url: URL(string: "https://www.instagram.com/moersfestival/")!)
            )),
        ]))
        XCTAssertEqual(counter.paths, ["/v2/festival/screens/news"])
        XCTAssertEqual(counter.revalidating, 1)
        XCTAssertEqual(counter.cached, 0)
    }

    func testBannerLeadsToItsURLPostOrPageAndNowhereWithoutOne() async throws {
        let counter = Counter()
        let image = #"{"url": "https://example.com/b.png", "width": null, "height": null, "alt": null}"#
        let page = try await service(answering: """
        {"data": {"id": "01a24c06-f161-701c-be69-4c919f287973", "title": "Anreise", "blocks": [
          {"type": "banner", "id": "url", "image": \(image), "title": "Tickets", "url": "https://www.moers-festival.de/tickets/"},
          {"type": "banner", "id": "post", "image": \(image), "title": "Story", "post": {"id": 3, "kind": "article", "title": "T", "summary": null, "published_at": null, "url": "https://moers.app/news/3"}},
          {"type": "banner", "id": "page", "image": \(image), "title": "Map", "page": {"id": "p", "title": "Map"}},
          {"type": "banner", "id": "none", "image": \(image), "title": "Just a picture", "subtitle": null},
          {"type": "banner", "id": "broken", "image": \(image), "title": "Broken", "url": "not a url"}
        ]}}
        """, counter: counter).page(.page("01a24c06-f161-701c-be69-4c919f287973"), revalidating: false)

        let targets = page?.blocks.map { block -> NewsPageTarget? in
            guard case .banner(let banner) = block else { return nil }
            return banner.target
        }
        XCTAssertEqual(targets, [
            .url(URL(string: "https://www.moers-festival.de/tickets/")!),
            .post(NewsItem(id: 3, kind: .article, title: "T", url: URL(string: "https://moers.app/news/3"))),
            .page(NewsPageReference(id: "p", title: "Map")),
            nil,
            nil,
        ])
        XCTAssertEqual(counter.paths, ["/v2/festival/pages/01a24c06-f161-701c-be69-4c919f287973"])
        XCTAssertEqual(counter.cached, 1)
    }

    func testNoPublishedPageIsNoPage() async throws {
        let notFound = #"{"message": "Not found."}"#

        let screen = try await service(answering: notFound, status: .notFound).page(.newsScreen, revalidating: false)
        let page = try await service(answering: notFound, status: .notFound).page(.page("gone"), revalidating: false)

        XCTAssertNil(screen)
        XCTAssertNil(page)
    }

    func testArticleMapsEveryBlockType() async throws {
        let article = try await service(answering: """
        {"data": {"item": {"id": 1, "kind": "article", "title": "T", "summary": null, "published_at": null, "url": "https://moers.app/news/1"}, "blocks": [
          {"type": "text", "text": {"type": "doc", "content": [{"type": "heading", "attrs": {"level": 2, "textAlign": "left"}, "content": [{"type": "text", "text": "Head", "marks": [{"type": "link", "attrs": {"href": "https://example.com", "target": "_blank"}}]}]}]}},
          {"type": "image", "image": {"url": "https://example.com/i.jpg", "width": 800, "height": 600, "alt": "Stage"}, "caption": "On stage"},
          {"type": "gallery", "images": [{"url": "https://example.com/g.jpg", "width": null, "height": null, "alt": null}]},
          {"type": "video", "video": {"url": "https://example.com/v.m3u8", "poster_url": null, "width": null, "height": null, "duration": 12.5}, "caption": null},
          {"type": "quote", "text": "Improvise!", "source": "The festival"},
          {"type": "link", "title": "Programme", "url": "https://www.moers-festival.de/programm"}
        ]}}
        """).article(id: 1)

        XCTAssertEqual(article.blocks, [
            .text(RichText(type: "doc", content: [RichText(type: "heading", attrs: .init(level: 2), content: [
                RichText(type: "text", text: "Head", marks: [.init(type: "link", attrs: .init(href: "https://example.com"))])
            ])])),
            .image(ContentImage(url: URL(string: "https://example.com/i.jpg")!, width: 800, height: 600, alt: "Stage"), caption: "On stage"),
            .gallery([ContentImage(url: URL(string: "https://example.com/g.jpg")!)]),
            .video(ContentVideo(url: URL(string: "https://example.com/v.m3u8")!, duration: 12.5), caption: nil),
            .quote(text: "Improvise!", source: "The festival"),
            .link(ContentLink(title: "Programme", url: URL(string: "https://www.moers-festival.de/programm")!)),
        ])
    }

    func testCacheKeepsAPageBetweenLaunches() async throws {
        var cache = NewsFeedCache()
        cache.fileURL = URL.temporaryDirectory.appending(path: "news-page-\(UUID().uuidString).json")
        let page = NewsPage(id: "news", title: "News", blocks: [
            .text(NewsTextBlock(id: "welcome", heading: "Hallo", text: RichText(plainText: "Moers"))),
            .banner(NewsBanner(id: "arrival", image: nil, title: "Anreise", target: .page(NewsPageReference(id: "p", title: "Anreise")))),
            .section(NewsSection(id: "latest", layout: .list, title: nil, items: [
                NewsItem(id: 1, kind: .article, title: "T", publishedAt: Date(timeIntervalSince1970: 1_795_942_813))
            ])),
        ])

        await cache.save(page)
        let loaded = await cache.load()
        XCTAssertEqual(loaded, page)

        await cache.save(nil)
        let forgotten = await cache.load()
        XCTAssertNil(forgotten)
    }

}
