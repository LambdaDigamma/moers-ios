//
//  AppStoreUpdateStatusFetcher.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

nonisolated public struct AppStoreUpdateStatusFetcher: AppStoreUpdateStatusFetching {
    
    public enum Lookup: Equatable, Sendable {
        case appID(String)
        case bundleID(String)
    }

    public enum FetchError: LocalizedError, Sendable {
        case missingCurrentVersion
        case missingMetadata
        case invalidLookupURL

        public var errorDescription: String? {
            switch self {
                case .missingCurrentVersion:
                    return String(
                        localized: "The current app version could not be resolved.",
                        bundle: .module,
                        comment: "Error shown when the app cannot read its installed version."
                    )
                case .missingMetadata:
                    return String(
                        localized: "The App Store lookup response did not include app metadata.",
                        bundle: .module,
                        comment: "Error shown when the App Store lookup response is empty or missing metadata."
                    )
                case .invalidLookupURL:
                    return String(
                        localized: "The App Store lookup URL could not be built.",
                        bundle: .module,
                        comment: "Error shown when the app cannot construct the App Store lookup URL."
                    )
            }
        }
    }

    private let lookup: Lookup
    private let countryCode: String?
    private let languageCode: String?
    private let currentVersionProvider: @Sendable () -> String?
    private let dataLoader: @Sendable (URL) async throws -> Data
    private let decoder: JSONDecoder

    /// - Parameters:
    ///   - countryCode: The App Store storefront to ask, which sets the language of the release notes.
    ///     Defaults to the device's region. A storefront that does not carry the app falls back to the default one.
    ///   - languageCode: Which of the storefront's languages the release notes are in. Defaults to the language
    ///     the app runs in, so the notes match the rest of the update sheet.
    public init(
        lookup: Lookup,
        countryCode: String? = Locale.current.region?.identifier,
        languageCode: String? = Bundle.main.preferredLocalizations.first,
        currentVersionProvider: @escaping @Sendable () -> String? = {
            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        },
        urlSession: URLSession = .shared
    ) {
        self.init(
            lookup: lookup,
            countryCode: countryCode,
            languageCode: languageCode,
            currentVersionProvider: currentVersionProvider,
            dataLoader: { url in
                try await urlSession.data(from: url).0
            }
        )
    }

    init(
        lookup: Lookup,
        countryCode: String? = nil,
        languageCode: String? = nil,
        currentVersionProvider: @escaping @Sendable () -> String?,
        dataLoader: @escaping @Sendable (URL) async throws -> Data,
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.lookup = lookup
        self.countryCode = countryCode.flatMap { $0.isEmpty ? nil : $0 }
        self.languageCode = languageCode.flatMap { Locale.Language(identifier: $0).languageCode?.identifier }
        self.currentVersionProvider = currentVersionProvider
        self.dataLoader = dataLoader
        self.decoder = decoder
    }

    public func fetchStatus() async throws -> AppStoreUpdateStatus {
        guard let currentVersion = currentVersionProvider() else {
            throw FetchError.missingCurrentVersion
        }

        let metadata = try await fetchMetadata()

        switch AppVersion.compare(currentVersion, metadata.version) {
            case .orderedDescending:
                return .newerVersionInstalled
            case .orderedSame:
                return .upToDate
            case .orderedAscending:
                return .updateAvailable(
                    AppStoreUpdate(
                        version: metadata.version,
                        storeURL: metadata.trackViewUrl,
                        releaseNotes: metadata.releaseNotes?.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                )
        }
    }

    /// Asks the user's storefront first, for release notes in their language. That storefront may not carry
    /// the app or may not exist, so without a result there the default storefront is asked instead.
    private func fetchMetadata() async throws -> AppStoreMetadata {
        if let countryCode, let metadata = try? await fetchMetadata(countryCode: countryCode) {
            return metadata
        }

        return try await fetchMetadata(countryCode: nil)
    }

    private func fetchMetadata(countryCode: String?) async throws -> AppStoreMetadata {
        let data = try await dataLoader(try lookupURL(countryCode: countryCode))
        let response = try decoder.decode(AppStoreLookupResponse.self, from: data)

        guard let metadata = response.results.first else {
            throw FetchError.missingMetadata
        }

        return metadata
    }

    private func lookupURL(countryCode: String?) throws -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "itunes.apple.com"
        components.path = "/lookup"

        switch lookup {
            case .appID(let appID):
                components.queryItems = [URLQueryItem(name: "id", value: appID)]
            case .bundleID(let bundleID):
                components.queryItems = [URLQueryItem(name: "bundleId", value: bundleID)]
        }

        if let countryCode {
            components.queryItems?.append(URLQueryItem(name: "country", value: countryCode))
        }

        if let languageCode {
            components.queryItems?.append(URLQueryItem(name: "lang", value: languageCode))
        }

        guard let url = components.url else {
            throw FetchError.invalidLookupURL
        }

        return url
    }
}
