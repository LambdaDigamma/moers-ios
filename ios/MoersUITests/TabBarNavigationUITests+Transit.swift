import Core
import XCTest

extension TabBarNavigationUITests {
    func testTransitPlanner() async {
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        let origin = app.buttons["transit.origin"]
        XCTAssertTrue(origin.waitForExistence(timeout: 5))
        captureTransit("Planner", app)
        origin.tap()
        let station = app.cells["transit.stop.20036308"].firstMatch
        XCTAssertTrue(station.waitForExistence(timeout: 5))
        captureTransit("Choose origin", app)
        station.tap()
        let destination = app.buttons["transit.destination"]
        XCTAssertTrue(destination.waitForExistence(timeout: 5))
        destination.tap()
        app.cells["transit.stop.20016032"].firstMatch.tap()
        let swap = app.buttons["transit.swap"]
        XCTAssertTrue(swap.waitForExistence(timeout: 5))
        swap.tap()
        XCTAssertEqual(origin.value as? String, "Duisburg Hbf")
        XCTAssertEqual(destination.value as? String, "Moers Bahnhof")
        captureTransit("Return trip", app)
        app.buttons["transit.options"].tap()
        let arrival = app.segmentedControls.buttons["Ankunft"]
        XCTAssertTrue(arrival.waitForExistence(timeout: 4))
        captureTransit("Options", app)
        arrival.tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 4))
        captureTransit("Arrival", app)
        app.buttons["transit.options.cancel"].tap()
        XCTAssertEqual(app.buttons["transit.options"].value as? String, "Abfahrt jetzt")
        app.buttons["transit.options"].tap()
        app.segmentedControls.buttons["Ankunft"].tap()
        app.buttons["transit.options.done"].tap()
        XCTAssertTrue((app.buttons["transit.options"].value as? String)?.contains("Ankunft") == true)
    }

    func testTransitLiveConnection() async throws {
        try requireLiveTransit()
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        XCTAssertTrue(app.buttons["transit.board.departure"].firstMatch.waitForExistence(timeout: 12))
        captureTransit("Departures", app)
        app.buttons["transit.origin"].tap()
        app.cells["transit.stop.20036308"].firstMatch.tap()
        app.buttons["transit.destination"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Duisburg Hbf")
        let destination = app.cells["transit.stop.20016032"].firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 10))
        captureTransit("Search", app)
        destination.tap()
        app.buttons["transit.search"].tap()
        let direct = NSPredicate(format: "identifier == %@ AND label CONTAINS %@ AND NOT (label CONTAINS %@)", "transit.connection", "Direkt", "Fällt aus")
        let directTrips = app.cells.matching(direct)
        XCTAssertTrue(directTrips.firstMatch.waitForExistence(timeout: 12))
        let regional = directTrips.matching(NSPredicate(format: "label CONTAINS %@", "RB31")).firstMatch
        let trip = regional.exists ? regional : directTrips.firstMatch
        XCTAssertTrue(app.buttons["transit.later"].wait(for: \.isEnabled, toEqual: true, timeout: 12))
        XCTAssertGreaterThan(app.cells.matching(identifier: "transit.connection").count, 3)
        captureTransit("Connections", app)
        trip.tap()
        let intermediate = app.cells["transit.intermediate"].firstMatch
        XCTAssertTrue(intermediate.waitForExistence(timeout: 5))
        captureTransit("Details", app)
        try await checkMapAfterUnfolding(in: app)
        intermediate.tap()
        XCTAssertTrue(app.staticTexts["transit.intermediate.stop"].firstMatch.waitForExistence(timeout: 10))
        captureTransit("Stops", app)
        intermediate.tap()
        XCTAssertTrue(app.staticTexts["transit.intermediate.stop"].firstMatch.waitForNonExistence(timeout: 4))
        app.buttons["transit.map"].firstMatch.tap()
        XCTAssertTrue(app.buttons["transit.map.fit"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Streckenverlauf"].exists)
        app.buttons["transit.map.fit"].tap()
        captureTransit("Map", app)
        navigateBackInTransit(app)
        checkPinning(in: app)
    }

    private func checkPinning(in app: XCUIApplication) {
        let pin = app.buttons["transit.pin"]
        XCTAssertTrue(pin.waitForExistence(timeout: 4))
        guard pin.label == "Fahrt anheften" else { return }
        pin.tap()
        if app.alerts.firstMatch.exists {
            app.alerts.firstMatch.buttons["Abbrechen"].tap()
            return
        }
        XCTAssertTrue(pin.wait(for: \.label, toEqual: "Fahrt lösen", timeout: 5))
        navigateBackInTransit(app)
        navigateBackInTransit(app)
        let saved = app.cells["transit.pinned"]
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Angepinnt"].waitForExistence(timeout: 4))
        captureTransit("Pinned", app)
        saved.tap()
        XCTAssertTrue(app.collectionViews["transit.details"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["transit.map"].firstMatch.waitForExistence(timeout: 5))
        captureTransit("Reopened journey", app)
        pin.tap()
        XCTAssertTrue(app.buttons["transit.search"].waitForExistence(timeout: 5))
        XCTAssertTrue(saved.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Angepinnt"].exists)
    }

    func testTransitLiveBoard() async throws {
        try requireLiveTransit()
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        let board = app.buttons["transit.board.stop.20036298"]
        let add = app.buttons["transit.board.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 6))
        let existing = board.exists
        add.tap()
        app.cells["transit.stop.20036298"].firstMatch.tap()
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        XCTAssertTrue(board.label.contains("Königlicher Hof"))
        captureTransit("Saved departure boards", app)
        board.tap()
        XCTAssertTrue(app.collectionViews["transit.board"].waitForExistence(timeout: 5))
        let service = NSPredicate(format: "identifier == %@ AND NOT (label CONTAINS %@)", "transit.departure", "Fällt aus")
        let departure = app.cells.matching(service).firstMatch
        XCTAssertTrue(departure.waitForExistence(timeout: 12))
        captureTransit("Königlicher Hof", app)
        departure.tap()
        XCTAssertTrue(app.collectionViews["transit.line"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["transit.map"].firstMatch.waitForExistence(timeout: 12))
        XCTAssertTrue(app.staticTexts["transit.call.20036298"].waitForExistence(timeout: 8))
        captureTransit("Line", app)
        let map = app.buttons["transit.map"].firstMatch
        let resting = map.frame
        let list = app.collectionViews["transit.line"]
        let start = list.coordinate(withNormalizedOffset: .init(dx: 0.4, dy: 0.52))
        let end = list.coordinate(withNormalizedOffset: .init(dx: 0.4, dy: 0.87))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertEqual(map.frame.height, resting.height, accuracy: 1)
        XCTAssertEqual(map.frame.minY, resting.minY, accuracy: 1)
        captureTransit("Line after pulling", app)
        if #available(iOS 27.1, *), XCUIDevice.shared.hinge != nil {
            map.tap()
        } else {
            // Tap the expand control itself. The whole preview is one VoiceOver target.
            map.coordinate(withNormalizedOffset: .init(dx: 1, dy: 1)).withOffset(.init(dx: -36, dy: -34)).tap()
        }
        XCTAssertTrue(app.buttons["transit.map.fit"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Streckenverlauf"].exists)
        app.buttons["transit.map.fit"].tap()
        captureTransit("Line map", app)
        if !existing {
            navigateBackInTransit(app)
            navigateBackInTransit(app)
            navigateBackInTransit(app)
            removeSavedTestBoard(in: app)
        }
    }

    func testTransitLiveLongBoardNameKeepsOneHeadingAndTheSameRowWidth() async throws {
        try requireLiveTransit()
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        let add = app.buttons["transit.board.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        let board = app.buttons["transit.board.stop.21001019"]
        try XCTSkipIf(board.exists, "Keep any existing Aachen board and its filter.")
        add.tap()
        let field = app.searchFields["transit.query"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Aachen Annastraße")
        let stop = app.cells["transit.stop.21001019"].firstMatch
        XCTAssertTrue(stop.waitForExistence(timeout: 12))
        stop.tap()
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        let card = app.cells.containing(.button, identifier: "transit.board.stop.21001019").firstMatch
        let row = card.buttons["transit.board.departure"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 12))
        XCTAssertEqual(app.buttons.matching(identifier: "transit.board.add").count, 1)
        XCTAssertEqual(row.frame.minX, card.frame.minX, accuracy: 1)
        XCTAssertEqual(row.frame.maxX, card.frame.maxX, accuracy: 1)
        captureTransit("Aachen and Moers", app)
        removeSavedTestBoard(in: app, id: "21001019")
        XCTAssertTrue(add.waitForExistence(timeout: 4))
    }

    private func removeSavedTestBoard(in app: XCUIApplication, id: String = "20036298") {
        let options = app.buttons["transit.board.options.\(id)"]
        XCTAssertTrue(options.waitForExistence(timeout: 4))
        options.tap()
        app.buttons["transit.board.remove"].firstMatch.tap()
        XCTAssertTrue(options.waitForNonExistence(timeout: 4))
    }

    func testTransitLiveSavedBoardFiltersSurviveRelaunch() async throws {
        try requireLiveTransit()
        continueAfterFailure = false
        var app = launchTransit()
        defer { app.terminate() }
        let add = app.buttons["transit.board.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        let station = "transit.board.stop.20016032"
        let options = "transit.board.options.20016032"
        try XCTSkipIf(app.buttons[station].exists, "Keep any existing Duisburg board and its filter.")
        add.tap()
        app.cells["transit.stop.20016032"].firstMatch.tap()
        let board = app.buttons[station]
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        XCTAssertTrue(board.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        board.tap()
        let filter = app.buttons["transit.board.filter"]
        XCTAssertTrue(filter.wait(for: \.isEnabled, toEqual: true, timeout: 12))
        filter.tap()
        let search = app.searchFields["transit.lines.search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("rb 31")
        let train = app.cells["transit.lines.RB31"]
        XCTAssertTrue(train.waitForExistence(timeout: 6))
        train.tap()
        XCTAssertTrue(train.isSelected)
        captureTransit("Line filter", app)
        app.buttons["transit.lines.done"].tap()
        let departures = app.cells.matching(identifier: "transit.departure")
        XCTAssertTrue(departures.firstMatch.waitForExistence(timeout: 12))
        XCTAssertTrue(departures.firstMatch.label.contains("RB31"))
        captureTransit("Filtered board", app)
        navigateBackInTransit(app)
        XCTAssertTrue((app.buttons[station].value as? String)?.contains("RB31") == true)
        app.terminate()

        app = launchTransit()
        let restored = app.buttons[station]
        XCTAssertTrue(restored.waitForExistence(timeout: 8))
        XCTAssertTrue((restored.value as? String)?.contains("RB31") == true)
        XCTAssertFalse((app.buttons["transit.board.stop.20036308"].value as? String)?.contains("RB31") == true)
        XCTAssertTrue(app.buttons["transit.board.departure"].firstMatch.waitForExistence(timeout: 12))
        let rides = app.buttons.matching(identifier: "transit.board.departure")
        let restoredRide = NSPredicate(format: "label CONTAINS %@", "RB31")
        XCTAssertTrue(rides.matching(restoredRide).firstMatch.waitForExistence(timeout: 12))
        XCTAssertTrue(rides.firstMatch.label.contains("RB31"))
        captureTransit("Saved filter", app)
        app.buttons[options].tap()
        app.descendants(matching: .any)["transit.board.remove"].firstMatch.tap()
        XCTAssertTrue(restored.waitForNonExistence(timeout: 5))
    }

    func testTransitLiveResultNavigation() async throws {
        try requireLiveTransit()
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        app.buttons["transit.search"].tap()
        app.cells["transit.stop.20036298"].firstMatch.tap()
        let destination = app.cells["transit.stop.20016032"].firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 4))
        destination.tap()
        let trips = app.cells.matching(identifier: "transit.connection")
        XCTAssertTrue(trips.firstMatch.waitForExistence(timeout: 12))
        XCTAssertTrue(app.buttons["transit.later"].wait(for: \.isEnabled, toEqual: true, timeout: 12))
        captureTransit("Königlicher connections", app)
        checkPaletteButtons(in: app)
        try await checkPaletteAfterUnfolding(in: app)
        let transfer = trips.matching(NSPredicate(format: "label CONTAINS %@", "Umstieg")).firstMatch
        if transfer.exists {
            transfer.tap()
            XCTAssertTrue(app.collectionViews["transit.details"].waitForExistence(timeout: 5))
            captureTransit("Transfer journey", app)
            try await checkMapAfterUnfolding(in: app)
            app.collectionViews["transit.details"].swipeUp()
            captureTransit("Transfer stops", app)
            navigateBackInTransit(app)
        }
        let time = app.buttons["transit.connections.options"]
        time.tap()
        let cancel = app.buttons["transit.options.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(time.waitForExistence(timeout: 4))
        XCTAssertEqual(time.value as? String, "Abfahrt jetzt")
        checkPaging(trips, time: time, in: app)
        app.buttons["transit.swap"].tap()
        let title = app.navigationBars.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Moers Königlicher Hof")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 4))
        XCTAssertTrue(trips.firstMatch.waitForExistence(timeout: 12))
        captureTransit("Return connections", app)
        checkPaletteButtons(in: app)
        checkDestinationMenu(title, in: app)
        XCTAssertTrue(trips.firstMatch.waitForExistence(timeout: 12))
    }

    private func checkPaging(_ trips: XCUIElementQuery, time: XCUIElement, in app: XCUIApplication) {
        let list = app.collectionViews["transit.connections"]
        let later = app.buttons["transit.later"]
        let earlier = app.buttons["transit.earlier"]
        let first = trips.firstMatch.label
        // The accessibility hierarchy contains only the visible cells. Read the
        // last row at the bottom, then scroll to the rows added beyond it.
        list.swipeUp()
        let last = trips.element(boundBy: trips.count - 1).label
        later.tap()
        XCTAssertTrue(later.wait(for: \.isEnabled, toEqual: true, timeout: 12))
        XCTAssertEqual(time.value as? String, "Abfahrt jetzt")
        XCTAssertTrue(trips.matching(NSPredicate(format: "label == %@", last)).firstMatch.exists)
        list.swipeUp()
        let newLast = trips.element(boundBy: trips.count - 1).label
        XCTAssertNotEqual(newLast, last)
        captureTransit("Later departures", app)
        checkPaletteButtons(in: app)
        earlier.tap()
        XCTAssertTrue(earlier.wait(for: \.isEnabled, toEqual: true, timeout: 12))
        XCTAssertTrue(trips.matching(NSPredicate(format: "label == %@", newLast)).firstMatch.exists)
        XCTAssertEqual(time.value as? String, "Abfahrt jetzt")
        list.swipeDown()
        XCTAssertNotEqual(trips.firstMatch.label, first)
        XCTAssertTrue(trips.matching(NSPredicate(format: "label == %@", first)).firstMatch.exists)
        captureTransit("Earlier departures", app)
    }

    private func checkDestinationMenu(_ title: XCUIElement, in app: XCUIApplication) {
        title.tap()
        let edit = app.descendants(matching: .any)["transit.route.destination"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 4))
        edit.tap()
        let station = app.cells["transit.stop.20036308"].firstMatch
        XCTAssertTrue(station.waitForExistence(timeout: 4))
        station.tap()
        XCTAssertTrue(app.navigationBars["Moers Bahnhof"].waitForExistence(timeout: 4))
    }

    private func checkPaletteAfterUnfolding(in app: XCUIApplication) async throws {
        guard #available(iOS 27.1, *), let hinge = XCUIDevice.shared.hinge else { return }
        let orientation = XCUIDevice.shared.orientation
        hinge.angle = .pi
        XCUIDevice.shared.orientation = .landscapeLeft
        let window = app.windows.firstMatch
        let deadline = Date().addingTimeInterval(6)
        while (window.frame.width <= 500 || window.frame.width > window.frame.height) && Date() < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
        checkPaletteButtons(in: app)
        captureTransit("Inner portrait connections", app)
        XCUIDevice.shared.orientation = orientation
        hinge.angle = 0
        XCTAssertTrue(app.buttons["transit.later"].waitForExistence(timeout: 4))
    }

    private func checkPaletteButtons(in app: XCUIApplication) {
        XCTAssertTrue(app.buttons["transit.earlier"].waitForExistence(timeout: 4))
        let earlier = app.buttons["transit.earlier"]
        let later = app.buttons["transit.later"]
        let options = app.buttons["transit.connections.options"]
        XCTAssertEqual(earlier.frame.height, later.frame.height, accuracy: 1)
        XCTAssertGreaterThanOrEqual(earlier.frame.height, 44)
        XCTAssertLessThanOrEqual(options.frame.maxX, earlier.frame.minX)
        XCTAssertLessThanOrEqual(earlier.frame.maxX, later.frame.minX)
        XCTAssertGreaterThanOrEqual(earlier.frame.width, 44)
        XCTAssertGreaterThanOrEqual(later.frame.width, 44)
        XCTAssertGreaterThanOrEqual(options.frame.height, 44)
        if let value = options.value as? String, !value.contains("·") {
            XCTAssertLessThanOrEqual(options.frame.height, earlier.frame.height * 2, "Keep a same-day time readable after folding.")
        }
    }

    private func checkMapAfterUnfolding(in app: XCUIApplication) async throws {
        guard #available(iOS 27.1, *), let hinge = XCUIDevice.shared.hinge else { return }
        let map = app.buttons["transit.map"].firstMatch
        guard map.waitForExistence(timeout: 3) else { return XCTFail("Missing route map") }
        let foldedWidth = map.frame.width
        XCTAssertEqual(foldedWidth, app.frame.width, accuracy: 1)
        XCTAssertEqual(map.frame.minY, app.frame.minY, accuracy: 1)
        let initialOrientation = XCUIDevice.shared.orientation
        hinge.angle = .pi
        defer {
            XCUIDevice.shared.orientation = initialOrientation
            hinge.angle = 0
            XCTAssertTrue(map.wait(for: \.frame.width, toEqual: foldedWidth, timeout: 6))
        }
        let window = app.windows.firstMatch
        let deadline = Date().addingTimeInterval(6)
        while window.frame.width <= foldedWidth && Date() < deadline { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertTrue(app.collectionViews["transit.details"].waitForExistence(timeout: 4))
        captureTransit("Unfolded route", app)
        XCTAssertGreaterThan(map.frame.width, foldedWidth)
        XCTAssertEqual(map.frame.width, window.frame.width, accuracy: 1)
        XCTAssertEqual(map.frame.minY, window.frame.minY, accuracy: 1)
        // Rotation temporarily reports intermediate window bounds. The inner
        // display swaps its width and height once the transition completes.
        let portraitWidth = window.frame.height
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(window.wait(for: \.frame.width, toEqual: portraitWidth, timeout: 6))
        XCTAssertTrue(map.wait(for: \.frame.width, toEqual: portraitWidth, timeout: 4))
        captureTransit("Inner portrait route", app)
        XCTAssertLessThan(window.frame.width, window.frame.height)
        XCTAssertEqual(map.frame.width, window.frame.width, accuracy: 1)
        XCTAssertEqual(map.frame.minY, window.frame.minY, accuracy: 1)
    }

    func testTransitFilters() async {
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        let options = app.buttons["transit.options"]
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        options.tap()
        let changes = app.buttons["transit.options.changes"]
        XCTAssertTrue(changes.waitForExistence(timeout: 5))
        captureTransit("Values", app)
        changes.tap()
        captureTransit("Transfer menu", app)
        let direct = app.descendants(matching: .any)["Direkt"].firstMatch
        XCTAssertTrue(direct.waitForExistence(timeout: 3))
        direct.tap()
        XCTAssertEqual(changes.value as? String, "Direkt")
        app.cells["transit.options.modes"].tap()
        let buses = app.cells["transit.options.mode.bus"]
        XCTAssertTrue(buses.waitForExistence(timeout: 4))
        buses.tap()
        XCTAssertTrue(buses.isSelected)
        captureTransit("Filters", app)
        app.buttons["transit.options.done"].tap()
        XCTAssertTrue((options.value as? String)?.contains("Filter") == true)
        options.tap()
        XCTAssertEqual(changes.value as? String, "Direkt")
        app.cells["transit.options.reset"].tap()
        app.buttons["transit.options.done"].tap()
        XCTAssertEqual(options.value as? String, "Abfahrt jetzt")
    }

    func navigateBackInTransit(_ app: XCUIApplication) {
        let back = app.buttons["BackButton"].firstMatch
        if back.exists { back.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
    }

    func requireLiveTransit() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RUN_EFA_INTEGRATION_TESTS"] == "1", "Live VRR requests are opt-in.")
    }

    func launchTransit(language: SupportedLanguages = .de) -> XCUIApplication {
        if #available(iOS 27.1, *), let hinge = XCUIDevice.shared.hinge {
            let angle = hinge.angle
            let orientation = XCUIDevice.shared.orientation
            addTeardownBlock { @MainActor in
                XCUIDevice.shared.orientation = orientation
                XCUIDevice.shared.hinge?.angle = angle
            }
            XCUIDevice.shared.orientation = .portrait
            hinge.angle = 0
        }
        let app = XCUIApplication()
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "NO", "-UserDidCompleteSetup", "YES", "-AppleLocale", language == .de ? "de_DE" : "en_US"]
        app.setLanguageTag(language)
        app.launch()
        let other = app.buttons[AccessibilityIdentifiers.Menu.other].firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 10))
        other.tap()
        let row = app.cells["other.trip"]
        if !row.waitForExistence(timeout: 2) {
            for _ in 0..<4 where !row.exists { app.swipeUp() }
        }
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        return app
    }

    func captureTransit(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
