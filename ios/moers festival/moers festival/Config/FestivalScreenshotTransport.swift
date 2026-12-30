#if DEBUG && targetEnvironment(simulator)
import FactoryKit
import FestivalAPI
import Foundation
import HTTPTypes
import OpenAPIRuntime

/// Replays the same v2 responses as the Android capture. No request falls back to production.
nonisolated struct FestivalScreenshotTransport: ClientTransport {
    let directory: URL
    let eventID: Int

    @MainActor
    static func installIfRequested() {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["FESTIVAL_SCREENSHOT_DIRECTORY"],
              let eventID = environment["FESTIVAL_SCREENSHOT_EVENT"].flatMap(Int.init) else { return }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        let transport = Self(directory: directory, eventID: eventID)
        let client = Client(serverURL: URL(string: "https://festival.invalid/api")!, transport: transport)
        let api = FestivalAPI(client: client, revalidatingClient: client)
        let container = Container.shared
        container.festivalAPI.register { api }
        container.appDatabase.register { AppDatabase.empty() }
        container.eventContentStore.register { EventContentStore(fileURL: URL.temporaryDirectory.appending(path: "snapshot-events.json")) }
        container.venuePictureStore.register { VenuePictureStore(fileURL: URL.temporaryDirectory.appending(path: "snapshot-venues.json")) }
        // The map reads the captured GeoJSON directly. Disable the layer download.
        container.locationEventService.register { APILocationEventService(api: api, directory: nil) }
    }

    func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String) async throws -> (HTTPResponse, HTTPBody?) {
        guard let path = request.path?.split(separator: "?").first, path.hasPrefix("/v2/festival/") else {
            throw URLError(.unsupportedURL)
        }
        let endpoint = String(path.dropFirst("/v2/festival/".count))
        let parts = endpoint.split(separator: "/")
        let data: Data
        if let collection = parts.first, collection == "events" || collection == "venues" {
            let id = parts.count == 2 ? Int(parts[1]) : nil
            data = try program(String(collection), id: id)
        } else {
            data = try Data(contentsOf: directory.appending(path: endpoint + ".json"))
        }
        return (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(data))
    }

    private func program(_ collection: String, id: Int?) throws -> Data {
        let data = try Data(contentsOf: directory.appending(path: collection + ".json"))
        guard let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              var rows = payload["data"] as? [[String: Any]] else { throw URLError(.cannotParseResponse) }
        for index in rows.indices {
            if collection == "events", rows[index]["id"] as? Int == eventID,
               var image = rows[index]["image"] as? [String: Any] {
                image["url"] = directory.appending(path: "hero.jpg").absoluteString
                rows[index]["image"] = image
            } else {
                rows[index].removeValue(forKey: "image")
            }
        }
        if let id {
            guard let row = rows.first(where: { $0["id"] as? Int == id }) else { throw URLError(.resourceUnavailable) }
            return try JSONSerialization.data(withJSONObject: ["data": row])
        }
        return try JSONSerialization.data(withJSONObject: ["data": rows])
    }
}
#endif
