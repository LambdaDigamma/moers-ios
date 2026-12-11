//
//  AppUpdateFeatureTests.swift
//  AppUpdateFeatureTests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

@testable import AppUpdateFeature
import Foundation
import Testing

@Suite("AppUpdateFeature")
@MainActor
struct AppUpdateFeatureTests {
    @Test("Compares numeric app versions")
    func comparesNumericVersions() {
        #expect(AppVersion.compare("2.10.0", "2.9.9") == .orderedDescending)
        #expect(AppVersion.compare("2.4", "2.4.0") == .orderedSame)
        #expect(AppVersion.compare("1.0.0", "1.0.1") == .orderedAscending)
    }

    @Test("Decodes App Store lookup and reports available update")
    func decodesAppStoreLookup() async throws {
        let fetcher = AppStoreUpdateStatusFetcher(
            lookup: .appID("123456"),
            currentVersionProvider: { "2.4.1" },
            dataLoader: { _ in
                Data("""
                {
                    "results": [
                        {
                            "version": "2.5.0",
                            "trackViewUrl": "https://apps.apple.com/app/id123456"
                        }
                    ]
                }
                """.utf8)
            }
        )

        let status = try await fetcher.fetchStatus()

        guard case .updateAvailable(let update) = status else {
            Issue.record("Expected an available update.")
            return
        }

        #expect(update.version == "2.5.0")
        #expect(update.storeURL.absoluteString == "https://apps.apple.com/app/id123456")
    }

    @MainActor
    @Test("Persists banner dismissal per version")
    func persistsBannerDismissalPerVersion() throws {
        let suiteName = "AppUpdateFeatureTests.\(UUID().uuidString)"
        let userDefaults = try #require(UserDefaults(suiteName: suiteName))
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        let persistence = AppUpdatePersistence(userDefaults: userDefaults, keyPrefix: "test")

        #expect(persistence.didDismissBanner(for: "2.5.0") == false)
        persistence.dismissBanner(for: "2.5.0")
        #expect(persistence.didDismissBanner(for: "2.5.0") == true)
        #expect(persistence.didDismissBanner(for: "2.6.0") == false)
    }

    @MainActor
    @Test("Shows soft banner only when update is available and not dismissed")
    func showsSoftBanner() async throws {
        let userDefaults = try #require(UserDefaults(suiteName: "AppUpdateFeatureTests.\(UUID().uuidString)"))
        let controller = AppUpdateController(
            statusFetcher: StubStatusFetcher(result: .success(.updateAvailable(.fixture(version: "2.5.0")))),
            remoteConfigurationLoader: StubRemoteConfigurationLoader(configuration: .disabled),
            persistence: AppUpdatePersistence(userDefaults: userDefaults, keyPrefix: "test"),
            fallbackStoreURL: .fallback
        )

        await controller.refresh()

        #expect(controller.banner?.version == "2.5.0")
        #expect(controller.forcedSheet == nil)

        controller.dismissBanner()
        await controller.refresh()

        #expect(controller.banner == nil)
    }

    @MainActor
    @Test("Shows forced sheet with fallback URL when lookup fails")
    func showsForcedSheetWithFallbackOnLookupFailure() async {
        let controller = AppUpdateController(
            statusFetcher: StubStatusFetcher(result: .failure(StubError.lookupFailed)),
            remoteConfigurationLoader: StubRemoteConfigurationLoader(
                configuration: RemoteAppUpdateConfiguration(forceUpdate: true, enableClosing: false)
            ),
            fallbackStoreURL: .fallback
        )

        await controller.refresh()

        #expect(controller.banner == nil)
        #expect(controller.forcedSheet?.version == nil)
        #expect(controller.forcedSheet?.storeURL == .fallback)
        #expect(controller.forcedSheet?.allowsDismissal == false)
    }

    @MainActor
    @Test("Does not force update when installed version is current")
    func doesNotForceWhenCurrent() async {
        let controller = AppUpdateController(
            statusFetcher: StubStatusFetcher(result: .success(.upToDate)),
            remoteConfigurationLoader: StubRemoteConfigurationLoader(
                configuration: RemoteAppUpdateConfiguration(forceUpdate: true, enableClosing: false)
            ),
            fallbackStoreURL: .fallback
        )

        await controller.refresh()

        #expect(controller.banner == nil)
        #expect(controller.forcedSheet == nil)
    }

    @Test("Skips a refresh inside the minimum interval and refreshes again after it")
    func throttlesStaleRefreshes() async {
        let fetcher = CountingStatusFetcher()
        var now = Date(timeIntervalSince1970: 0)
        let controller = AppUpdateController(
            statusFetcher: fetcher,
            remoteConfigurationLoader: StubRemoteConfigurationLoader(configuration: .disabled),
            fallbackStoreURL: .fallback,
            minimumRefreshInterval: 60,
            now: { now }
        )

        await controller.refreshIfStale()
        now += 59
        await controller.refreshIfStale()
        #expect(fetcher.count == 1)

        now += 1
        await controller.refreshIfStale()
        #expect(fetcher.count == 2)
    }

    @Test("Retries a failed lookup without waiting for the minimum interval")
    func retriesFailedLookups() async {
        let fetcher = CountingStatusFetcher()
        fetcher.fails = true
        let controller = AppUpdateController(
            statusFetcher: fetcher,
            remoteConfigurationLoader: StubRemoteConfigurationLoader(configuration: .disabled),
            fallbackStoreURL: .fallback,
            minimumRefreshInterval: 60,
            now: { Date(timeIntervalSince1970: 0) }
        )

        await controller.refreshIfStale()
        await controller.refreshIfStale()

        #expect(fetcher.count == 2)
    }

    @Test("Treats a failing remote configuration as not forced")
    func fallsBackToBannerWhenRemoteConfigurationFails() async throws {
        let userDefaults = try #require(UserDefaults(suiteName: "AppUpdateFeatureTests.\(UUID().uuidString)"))
        let controller = AppUpdateController(
            statusFetcher: StubStatusFetcher(result: .success(.updateAvailable(.fixture(version: "2.5.0")))),
            remoteConfigurationLoader: FailingRemoteConfigurationLoader(),
            persistence: AppUpdatePersistence(userDefaults: userDefaults, keyPrefix: "test"),
            fallbackStoreURL: .fallback
        )

        await controller.refresh()

        #expect(controller.banner?.version == "2.5.0")
        #expect(controller.forcedSheet == nil)
    }

    @Test("Shows nothing when the installed version is newer than the store")
    func showsNothingWhenNewerVersionIsInstalled() async {
        let controller = AppUpdateController(
            statusFetcher: StubStatusFetcher(result: .success(.newerVersionInstalled)),
            remoteConfigurationLoader: StubRemoteConfigurationLoader(
                configuration: RemoteAppUpdateConfiguration(forceUpdate: true, enableClosing: false)
            ),
            fallbackStoreURL: .fallback
        )

        await controller.refresh()

        #expect(controller.banner == nil)
        #expect(controller.forcedSheet == nil)
    }

    #if DEBUG
    @Test("Parses update testing launch arguments")
    func parsesUpdateTestingLaunchArguments() {
        #expect(AppUpdateTestingMode(launchArguments: ["App", "-AppUpdateTestingMode", "banner"]) == .banner)
        #expect(AppUpdateTestingMode(launchArguments: ["App", "-AppUpdateTestingMode=forcedSheet"]) == .forcedSheet)
        #expect(AppUpdateTestingMode(launchArguments: ["App", "-AppUpdateTestingMode", "forcedSheetRequired"]) == .forcedSheetRequired)
        #expect(AppUpdateTestingMode(launchArguments: ["App", "-AppUpdateTestingMode", "unknown"]) == nil)
        #expect(AppUpdateTestingMode(launchArguments: ["App"]) == nil)
    }

    @MainActor
    @Test("Testing banner mode presents a soft banner")
    func testingBannerModePresentsSoftBanner() async {
        let controller = AppUpdateController(
            testingMode: .banner,
            storeURL: .fallback,
            version: "9.9.9"
        )

        await controller.refresh()

        #expect(controller.banner?.version == "9.9.9")
        #expect(controller.banner?.allowsDismissal == true)
        #expect(controller.forcedSheet == nil)
    }

    @MainActor
    @Test("Testing forced sheet modes control dismissal")
    func testingForcedSheetModesControlDismissal() async {
        let dismissibleController = AppUpdateController(
            testingMode: .forcedSheet,
            storeURL: .fallback,
            version: "9.9.9"
        )
        let requiredController = AppUpdateController(
            testingMode: .forcedSheetRequired,
            storeURL: .fallback,
            version: "9.9.9"
        )

        await dismissibleController.refresh()
        await requiredController.refresh()

        #expect(dismissibleController.banner == nil)
        #expect(dismissibleController.forcedSheet?.allowsDismissal == true)
        #expect(requiredController.banner == nil)
        #expect(requiredController.forcedSheet?.allowsDismissal == false)
    }
    #endif

}
