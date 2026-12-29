import Core
import Foundation
import ModernNetworking

actor RubbishHTTPClient: HTTPClient {
    private let streets: Data
    private let pickups: Data
    private(set) var requests: [HTTPRequest] = []

    init(streets: Data, pickups: Data = Data("[]".utf8)) {
        self.streets = streets
        self.pickups = pickups
    }

    func load(_ request: HTTPRequest) async -> HTTPResult {
        requests.append(request)
        let body = request.path.hasSuffix("/pickups") ? pickups : streets
        let response = HTTPURLResponse(
            url: URL(fileURLWithPath: request.path), statusCode: 200, httpVersion: nil, headerFields: nil
        )!
        return .success(HTTPResponse(request, response, body))
    }
}
