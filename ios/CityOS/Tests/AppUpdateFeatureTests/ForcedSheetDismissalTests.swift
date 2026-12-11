//
//  ForcedSheetDismissalTests.swift
//  AppUpdateFeatureTests
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

@testable import AppUpdateFeature
import Foundation
import Testing

@Suite("Forced sheet dismissal")
struct ForcedSheetDismissalTests {
    @MainActor
    @Test("Keeps a closed forced sheet away for 24 hours, across launches")
    func hidesClosedForcedSheetForADay() async throws {
        let userDefaults = try #require(UserDefaults(suiteName: "AppUpdateFeatureTests.\(UUID().uuidString)"))
        var now = Date(timeIntervalSince1970: 0)
        func makeController() -> AppUpdateController {
            AppUpdateController(
                statusFetcher: StubStatusFetcher(result: .success(.updateAvailable(.fixture(version: "2.5.0")))),
                remoteConfigurationLoader: StubRemoteConfigurationLoader(
                    configuration: RemoteAppUpdateConfiguration(forceUpdate: true, enableClosing: true)
                ),
                persistence: AppUpdatePersistence(userDefaults: userDefaults, keyPrefix: "test"),
                fallbackStoreURL: .fallback,
                now: { now }
            )
        }
        let controller = makeController()

        await controller.refresh()
        #expect(controller.forcedSheet?.version == "2.5.0")

        controller.dismissForcedSheet()
        now += 24 * 60 * 60 - 1
        await controller.refresh()
        let relaunchedController = makeController()
        await relaunchedController.refresh()

        #expect(controller.forcedSheet == nil)
        #expect(relaunchedController.forcedSheet == nil)

        now += 1
        await controller.refresh()

        #expect(controller.forcedSheet?.version == "2.5.0")
    }

    @MainActor
    @Test("Shows a required sheet even within 24 hours of closing the closable one")
    func showsRequiredSheetAfterClosingClosableOne() async throws {
        let userDefaults = try #require(UserDefaults(suiteName: "AppUpdateFeatureTests.\(UUID().uuidString)"))
        func makeController(enableClosing: Bool) -> AppUpdateController {
            AppUpdateController(
                statusFetcher: StubStatusFetcher(result: .success(.updateAvailable(.fixture(version: "2.5.0")))),
                remoteConfigurationLoader: StubRemoteConfigurationLoader(
                    configuration: RemoteAppUpdateConfiguration(forceUpdate: true, enableClosing: enableClosing)
                ),
                persistence: AppUpdatePersistence(userDefaults: userDefaults, keyPrefix: "test"),
                fallbackStoreURL: .fallback,
                now: { Date(timeIntervalSince1970: 0) }
            )
        }
        let closableController = makeController(enableClosing: true)
        await closableController.refresh()
        closableController.dismissForcedSheet()

        let requiredController = makeController(enableClosing: false)
        await requiredController.refresh()

        #expect(requiredController.forcedSheet?.allowsDismissal == false)
    }
}
