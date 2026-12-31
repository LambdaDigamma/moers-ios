import XCTest

extension TabBarNavigationUITests {
    func testTransitPlanner() async {
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        let origin = app.buttons["transit.origin"]
        XCTAssertTrue(origin.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["transit.swap"].exists)
        let clock = app.buttons["transit.time"]
        let search = app.buttons["transit.search"]
        XCTAssertEqual(clock.frame.height, search.frame.height, accuracy: 1)
        XCTAssertLessThanOrEqual(clock.frame.maxX, app.buttons["transit.options"].frame.minX)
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
        captureTransit("Outbound trip", app)
        swap.tap()
        XCTAssertEqual(origin.value as? String, "Duisburg Hbf")
        XCTAssertEqual(destination.value as? String, "Moers Bahnhof")
        captureTransit("Return trip", app)
        checkTimeMenu(in: app)
    }

    private func checkTimeMenu(in app: XCUIApplication) {
        let time = app.buttons["transit.time"]
        time.tap()
        let arrival = app.descendants(matching: .any)["transit.time.arrival"].firstMatch
        XCTAssertTrue(arrival.waitForExistence(timeout: 4))
        captureTransit("Time menu", app)
        arrival.tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 4))
        XCTAssertTrue(app.segmentedControls.buttons["Ankunft"].isSelected)
        captureTransit("Arrival", app)
        app.buttons["transit.options.cancel"].tap()
        XCTAssertEqual(time.value as? String, "Abfahrt jetzt")
        time.tap()
        arrival.tap()
        app.buttons["transit.options.done"].tap()
        XCTAssertTrue((time.value as? String)?.contains("Ankunft") == true)
        captureTransit("Planned journey", app)
        let selected = String((time.value as? String ?? "").suffix(5))
        time.tap()
        arrival.tap()
        app.segmentedControls.buttons["Abfahrt"].tap()
        app.buttons["transit.options.done"].tap()
        XCTAssertEqual(time.value as? String, "Abfahrt um " + selected)
        time.tap()
        app.descendants(matching: .any)["transit.time.now"].firstMatch.tap()
        XCTAssertEqual(time.value as? String, "Abfahrt jetzt")
    }

    func testTransitFilters() async {
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        let options = app.buttons["transit.options"]
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        let time = app.buttons["transit.time"]
        time.tap()
        app.descendants(matching: .any)["transit.time.in15"].firstMatch.tap()
        let plannedTime = time.value as? String
        XCTAssertTrue(plannedTime?.hasPrefix("Abfahrt um") == true)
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
        XCTAssertTrue(options.isSelected)
        captureTransit("Active filters", app)
        options.tap()
        XCTAssertEqual(changes.value as? String, "Direkt")
        app.cells["transit.options.reset"].tap()
        app.buttons["transit.options.done"].tap()
        XCTAssertFalse((options.value as? String)?.contains("Filter") == true)
        XCTAssertFalse(options.isSelected)
        XCTAssertEqual(time.value as? String, plannedTime)
    }

    func testTransitPlannerWithLargerText() async {
        continueAfterFailure = false
        let app = launchTransit(language: .en, largeText: true)
        defer { app.terminate() }
        let time = app.buttons["transit.time"]
        let search = app.buttons["transit.search"]
        let filters = app.buttons["transit.options"]
        XCTAssertTrue(time.waitForExistence(timeout: 5))
        XCTAssertEqual(time.value as? String, "Leave now")
        XCTAssertGreaterThanOrEqual(search.frame.minY, max(time.frame.maxY, filters.frame.maxY))
        XCTAssertFalse(time.frame.intersects(filters.frame))
        XCTAssertGreaterThanOrEqual(filters.frame.width, 44)
        captureTransit("Larger text", app)
        time.tap()
        app.descendants(matching: .any)["transit.time.in30"].firstMatch.tap()
        XCTAssertTrue((time.value as? String)?.hasPrefix("Leave at") == true)
        XCTAssertFalse(time.frame.intersects(search.frame))
        XCTAssertFalse(time.frame.intersects(filters.frame))
        captureTransit("Larger text departure", app)
    }

    func testTransitQuickStops() async {
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        let origin = app.buttons["transit.origin"]
        XCTAssertTrue(origin.waitForExistence(timeout: 5))
        origin.press(forDuration: 0.8)
        let option = app.descendants(matching: .any)["transit.shortcut.20036308"].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 4))
        option.tap()
        XCTAssertEqual(origin.value as? String, "Moers Bahnhof")
        let swap = app.buttons["transit.swap"]
        swap.tap()
        let destination = app.buttons["transit.destination"]
        XCTAssertEqual(destination.value as? String, "Moers Bahnhof")
        XCTAssertEqual(origin.value as? String, "Start wählen")
        destination.press(forDuration: 0.8)
        let clear = app.descendants(matching: .any)["transit.shortcut.clear"].firstMatch
        XCTAssertTrue(clear.waitForExistence(timeout: 4))
        captureTransit("Saved stop menu", app)
        clear.tap()
        XCTAssertTrue(swap.waitForNonExistence(timeout: 4))
        XCTAssertEqual(destination.value as? String, "Ziel wählen")
    }

    func testTransitChooseBothStopsInOneSheet() async {
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        app.buttons["transit.search"].tap()
        let start = app.cells["transit.stop.20036308"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertEqual(app.cells.matching(identifier: "transit.stop.20036308").count, 1)
        XCTAssertTrue(app.staticTexts["Gespeicherte Haltestellen"].exists)
        start.tap()
        let next = app.navigationBars["Ziel wählen"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertFalse(start.exists)
        captureTransit("Choose destination", app)
        navigateBackInTransit(app)
        XCTAssertTrue(start.waitForExistence(timeout: 4))
        app.cells["transit.stop.20036298"].firstMatch.tap()
        XCTAssertTrue(next.waitForExistence(timeout: 4))
        XCTAssertFalse(app.cells["transit.stop.20036298"].firstMatch.exists)
        app.buttons["transit.locations.close"].tap()
        XCTAssertTrue(app.buttons["transit.origin"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.buttons["transit.origin"].value as? String, "Start wählen")
        XCTAssertEqual(app.buttons["transit.destination"].value as? String, "Ziel wählen")
    }
}
