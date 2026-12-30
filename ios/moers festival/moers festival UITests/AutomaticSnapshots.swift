//
//  AutomaticSnapshots.swift
//  moers festival UITests
//
//  Created by Lennart Fischer on 28.01.18.
//  Copyright © 2018 Code for Niederrhein. All rights reserved.
//

import XCTest

@MainActor
class AutomaticSnapshots: XCTestCase {

    private var selectedEventID = 0

    override func setUp() async throws {
        try await super.setUp()
        continueAfterFailure = false
        UIView.setAnimationsEnabled(false)

        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeRight
        } else {
            XCUIDevice.shared.orientation = .portrait
        }
    }

    @MainActor
    func testTakeScreenshots() async {
        if #available(iOS 27.1, *), let hinge = XCUIDevice.shared.hinge {
            captureIPhoneDuoScreenshots(hinge: hinge)
            return
        }

        let app = launchApp()

        if UIDevice.current.userInterfaceIdiom == .pad {
            captureIPadScreenshots(app)
        } else {
            captureIPhoneScreenshots(app)
        }
    }

    /// iPhone Duo has an App Store screenshot size for each display: the outer one (1398 × 2034 px)
    /// while closed, and the inner one while open, which is wider than tall when the device is
    /// upright (2853 × 2007 px). The app relaunches in each pose, so each flow starts from the
    /// layout that display gets on launch.
    @available(iOS 27.1, *)
    @MainActor
    private func captureIPhoneDuoScreenshots(hinge: XCUIHinge) {
        let initialAngle = hinge.angle
        defer { hinge.angle = initialAngle }

        hinge.angle = 0
        let outer = launchApp()
        assertWindowWidth(outer, points: 1398 / 3, display: "outer")
        captureIPhoneScreenshots(outer, prefix: "outer-")
        outer.terminate()

        hinge.angle = .pi
        let inner = launchApp()
        assertWindowWidth(inner, points: 2853 / 3, display: "inner")
        captureIPadScreenshots(inner, prefix: "inner-")
        inner.terminate()
    }

    @MainActor
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()

        app.launchArguments = [
            "-FASTLANE_SNAPSHOT", "YES",
            "-wasLaunchedBefore", "YES",
            "-UserDidCompleteSetup", "YES",
            "-showedDownload", "YES"
        ]
        app.launchEnvironment = ["animations": "0"]
        // Adds the snapshot flag and the language fastlane captures in, so it must run before the launch.
        setupSnapshot(app, waitForAnimations: true)
        let language = Snapshot.deviceLanguage.isEmpty ? Locale.preferredLanguages.first ?? "en" : Snapshot.deviceLanguage
        let locale = language.hasPrefix("de") ? "de-DE" : "en-US"
        let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "../../../marketing/fixtures/festival/\(locale)").standardizedFileURL
        guard let data = try? Data(contentsOf: directory.appending(path: "selection.json")),
              let selection = try? JSONDecoder().decode([String: Int].self, from: data),
              let eventID = selection["event_id"], let dayIndex = selection["day_index"] else {
            XCTFail("Missing festival screenshot selection in \(directory.path)")
            return app
        }
        selectedEventID = eventID
        app.launchEnvironment["FESTIVAL_SCREENSHOT_DIRECTORY"] = directory.path
        app.launchEnvironment["FESTIVAL_SCREENSHOT_EVENT"] = String(eventID)
        app.launch()

        waitForEventsToLoad(app)

        navigateToDay(dayIndex, in: app)

        return app
    }

    @MainActor
    private func assertWindowWidth(_ app: XCUIApplication, points: CGFloat, display: String) {
        let width = app.windows.firstMatch.frame.width
        XCTAssertEqual(width, points, accuracy: 1, "The app should fill the \(display) display")
    }

    @MainActor
    private func captureIPhoneScreenshots(_ app: XCUIApplication, prefix: String = "") {
        snapshot("\(prefix)0-events", timeWaitingForIdle: 2)

        tapSelectedEvent(app)

        waitForEventDetailToLoad(app)

        snapshot("\(prefix)1-event_detail", timeWaitingForIdle: 2)

        navigateBack(app)

        switchToInfoTab(app)

        snapshot("\(prefix)2-info", timeWaitingForIdle: 1)

        switchToMapTab(app)

        waitForMapToLoad(app)

        snapshot("\(prefix)3-map", timeWaitingForIdle: 2)
    }

    @MainActor
    private func captureIPadScreenshots(_ app: XCUIApplication, prefix: String = "") {
        tapSelectedEvent(app)

        waitForEventDetailToLoad(app)

        snapshot("\(prefix)0-events", timeWaitingForIdle: 2)

        switchToMapTab(app)

        waitForMapToLoad(app)

        snapshot("\(prefix)1-map", timeWaitingForIdle: 2)

        switchToInfoTab(app)

        // The wide Info screen shows a page beside the list. The first row, the timetable download,
        // is native; the other rows open the festival website with its cookie banner.
        let download = app.cells.matching(NSPredicate(format: "identifier BEGINSWITH 'InfoCell-'")).firstMatch
        XCTAssert(download.waitForExistence(timeout: 5), "Download row should exist")
        download.tap()
        XCTAssert(app.switches.firstMatch.waitForExistence(timeout: 5), "Download screen should appear")

        snapshot("\(prefix)2-info", timeWaitingForIdle: 2)
    }

    // MARK: - Navigation Helpers

    private func waitForEventsToLoad(_ app: XCUIApplication) {
        let eventList = app.collectionViews.firstMatch
        let exists = eventList.waitForExistence(timeout: 15)
        XCTAssert(exists, "Event list should load within timeout")
        
        let hasEvents = eventList.cells.matching(NSPredicate(format: "identifier BEGINSWITH 'Event-Row-'")).firstMatch.waitForExistence(timeout: 5)
        XCTAssert(hasEvents, "At least one event should be present")
    }

    private func navigateToDay(_ index: Int, in app: XCUIApplication) {
        let dayButtons = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'DayItem-'"))
        let identifiers = Array(Set(dayButtons.allElementsBoundByAccessibilityElement.map(\.identifier))).sorted()
        guard identifiers.indices.contains(index) else { return XCTFail("Missing festival day \(index)") }

        let dayIdentifier = identifiers[index]
        let dayButton = app.buttons[dayIdentifier]
        if dayButton.waitForExistence(timeout: 3) {
            dayButton.tap()
            sleep(1)
        }
    }

    private func tapSelectedEvent(_ app: XCUIApplication) {
        let event = app.cells["Event-Row-\(selectedEventID)"]
        XCTAssert(event.waitForExistence(timeout: 5), "Selected event should exist")
        event.tap()
    }

    private func waitForEventDetailToLoad(_ app: XCUIApplication) {
        let title = app.staticTexts["EventDetail.Title"]
        let exists = title.waitForExistence(timeout: 10)
        XCTAssert(exists, "Event detail title should load within timeout")
    }

    private func navigateBack(_ app: XCUIApplication) {
        // The closed iPhone Duo shows the bar controls in a column beside the content, outside a navigation bar.
        let barButton = app.navigationBars.firstMatch.buttons.element(boundBy: 0)
        let backButton = barButton.waitForExistence(timeout: 2) ? barButton : app.buttons["BackButton"]
        XCTAssert(backButton.waitForExistence(timeout: 5), "Back button should exist")
        backButton.tap()
        sleep(1)
    }

    private func switchToInfoTab(_ app: XCUIApplication) {
        let infoTab = menuButton(app, identifier: AccessibilityIdentifiers.Menu.other)
        XCTAssert(infoTab.waitForExistence(timeout: 5), "Info tab should exist")
        infoTab.tap()
        sleep(1)
    }

    private func switchToMapTab(_ app: XCUIApplication) {
        let mapTab = menuButton(app, identifier: AccessibilityIdentifiers.Menu.map)
        XCTAssert(mapTab.waitForExistence(timeout: 5), "Map tab should exist")
        mapTab.tap()
    }

    private func menuButton(_ app: XCUIApplication, identifier: String) -> XCUIElement {
        let identifierPredicate = NSPredicate(format: "identifier == %@", identifier)
        let queries: [XCUIElementQuery]

        if UIDevice.current.userInterfaceIdiom == .pad {
            queries = [
                app.collectionViews.cells.matching(identifierPredicate),
                app.descendants(matching: .cell).matching(identifierPredicate),
                app.tabBars.firstMatch.buttons.matching(identifierPredicate),
                app.buttons.matching(identifierPredicate),
                app.descendants(matching: .button).matching(identifierPredicate)
            ]
        } else {
            queries = [
                app.tabBars.firstMatch.buttons.matching(identifierPredicate),
                app.buttons.matching(identifierPredicate),
                app.descendants(matching: .button).matching(identifierPredicate)
            ]
        }

        for query in queries {
            let candidates = query.allElementsBoundByIndex.filter { $0.exists }

            if let hittableCandidate = candidates.first(where: { $0.isHittable }) {
                return hittableCandidate
            }

            if let firstCandidate = candidates.first {
                return firstCandidate
            }
        }

        return app.descendants(matching: .button).matching(identifierPredicate).element(boundBy: 0)
    }

    private func waitForMapToLoad(_ app: XCUIApplication) {
        let mapView = app.maps["FestivalMap"]
        let exists = mapView.waitForExistence(timeout: 10)
        
        if !exists {
            let anyMap = app.maps.firstMatch
            if anyMap.waitForExistence(timeout: 3) {
                return
            }
        }
        
        XCTAssert(exists || app.maps.firstMatch.exists, "Map view should load within timeout")
    }
}
