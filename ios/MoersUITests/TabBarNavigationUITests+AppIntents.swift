import AppIntents
import AppIntentsTesting
import Core
import CoreTransferable
import GeoToolbox
import UniformTypeIdentifiers
import XCTest

extension TabBarNavigationUITests {
    func testShortcutExamplesAndNavigationInGerman() async throws {
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .de)
        defer { app.terminate() }
        let other = app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 10))
        other.tap()
        let shortcuts = app.cells["other.shortcuts"]
        XCTAssertTrue(shortcuts.waitForExistence(timeout: 5))
        XCTAssertEqual(shortcuts.label, "Siri & Kurzbefehle")
        shortcuts.tap()
        XCTAssertTrue(app.navigationBars["Siri & Kurzbefehle"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Finde freie Parkplätze mit Mein Moers"].exists)
        XCTAssertTrue(app.staticTexts["Frag Mein Moers nach der nächsten Müllabfuhr"].exists)
        XCTAssertFalse(app.buttons["Shortcuts.wasteSettings"].exists)
        let link = app.buttons["Shortcuts.open"]
        XCTAssertTrue(link.isHittable)
        if #available(iOS 27.3, *) {
            XCTAssertEqual(link.label, "Kurzbefehl erstellen")
        } else {
            XCTAssertEqual(link.label, "Mein Moers in Kurzbefehle öffnen")
        }
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Siri & Kurzbefehle"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(shortcuts.waitForExistence(timeout: 5))
        XCTAssertTrue(other.isSelected)
    }

    func testInstalledIntentPipeline() async throws {
        guard #available(iOS 27, *) else { throw XCTSkip("Requires App Intents Testing") }
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch.waitForExistence(timeout: 10))
        let definitions = try await installedDefinitions()
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 4) || app.state == .runningBackgroundSuspended)
        let carParks = definitions.entities["ParkingAreaEntity"]
        let matching = try await carParks.entities(matching: "kastell")
        let area = try XCTUnwrap(matching.first)
        XCTAssertEqual(try area.name, "Kastell")
        let count = try await definitions.intents["GetFreeParkingSpacesIntent"].makeIntent(area: area).run()
        let spaces: Int = try count.value
        XCTAssertEqual(spaces, 76)
        let waste = try await definitions.intents["GetNextWasteCollectionIntent"].makeIntent().run()
        let date: Date = try waste.value.date
        XCTAssertGreaterThan(date, Date())
        XCTAssertNotEqual(app.state, .runningForeground)
        try await definitions.intents["OpenParkingAreaIntent"].makeIntent(target: area).run()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 8))
        XCTAssertTrue(app.staticTexts["Kastell"].firstMatch.waitForExistence(timeout: 8))
        let annotations = try await carParks.viewAnnotations()
        XCTAssertTrue(annotations.contains { $0.entity.identifier == area.identifier })
        let target = definitions.enums["CitySection"].makeCase("shortcuts")
        try await definitions.intents["OpenCitySectionIntent"].makeIntent(target: target).run()
        XCTAssertTrue(app.navigationBars["Siri & Shortcuts"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Find parking with Mein Moers"].exists)
    }

    func testInstalledWasteActionsShareTheCollectionDateInTheBackground() async throws {
        guard #available(iOS 27, *) else { throw XCTSkip("Requires App Intents Testing") }
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch.waitForExistence(timeout: 10))
        let definitions = try await installedDefinitions()
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 4) || app.state == .runningBackgroundSuspended)

        let paper = definitions.enums["WasteKind"].makeCase("paper")
        let next = try await definitions.intents["GetNextWasteCollectionIntent"].makeIntent(type: paper).run()
        let date: Date = try next.value.date
        let collections = definitions.intents["GetWasteCollectionsIntent"]
        let matching = try await collections.makeIntent(date: date, type: paper).run()
        let days: [AnyTransientAppEntity] = try matching.value
        XCTAssertEqual(days.count, 1)
        let day = try XCTUnwrap(days.first)
        XCTAssertEqual(try day.date, date)

        let plastic = definitions.enums["WasteKind"].makeCase("plastic")
        let other = try await collections.makeIntent(date: date, type: plastic).run()
        let empty: [AnyTransientAppEntity] = try other.value
        XCTAssertTrue(empty.isEmpty)
        XCTAssertNotEqual(app.state, .runningForeground)
    }

    func testInstalledParkingMeterRouteOpensTheConfiguration() async throws {
        guard #available(iOS 27, *) else { throw XCTSkip("Requires App Intents Testing") }
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch.waitForExistence(timeout: 10))
        let definitions = try await installedDefinitions()
        let target = definitions.enums["CitySection"].makeCase("parkingTimer")
        try await definitions.intents["OpenCitySectionIntent"].makeIntent(target: target).run()
        XCTAssertTrue(app.buttons["Start timer"].firstMatch.waitForExistence(timeout: 8))
    }

    func testInstalledShortcutValuesCanFeedOtherActions() async throws {
        guard #available(iOS 27, *) else { throw XCTSkip("Requires App Intents Testing") }
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch.waitForExistence(timeout: 10))
        let definitions = try await installedDefinitions()
        let find = try await definitions.intents["FindFuelPricesIntent"].makeIntent(limit: 1).run()
        let stations: [AnyAppEntity] = try find.value
        XCTAssertEqual(stations.count, 1)
        let first = try XCTUnwrap(stations.first)
        let price = try await definitions.intents["GetFuelPriceIntent"].makeIntent(station: first).run()
        let eurosPerLiter: Double = try price.value
        XCTAssertEqual(eurosPerLiter, 1.56, accuracy: 0.001)
        let stops = try await definitions.entities["TransitStopEntity"].entities(identifiers: [20_016_032])
        let stop = try XCTUnwrap(stops.first)
        let board = try await definitions.intents["GetDeparturesIntent"].makeIntent(stop: stop, limit: 1).run()
        let departures: [AnyTransientAppEntity] = try board.value
        XCTAssertEqual(departures.count, 1)
        let departure = try XCTUnwrap(departures.first)
        XCTAssertEqual(try departure.line, "S1")
    }

    func testInstalledNewsFeedMatchesSearchAndShare() async throws {
        guard #available(iOS 27, *) else { throw XCTSkip("Requires App Intents Testing") }
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch.waitForExistence(timeout: 10))
        let definitions = try await installedDefinitions()
        let news = definitions.entities["LocalNewsEntity"]
        let feed = try await news.allEntities()
        let result = try await definitions.intents["GetLocalNewsIntent"].makeIntent(search: "Kirmessonntag", limit: 1).run()
        let matches: [AnyAppEntity] = try result.value
        let article = try XCTUnwrap(matches.first)
        XCTAssertTrue(feed.contains { $0.identifier == article.identifier })
        let link: URL = try article.link
        XCTAssertEqual(link.host(), "rp-online.de")
        let resultURL = try await definitions.intents["GetCityLinkIntent"].makeIntent(article: article).run()
        let nextActionInput: URL = try resultURL.value
        XCTAssertEqual(nextActionInput, link)
        let exported = try await article.exported(as: .url)
        let shared = try NSURL.object(withItemProviderData: exported.data, typeIdentifier: UTType.url.identifier)
        XCTAssertEqual(shared as URL, link)
        let url = try await URL(importing: exported.data, contentType: .url)
        XCTAssertEqual(url, link)
    }

    func testInstalledLocationActionResolvesATransitStop() async throws {
        guard #available(iOS 27, *) else { throw XCTSkip("Requires App Intents Testing") }
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch.waitForExistence(timeout: 10))
        let definitions = try await installedDefinitions()
        let stops = try await definitions.entities["TransitStopEntity"].entities(identifiers: [20_036_308])
        let stop = try XCTUnwrap(stops.first)
        let kind = definitions.enums["CityLocationSource"].makeCase("stop")
        // A saved shortcut must resolve the stop even when the previous app process is gone.
        app.terminate()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        let location = try await definitions.intents["GetCityLocationIntent"].makeIntent(source: kind, stop: stop).run()
        let descriptor: PlaceDescriptor = try location.value
        XCTAssertEqual(descriptor.commonName, "Moers Bahnhof")
        let coordinate = try XCTUnwrap(descriptor.coordinate)
        XCTAssertEqual(coordinate.latitude, 51.450029, accuracy: 0.00001)
        XCTAssertNotEqual(app.state, .runningForeground)
    }

    func testInstalledEventSearchOpenAndShareUseTheSameEntity() async throws {
        guard #available(iOS 27, *) else { throw XCTSkip("Requires App Intents Testing") }
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch.waitForExistence(timeout: 10))
        let definitions = try await installedDefinitions()
        let events = definitions.entities["CityEventEntity"]
        let result = try await definitions.intents["FindCityEventsIntent"].makeIntent(search: "Schloss", freeOnly: true).run()
        let matches: [AnyAppEntity] = try result.value
        let tour = try XCTUnwrap(matches.first)
        XCTAssertEqual(try tour.name, "Museum tour")
        let resolved = try await events.entities(identifiers: [76, 999])
        XCTAssertEqual(resolved.map(\.identifier), [tour.identifier])
        let text = try await tour.exported(as: .utf8PlainText)
        let shared = try XCTUnwrap(String(data: text.data, encoding: .utf8))
        XCTAssertTrue(shared.contains("Schloss"))
        XCTAssertTrue(shared.contains("https://moers.app/events/76"))
        let kind = definitions.enums["CityLinkSource"].makeCase("event")
        let resultURL = try await definitions.intents["GetCityLinkIntent"].makeIntent(source: kind, event: tour).run()
        let nextActionInput: URL = try resultURL.value
        XCTAssertEqual(nextActionInput.absoluteString, "https://moers.app/events/76")
        let exported = try await tour.exported(as: .url)
        let url = try await URL(importing: exported.data, contentType: .url)
        XCTAssertEqual(url.absoluteString, "https://moers.app/events/76")
        try await definitions.intents["OpenCityEventIntent"].makeIntent(target: tour).run()
        XCTAssertTrue(app.staticTexts["Museum tour"].firstMatch.waitForExistence(timeout: 8))
        let annotations = try await events.viewAnnotations()
        XCTAssertTrue(annotations.contains { $0.entity.identifier == tour.identifier })
    }

    func testShortcutExamplesForVisitorsIncludePlacesInsteadOfStreetSetup() async throws {
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .de, userType: .tourist)
        defer { app.terminate() }
        let other = app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 10))
        other.tap()
        let shortcuts = app.cells["other.shortcuts"]
        XCTAssertTrue(shortcuts.waitForExistence(timeout: 5))
        shortcuts.tap()
        XCTAssertTrue(app.staticTexts["Finde einen Ort mit Mein Moers"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Frag Mein Moers nach der nächsten Müllabfuhr"].exists)
        XCTAssertFalse(app.buttons["Shortcuts.wasteSettings"].exists)
    }

    func testShortcutOffersSetupWhenWasteIsDisabled() async throws {
        continueAfterFailure = false
        let app = launchShortcutFixtures(language: .en)
        defer { app.terminate() }
        let other = app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 10))
        other.tap()
        let settings = app.cells["other.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let enabled = app.switches.firstMatch
        XCTAssertTrue(enabled.waitForExistence(timeout: 5))
        XCTAssertEqual(enabled.value as? String, "1")
        enabled.tap()
        XCTAssertEqual(enabled.value as? String, "0")
        app.navigationBars.buttons.firstMatch.tap()
        let shortcuts = app.cells["other.shortcuts"]
        XCTAssertTrue(shortcuts.waitForExistence(timeout: 5))
        shortcuts.tap()
        let setup = app.buttons["Shortcuts.wasteSettings"]
        XCTAssertTrue(setup.waitForExistence(timeout: 5))
        if !setup.isHittable { app.swipeUp() }
        setup.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.switches.firstMatch.value as? String, "0")
    }

    @available(iOS 27, *)
    private func installedDefinitions() async throws -> IntentDefinitions {
        let definitions = IntentDefinitions(bundleIdentifier: "de.okfn.niederrhein.Moers")
        // After a fresh install the first screen can appear before iOS registers the actions.
        // Probe local suggestions only. Never retry the action under test.
        let deadline = ContinuousClock.now + .seconds(8)
        while true {
            do {
                _ = try await definitions.entities["TransitStopEntity"].suggestedEntities()
                return definitions
            } catch let error as NSError where error.domain == "AppIntentsServicesMetadataErrorDomain"
                && error.code == 400 && ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    func launchShortcutFixtures(language: SupportedLanguages, userType: User.UserType = .citizen) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MOERS_USE_STATIC_SERVICES"] = "1"
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "NO", "-UserDidCompleteSetup", "YES", "-userType", userType.rawValue]
        app.setLanguageTag(language)
        app.launch()
        return app
    }
}
