import FestivalAPI
import Foundation
import HTTPTypes
import OpenAPIRuntime
import XCTest
@testable import moers_festival

@MainActor
final class APILocationEventServiceTests: XCTestCase {

    private var directory: URL!

    override func setUp() async throws {
        try await super.setUp()
        directory = URL.temporaryDirectory.appending(path: "map-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        LayerFileProtocol.reset()
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        try await super.tearDown()
    }

    func testForcedUpdateRevalidatesAndStoresTheLayersTheMapDraws() async throws {
        try Data("old".utf8).write(to: directory.appending(path: "medical_service.geojson"))
        try Data("last year".utf8).write(to: directory.appending(path: "camping.geojson"))
        LayerFileProtocol.answers = [
            "https://files.example/stages.geojson": (200, "stages"),
            "https://files.example/medical.geojson": (500, "error"),
            "https://files.example/unknown.geojson": (200, "unknown"),
        ]
        let layers = #"{"data": [{"key": "stages", "url": "https://files.example/stages.geojson"}, {"key": "medical_service", "url": "https://files.example/medical.geojson"}, {"key": "unknown", "url": "https://files.example/unknown.geojson"}]}"#
        let service = APILocationEventService(
            api: FestivalAPI(client: layerClient(#"{"data": []}"#), revalidatingClient: layerClient(layers)),
            session: LayerFileProtocol.session(),
            directory: directory
        )

        await service.updateLocalFestivalArchive(force: true)

        XCTAssertEqual(try String(contentsOf: directory.appending(path: "stages.geojson"), encoding: .utf8), "stages")
        XCTAssertEqual(try String(contentsOf: directory.appending(path: "medical_service.geojson"), encoding: .utf8), "old", "A failed download keeps the previous file.")
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appending(path: "unknown.geojson").path()))
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appending(path: "camping.geojson").path()), "A layer the server no longer offers is removed.")
        XCTAssertEqual(Set(LayerFileProtocol.requests.map(\.cachePolicy)), [.reloadRevalidatingCacheData])
        XCTAssertFalse(LayerFileProtocol.requests.contains { $0.url?.absoluteString == "https://files.example/unknown.geojson" })
    }

    func testOrdinaryUpdateMayAnswerFromTheCache() async throws {
        LayerFileProtocol.answers = ["https://files.example/stages.geojson": (200, "stages")]
        let layers = #"{"data": [{"key": "stages", "url": "https://files.example/stages.geojson"}]}"#
        let service = APILocationEventService(
            api: FestivalAPI(client: layerClient(layers), revalidatingClient: layerClient(#"{"data": []}"#)),
            session: LayerFileProtocol.session(),
            directory: directory
        )

        await service.updateLocalFestivalArchive(force: false)

        XCTAssertEqual(try String(contentsOf: directory.appending(path: "stages.geojson"), encoding: .utf8), "stages")
        XCTAssertEqual(LayerFileProtocol.requests.map(\.cachePolicy), [.useProtocolCachePolicy])
    }

    func testMapDrawsTheLayersItHasWhenOthersAreMissing() throws {
        let stages = #"{"type": "FeatureCollection", "features": [{"type": "Feature", "properties": {"name": "Hauptbühne", "type": "stage"}, "geometry": {"type": "Polygon", "coordinates": [[[6.6257, 51.4506], [6.6258, 51.4506], [6.6258, 51.4507], [6.6257, 51.4506]]]}}]}"#
        try Data(stages.utf8).write(to: directory.appending(path: "stages.geojson"))

        let collection = try FGDArchiveDecoder().decode(directory)

        XCTAssertFalse(collection.stages.isEmpty)
        XCTAssertTrue(collection.camping.isEmpty)
        XCTAssertTrue(collection.toilets.isEmpty)
    }

    private func layerClient(_ body: String) -> Client {
        Client(serverURL: URL(string: "https://moers.app/api")!, transport: LayerListTransport(body: body))
    }

}

private struct LayerListTransport: ClientTransport {
    let body: String

    func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
        (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(self.body))
    }
}

/// Answers layer file requests from `answers` and records them.
private final class LayerFileProtocol: URLProtocol, @unchecked Sendable {

    nonisolated(unsafe) static var answers: [String: (status: Int, body: String)] = [:]
    nonisolated(unsafe) static var requests: [URLRequest] = []
    private static let lock = NSLock()

    static func reset() {
        lock.withLock {
            answers = [:]
            requests = []
        }
    }

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [LayerFileProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let answer = Self.lock.withLock {
            Self.requests.append(request)
            return Self.answers[request.url?.absoluteString ?? ""] ?? (404, "")
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: answer.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(answer.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

}
