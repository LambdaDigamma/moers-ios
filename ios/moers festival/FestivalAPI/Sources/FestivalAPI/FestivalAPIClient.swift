import Foundation
import HTTPTypes
import OpenAPIRuntime
import OpenAPIURLSession

/// The clients of the festival API at a server URL (e.g. `https://moers.app/api`).
///
/// Every request is pinned to `festivalAPIVersion` and asks for the user's languages. Both
/// clients share the URL cache, so `ETag`s are reused.
public struct FestivalAPI: Sendable {

    /// Answers from the cache while a response is fresh (`Cache-Control: max-age`).
    public let client: Client

    /// Asks the server whether cached responses are still current, e.g. for pull to refresh.
    public let revalidatingClient: Client

    public init(serverURL: URL, cache: URLCache, preferredLanguages: [String] = Locale.preferredLanguages) {
        self.init(serverURL: serverURL, preferredLanguages: preferredLanguages) { policy in
            let configuration = URLSessionConfiguration.default
            configuration.urlCache = cache
            configuration.requestCachePolicy = policy
            return URLSessionTransport(configuration: .init(session: URLSession(configuration: configuration)))
        }
    }

    /// Both clients with the headers every request needs, over a transport per cache policy.
    init(serverURL: URL, preferredLanguages: [String], transport: (URLRequest.CachePolicy) -> any ClientTransport) {
        let middleware = FestivalHeadersMiddleware(version: festivalAPIVersion, preferredLanguages: preferredLanguages)
        client = Client(serverURL: serverURL, transport: transport(.useProtocolCachePolicy), middlewares: [middleware])
        revalidatingClient = Client(serverURL: serverURL, transport: transport(.reloadRevalidatingCacheData), middlewares: [middleware])
    }

    /// Clients with other transports, e.g. for tests.
    public init(client: Client, revalidatingClient: Client) {
        self.client = client
        self.revalidatingClient = revalidatingClient
    }

    /// The client for a load: revalidating, or the cache while fresh.
    public func client(revalidating: Bool) -> Client {
        revalidating ? revalidatingClient : client
    }

}

/// Adds `Moers-Version` and `Accept-Language` to every request.
struct FestivalHeadersMiddleware: ClientMiddleware {

    private let version: String
    private let acceptLanguage: String

    init(version: String, preferredLanguages: [String]) {
        self.version = version
        self.acceptLanguage = preferredLanguages.prefix(4).enumerated()
            .map { index, language in index == 0 ? language : "\(language);q=\(String(format: "%.1f", 1 - Double(index) * 0.1))" }
            .joined(separator: ", ")
    }

    func intercept(
        _ request: HTTPRequest,
        body: HTTPBody?,
        baseURL: URL,
        operationID: String,
        next: @Sendable (HTTPRequest, HTTPBody?, URL) async throws -> (HTTPResponse, HTTPBody?)
    ) async throws -> (HTTPResponse, HTTPBody?) {
        var request = request
        request.headerFields[HTTPField.Name("Moers-Version")!] = version
        if !acceptLanguage.isEmpty {
            request.headerFields[.acceptLanguage] = acceptLanguage
        }
        return try await next(request, body, baseURL)
    }

}
