import Foundation
import HTTPTypes
import OpenAPIRuntime
import Testing
@testable import FestivalAPI

/// Real responses of every operation decode with the generated client.
@Suite struct FestivalAPITests {

    private let client = Client(serverURL: URL(string: "https://moers.app/api")!, transport: FixtureTransport())

    @Test func eventsDecode() async throws {
        let events = try await client.festival_v2_events_index().ok.body.json.data
        #expect(events.count == 125)
        #expect(events[0].startDate == Date(timeIntervalSince1970: 1_749_222_000))
        #expect(events.contains { $0.image != nil })
        #expect(events.contains { !$0.body.isEmpty })
    }

    @Test func eventDecodes() async throws {
        let event = try await client.festival_v2_events_show(path: .init(event: 459)).ok.body.json.data
        #expect(event.id == 459)
    }

    @Test func venuesDecode() async throws {
        #expect(try await client.festival_v2_venues_index().ok.body.json.data.count == 10)
        #expect(try await client.festival_v2_venues_show(path: .init(venue: 1)).ok.body.json.data.id == 1)
    }

    @Test func newsDecodes() async throws {
        let feed = try await client.festival_v2_news_feed().ok.body.json.data
        #expect(feed.sections.map(\.id) == ["latest", "instagram"])
        #expect(feed.sections[1].link?.url == "https://www.instagram.com/moersfestival/")

        let article = try await client.festival_v2_news_show(path: .init(post: 78)).ok.body.json.data
        guard case .text(let text) = article.blocks.first else {
            Issue.record("Expected a text block")
            return
        }
        #expect(text.text._type == "doc")
    }

    @Test func pagesDecode() async throws {
        let screen = try await client.festival_v2_screens_news().ok.body.json.data
        #expect(screen.blocks.map(\.blockType) == ["text", "banner", "section", "section", "text"])
        guard case .banner(let banner) = screen.blocks[1] else {
            Issue.record("Expected a banner")
            return
        }
        #expect(banner.page?.id == "01a24c06-f161-701c-be69-4c919f287973")
        #expect(banner.image.width == 1600)

        let page = try await client.festival_v2_pages_show(path: .init(page: "01a24c06-f161-701c-be69-4c919f287973")).ok.body.json.data
        #expect(page.title == "Anreise")
        guard case .text(let text) = page.blocks.first else {
            Issue.record("Expected a text block")
            return
        }
        #expect(text.text.content?.last?._type == "bulletList")
    }

    @Test func appSettingsDecode() async throws {
        #expect(try await client.festival_v2_map_layers_index().ok.body.json.data.map(\.key).contains("stages"))
        #expect(try await client.festival_v2_stream_show().ok.body.json.data.eventIds.isEmpty)
        #expect(try await client.festival_v2_appConfig_show(query: .init(platform: .ios)).ok.body.json.data.forceUpdate == false)
    }

    @Test func bothClientsPinTheGeneratedVersionAndAskForTheUsersLanguages() async throws {
        let recorder = RequestRecorder()
        let api = FestivalAPI(serverURL: URL(string: "https://moers.app/api")!, preferredLanguages: ["de-DE", "en"]) { policy in
            RecordingTransport(policy: policy, recorder: recorder)
        }

        _ = try await api.client.festival_v2_stream_show()
        _ = try await api.revalidatingClient.festival_v2_stream_show()

        let requests = await recorder.requests
        #expect(requests.map(\.policy) == [.useProtocolCachePolicy, .reloadRevalidatingCacheData])
        for (_, request) in requests {
            #expect(request.headerFields[HTTPField.Name("Moers-Version")!] == festivalAPIVersion)
            #expect(request.headerFields[.acceptLanguage] == "de-DE, en;q=0.9")
        }
    }

    @Test func generatedVersionMatchesTheDocument() throws {
        let document = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "api/openapi-festival.yml")
        let text = try String(contentsOf: document, encoding: .utf8)
        #expect(text.contains("\n  version: '\(festivalAPIVersion)'\n"))
    }

}

private actor RequestRecorder {
    var requests: [(policy: URLRequest.CachePolicy, request: HTTPRequest)] = []
    func record(_ request: HTTPRequest, policy: URLRequest.CachePolicy) { requests.append((policy, request)) }
}

/// Records each request with the cache policy of its client and answers with a stream.
private struct RecordingTransport: ClientTransport {
    let policy: URLRequest.CachePolicy
    let recorder: RequestRecorder

    func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
        await recorder.record(request, policy: policy)
        return (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(#"{"data": {"url": null, "starts_at": null, "event_ids": []}}"#))
    }
}

private struct FixtureTransport: ClientTransport {
    func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
        let name = [
            "festival.v2.events.index": "events", "festival.v2.events.show": "event",
            "festival.v2.venues.index": "venues", "festival.v2.venues.show": "venue",
            "festival.v2.news.feed": "news-feed", "festival.v2.news.show": "news-article",
            "festival.v2.screens.news": "news-screen", "festival.v2.pages.show": "page",
            "festival.v2.map.layers.index": "map-layers", "festival.v2.stream.show": "stream",
            "festival.v2.app-config.show": "app-config",
        ][operationID]!
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(try Data(contentsOf: url)))
    }
}

private extension Components.Schemas.PageBlock {
    var blockType: String {
        switch self {
        case .section: "section"
        case .text: "text"
        case .banner: "banner"
        }
    }
}
