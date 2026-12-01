import Foundation
import HTTPTypes
import OpenAPIRuntime
import OpenAPIURLSession

extension Client {

    /// A client for the festival API at `serverURL` (e.g. `https://moers.app/api`).
    ///
    /// Every request is pinned to `festivalAPIVersion` and asks for the user's languages.
    /// `URLSession` handles caching and `ETag` revalidation.
    public static func festival(serverURL: URL, session: URLSession = .shared, preferredLanguages: [String] = Locale.preferredLanguages) -> Client {
        Client(
            serverURL: serverURL,
            transport: URLSessionTransport(configuration: .init(session: session)),
            middlewares: [FestivalHeadersMiddleware(version: festivalAPIVersion, preferredLanguages: preferredLanguages)]
        )
    }

}

/// Adds `Moers-Version` and `Accept-Language` to every request.
public struct FestivalHeadersMiddleware: ClientMiddleware {

    private let version: String
    private let acceptLanguage: String

    public init(version: String, preferredLanguages: [String]) {
        self.version = version
        self.acceptLanguage = preferredLanguages.prefix(4).enumerated()
            .map { index, language in index == 0 ? language : "\(language);q=\(String(format: "%.1f", 1 - Double(index) * 0.1))" }
            .joined(separator: ", ")
    }

    public func intercept(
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
