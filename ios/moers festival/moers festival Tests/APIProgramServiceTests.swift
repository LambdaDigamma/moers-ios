import Events
import FestivalAPI
import Foundation
import HTTPTypes
import OpenAPIRuntime
import XCTest
@testable import moers_festival

@MainActor
final class APIProgramServiceTests: XCTestCase {

    /// Answers each operation with its body.
    private struct StubTransport: ClientTransport {
        let bodies: [String: String]

        func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
            (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(bodies[operationID] ?? "{}"))
        }
    }

    private var contentStore: EventContentStore!

    override func setUp() async throws {
        try await super.setUp()
        contentStore = EventContentStore(fileURL: URL.temporaryDirectory.appending(path: "event-content-\(UUID().uuidString).json"))
    }

    private func service() -> APIProgramService {
        let client = Client(serverURL: URL(string: "https://moers.app/api")!, transport: StubTransport(bodies: [
            "festival.v2.events.index": """
            {"data": [
              {"id": 460, "title": "Opening Night", "start_date": "2025-06-06T15:00:00Z", "end_date": "2025-06-06T15:45:00Z",
               "schedule_display": "date", "open_end": true, "artists": ["Zhao Cong (objects)"], "venue_id": 1,
               "url": "https://moers.app/de/festival25/e/opening", "image": {"url": "https://example.com/e.jpg", "width": 1200, "height": 675, "alt": null, "credits": "Photo"},
               "body": [{"type": "text", "text": {"type": "doc", "content": [{"type": "paragraph", "content": [{"type": "text", "text": "Big band."}]}]}}]},
              {"id": 461, "title": "Unscheduled", "start_date": null, "end_date": null, "schedule_display": "hidden",
               "open_end": false, "artists": [], "venue_id": null, "url": null, "body": []}
            ]}
            """,
            "festival.v2.venues.index": """
            {"data": [{"id": 1, "name": "Festivalhalle", "street_name": "Filder Str.", "street_number": "142", "address_addition": null,
                       "postal_code": "47447", "postal_town": "Moers", "coordinate": {"latitude": 51.451, "longitude": 6.624}}]}
            """,
        ]))
        return APIProgramService(api: FestivalAPI(client: client, revalidatingClient: client), contentStore: contentStore)
    }

    func testProgramMapsEventsWithTheirVenueAndKeepsTheirContent() async throws {
        let events = try await service().index(cacheMode: .cached, withPages: false).data

        let opening = try XCTUnwrap(events.first)
        XCTAssertEqual(opening.id, 460)
        XCTAssertEqual(opening.name, "Opening Night")
        XCTAssertEqual(opening.startDate, Date(timeIntervalSince1970: 1_749_222_000))
        XCTAssertEqual(opening.scheduleDisplayMode, .date)
        XCTAssertTrue(opening.isOpenEnd)
        XCTAssertEqual(opening.artists, ["Zhao Cong (objects)"])
        XCTAssertEqual(opening.placeID, 1)
        XCTAssertEqual(opening.place?.name, "Festivalhalle")
        XCTAssertEqual(opening.place?.lat, 51.451)
        XCTAssertEqual(opening.url, "https://moers.app/de/festival25/e/opening")

        XCTAssertNil(events[1].place)
        XCTAssertEqual(events[1].scheduleDisplayMode, .hidden)

        let content = await contentStore.content(of: 460)
        XCTAssertEqual(content?.image?.credits, "Photo")
        XCTAssertEqual(content?.image?.width, 1200)
        XCTAssertEqual(content?.body, [.text(RichText(type: "doc", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: "Big band.")])]))])
        let unscheduled = await contentStore.content(of: 461)
        XCTAssertEqual(unscheduled, EventContent(image: nil, body: []))
    }

    func testVenuesBecomePlaces() async throws {
        let places = try await service().getPlaces().data

        XCTAssertEqual(places.map(\.id), [1])
        XCTAssertEqual(places.first?.streetName, "Filder Str.")
        XCTAssertEqual(places.first?.postalCode, "47447")
    }

}
