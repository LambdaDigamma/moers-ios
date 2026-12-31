import Core
import Foundation
import ModernNetworking

actor MapLocationHTTPClient: HTTPClient {
    private let locationsStatus: Int
    private let json: String
    private(set) var paths: [String] = []

    init(status: Int = 200, json: String) {
        self.locationsStatus = status
        self.json = json
    }

    func load(_ request: HTTPRequest) async -> HTTPResult {
        paths.append(request.path)
        let status = request.path == "locations" ? locationsStatus : 200
        guard let url = URL(string: "https://fixtures.invalid"),
              let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) else {
            return .failure(HTTPError(.invalidResponse, request))
        }
        let body = status == 200 ? json : "{}"
        return .success(HTTPResponse(request, response, Data(body.utf8)))
    }
}
