import Events
import FactoryKit
import FestivalAPI
import GRDB
import Foundation
import HTTPTypes
import OpenAPIRuntime
import XCTest
@testable import moers_festival

@MainActor
final class APIProgramServiceTests: XCTestCase {

    /// The operations a stub transport was asked for.
    private final class OperationLog: @unchecked Sendable {
        private let lock = NSLock()
        private var operations: [String] = []

        func record(_ operationID: String) { lock.withLock { operations.append(operationID) } }
        func count(of operationID: String) -> Int { lock.withLock { operations.filter { $0 == operationID }.count } }
    }

    /// Answers each operation with its body.
    private struct StubTransport: ClientTransport {
        var log: OperationLog?
        let bodies: [String: String]

        func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
            log?.record(operationID)
            return (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(bodies[operationID] ?? "{}"))
        }
    }

    private var contentStore: EventContentStore!
    private var venuePictures: VenuePictureStore!

    override func setUp() async throws {
        try await super.setUp()
        contentStore = EventContentStore(fileURL: URL.temporaryDirectory.appending(path: "event-content-\(UUID().uuidString).json"))
        venuePictures = VenuePictureStore(fileURL: URL.temporaryDirectory.appending(path: "venue-pictures-\(UUID().uuidString).json"))
    }

    private func service(log: OperationLog? = nil) -> APIProgramService {
        APIProgramService(api: api(log: log), contentStore: contentStore, venuePictures: venuePictures)
    }

    private func api(log: OperationLog? = nil) -> FestivalAPI {
        let client = Client(serverURL: URL(string: "https://moers.app/api")!, transport: StubTransport(log: log, bodies: [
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
                       "postal_code": "47447", "postal_town": "Moers", "coordinate": {"latitude": 51.451, "longitude": 6.624},
                       "image": {"url": "https://example.com/hall.jpg", "width": 1600, "height": 900, "alt": "The hall", "credits": "Venue photo"}},
                      {"id": 2, "name": "Park", "street_name": null, "street_number": null, "address_addition": null,
                       "postal_code": null, "postal_town": null, "coordinate": {"latitude": 51.45, "longitude": 6.62}}]}
            """,
            "festival.v2.events.show": """
            {"data": {"id": 460, "title": "Opening Night", "start_date": "2025-06-06T15:00:00Z", "end_date": "2025-06-06T15:45:00Z",
               "schedule_display": "date", "open_end": true, "artists": ["Zhao Cong (objects)"], "venue_id": 1,
               "url": "https://moers.app/de/festival25/e/opening", "image": {"url": "https://example.com/e.jpg", "width": 1200, "height": 675, "alt": null, "credits": "Photo"},
               "body": [{"type": "text", "text": {"type": "doc", "content": [{"type": "paragraph", "content": [{"type": "text", "text": "Big band."}]}]}}]}}
            """,
            "festival.v2.venues.show": """
            {"data": {"id": 1, "name": "Festivalhalle", "street_name": "Filder Str.", "street_number": "142", "address_addition": null,
                      "postal_code": "47447", "postal_town": "Moers", "coordinate": {"latitude": 51.451, "longitude": 6.624}}}
            """,
            "festival.v2.stream.show": """
            {"data": {"url": "https://stream.example.com/live.m3u8", "starts_at": "2025-06-06T15:00:00Z", "event_ids": [461, 999, 460]}}
            """,
        ]))
        return FestivalAPI(client: client, revalidatingClient: client)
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
        XCTAssertEqual(content?.body, [.text(RichText(type: "doc", content: [RichText(type: "paragraph", content: [RichText(type: "text", text: "Big band.")])]))])
        let unscheduled = await contentStore.content(of: 461)
        XCTAssertEqual(unscheduled, EventContent(body: []))
    }

    /// `Place` has no picture; the venue pictures are kept next to it.
    func testVenuePicturesAreKeptForTheVenueDetail() async throws {
        let places = try await service().getPlaces().data

        let picture = await venuePictures.content(of: 1)
        XCTAssertEqual(picture?.url, URL(string: "https://example.com/hall.jpg"))
        XCTAssertEqual(picture?.width, 1600)
        XCTAssertEqual(picture?.credits, "Venue photo")
        let none = await venuePictures.content(of: 2)
        XCTAssertNil(none)

        Container.shared.venuePictureStore.register { [venuePictures] in venuePictures! }
        defer { Container.shared.venuePictureStore.reset() }
        let model = VenueDetailViewModel(placeID: 1, initialPlace: places.first)
        for _ in 0..<100 where model.picture == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(model.picture?.alt, "The hall")
    }

    /// Pull to refresh asks the server; an ordinary load may answer from the HTTP cache.
    func testRefreshUsesTheRevalidatingClient() async throws {
        func client(title: String) -> Client {
            Client(serverURL: URL(string: "https://moers.app/api")!, transport: StubTransport(bodies: [
                "festival.v2.events.index": #"{"data": [{"id": 1, "title": "\#(title)", "start_date": null, "end_date": null, "schedule_display": "hidden", "open_end": false, "artists": [], "venue_id": null, "url": null, "body": []}]}"#,
                "festival.v2.venues.index": #"{"data": []}"#,
            ]))
        }
        let service = APIProgramService(api: FestivalAPI(client: client(title: "Cached"), revalidatingClient: client(title: "Fresh")), contentStore: contentStore, venuePictures: venuePictures)

        let loaded = try await service.index(cacheMode: .cached, withPages: false).data
        let refreshed = try await service.index(cacheMode: .revalidate, withPages: false).data

        XCTAssertEqual(loaded.map(\.name), ["Cached"])
        XCTAssertEqual(refreshed.map(\.name), ["Fresh"])
    }

    /// Unchanged refreshes must not rewrite every event: the store skips equal records.
    func testMappingTheSameProgramTwiceGivesEqualRecords() async throws {
        let first = try await service().index(cacheMode: .cached, withPages: false).data.map { $0.toRecord() }
        let second = try await service().index(cacheMode: .cached, withPages: false).data.map { $0.toRecord() }

        XCTAssertEqual(first, second)
    }

    func testVenuesBecomePlaces() async throws {
        let places = try await service().getPlaces().data

        XCTAssertEqual(places.map(\.id), [1, 2])
        XCTAssertEqual(places.first?.streetName, "Filder Str.")
        XCTAssertEqual(places.first?.postalCode, "47447")
    }


    func testEventDetailReadsTheStoredContentOfItsEvent() async throws {
        let database = try AppDatabase(try DatabaseQueue())
        let repository = EventRepository(store: EventStore(writer: database.dbWriter, reader: database.reader), service: service(), pageStore: nil)
        try await repository.refreshEvents()
        Container.shared.eventRepository.register { repository }
        Container.shared.eventContentStore.register { [contentStore] in contentStore! }
        defer {
            Container.shared.eventRepository.reset()
            Container.shared.eventContentStore.reset()
        }

        let model = EventDetailViewModel(eventID: 460)
        model.reload()
        for _ in 0..<100 where model.content == nil || model.image == nil {
            try await Task.sleep(for: .milliseconds(10))
        }

        XCTAssertEqual(model.image?.credits, "Photo")
        XCTAssertEqual(model.content?.body.count, 1)
        XCTAssertEqual(model.image?.url, URL(string: "https://example.com/e.jpg"))
        XCTAssertEqual(model.image?.width, 1200)
    }


    /// An event opened from a push or a link before the first program refresh.
    func testEventDetailLoadsItsEventWhenItsContentWasNeverStored() async throws {
        let log = OperationLog()
        let database = try AppDatabase(try DatabaseQueue())
        let repository = EventRepository(store: EventStore(writer: database.dbWriter, reader: database.reader), service: service(log: log), placeStore: PlaceStore(writer: database.dbWriter, reader: database.reader), pageStore: nil)
        Container.shared.eventRepository.register { repository }
        Container.shared.eventContentStore.register { [contentStore] in contentStore! }
        defer {
            Container.shared.eventRepository.reset()
            Container.shared.eventContentStore.reset()
        }

        let model = EventDetailViewModel(eventID: 460)
        model.reload()
        for _ in 0..<200 where model.content == nil || model.event == nil {
            try await Task.sleep(for: .milliseconds(10))
        }

        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(log.count(of: "festival.v2.events.show"), 1, "The detail loads its event once, not on every store update.")
        XCTAssertEqual(model.event?.name, "Opening Night")
        XCTAssertEqual(model.location?.name, "Festivalhalle")
        XCTAssertEqual(model.content?.body.count, 1)
        XCTAssertEqual(model.image?.credits, "Photo")
    }

    func testEventsKeepWhatTheScreensReadThroughTheEventStore() async throws {
        let stored = try await service().index(cacheMode: .cached, withPages: false).data
            .map { $0.toRecord().toBase() }

        let opening = try XCTUnwrap(stored.first)
        XCTAssertEqual(opening.url, "https://moers.app/de/festival25/e/opening")
        XCTAssertEqual(opening.artists, ["Zhao Cong (objects)"])
        XCTAssertEqual(opening.scheduleDisplayMode, .date)
        XCTAssertTrue(opening.isOpenEnd)
        XCTAssertEqual(opening.placeID, 1)
        XCTAssertEqual(opening.headerMedia?.fullURL, "https://example.com/e.jpg")
        XCTAssertEqual(opening.headerMedia?.responsiveWidth, 1200)
        XCTAssertEqual(opening.headerMedia?.credits, "Photo")
        XCTAssertNil(stored[1].headerMedia)
    }


    func testStreamListsItsEventsInOrderAndLeavesOutUnknownOnes() async throws {
        let stream = try await api().streamConfig()

        XCTAssertEqual(stream.processedStreamURL, URL(string: "https://stream.example.com/live.m3u8"))
        XCTAssertEqual(stream.startDate, Date(timeIntervalSince1970: 1_749_222_000))
        XCTAssertEqual(stream.events.map(\.id), [461, 460])
        XCTAssertEqual(stream.events.last?.name, "Opening Night")
    }

}
