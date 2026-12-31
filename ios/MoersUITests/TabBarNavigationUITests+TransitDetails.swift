import XCTest

extension TabBarNavigationUITests {
    private func selectSteinschen(in app: XCUIApplication) {
        app.buttons["transit.origin"].tap()
        let field = app.searchFields["transit.query"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Moers Steinschen")
        let start = app.cells["transit.stop.20036296"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 12))
        start.tap()
    }

    func testTransitLiveAachenItineraryKeepsTheLinesTogetherAndOpensRideInformation() async throws {
        try requireLiveTransit()
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        selectSteinschen(in: app)
        app.buttons["transit.destination"].tap()
        let field = app.searchFields["transit.query"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Aachen Annastraße")
        let destination = app.cells["transit.stop.21001019"].firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 12))
        destination.tap()
        let end = app.buttons["transit.destination"]
        XCTAssertTrue(end.waitForExistence(timeout: 5))
        XCTAssertFalse(end.frame.intersects(app.buttons["transit.swap"].frame))
        captureTransit("Aachen planner", app)
        app.buttons["transit.search"].tap()

        let connections = app.cells.matching(identifier: "transit.connection")
        XCTAssertTrue(connections.firstMatch.waitForExistence(timeout: 16))
        XCTAssertTrue(app.buttons["transit.later"].wait(for: \.isEnabled, toEqual: true, timeout: 15))
        captureTransit("Aachen connections", app)
        let active = connections.matching(NSPredicate(format: "NOT (label CONTAINS 'Fällt aus') AND label CONTAINS 'Umstiege'"))
        try XCTSkipUnless(active.firstMatch.exists, "The current timetable has no suitable transfer.")
        let train = active.matching(NSPredicate(format: "label CONTAINS 'RB31' AND label CONTAINS 'RE1'")).firstMatch
        let trip = train.exists ? train : active.firstMatch
        XCTAssertLessThan(trip.frame.height, 120, "The transit strip must use one row, irrespective of how many legs are in the journey.")
        trip.tap()

        let list = app.collectionViews["transit.details"]
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        captureTransit("Aachen journey", app)
        let info = app.cells["transit.leg.info"].firstMatch
        for _ in 0..<4 where !info.isHittable { list.swipeUp(velocity: .slow) }
        try XCTSkipUnless(info.isHittable, "The service did not supply any information for these rides.")
        let stops = app.cells["transit.intermediate"].firstMatch
        XCTAssertTrue(stops.exists)
        XCTAssertFalse(stops.frame.intersects(info.frame))
        let original = stops.frame
        info.tap()
        XCTAssertTrue(app.tables["transit.info"].waitForExistence(timeout: 5))
        captureTransit("Aachen ride information", app)
        app.buttons["transit.info.close"].tap()
        XCTAssertTrue(app.tables["transit.info"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(stops.frame.minY, original.minY, accuracy: 1)
        list.swipeUp(velocity: .slow)
        captureTransit("Aachen changes", app)
        list.swipeUp()
        captureTransit("Aachen arrival", app)
    }

    func testTransitLiveSteinschenTransfersKeepStopsWithTheirRide() async throws {
        try requireLiveTransit()
        continueAfterFailure = false
        let app = launchTransit()
        defer { app.terminate() }
        selectSteinschen(in: app)
        app.buttons["transit.destination"].tap()
        app.cells["transit.stop.20016032"].firstMatch.tap()
        app.buttons["transit.search"].tap()

        let connections = app.cells.matching(identifier: "transit.connection")
        XCTAssertTrue(connections.firstMatch.waitForExistence(timeout: 12))
        XCTAssertTrue(app.buttons["transit.later"].wait(for: \.isEnabled, toEqual: true, timeout: 12))
        let changes = connections.matching(NSPredicate(format: "label CONTAINS '1 Umstieg' AND NOT (label CONTAINS 'Fällt aus')"))
        try XCTSkipUnless(changes.firstMatch.exists, "The current timetable has no suitable transfer.")
        let train = changes.matching(NSPredicate(format: "label CONTAINS 'RB31'")).firstMatch
        let bus = changes.matching(NSPredicate(format: "label CONTAINS 'SB30' AND (label CONTAINS '912' OR label CONTAINS '929')")).firstMatch
        if train.exists && bus.exists {
            train.tap()
            XCTAssertTrue(app.staticTexts["transit.transfer"].firstMatch.waitForExistence(timeout: 4))
            captureTransit("Steinschen train", app)
            navigateBackInTransit(app)
        }

        let trip = bus.exists ? bus : (train.exists ? train : changes.firstMatch)
        trip.tap()
        checkFirstRideStops(in: app)
    }

    private func checkFirstRideStops(in app: XCUIApplication) {
        // Once a direct ride loads, its row changes from a button to static text.
        // Querying only cells would then select the next ride's disclosure.
        let rows = app.descendants(matching: .any).matching(identifier: "transit.intermediate")
        let toggle = rows.firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        let transfer = app.staticTexts["transit.transfer"].firstMatch
        XCTAssertTrue(transfer.waitForExistence(timeout: 5))
        let original = toggle.frame
        let originalTransfer = transfer.frame
        XCTAssertLessThan(original.maxY, originalTransfer.minY)
        captureTransit("Steinschen change", app)
        toggle.tap()
        let point = app.staticTexts["transit.intermediate.stop"].firstMatch
        guard point.waitForExistence(timeout: 10) else {
            XCTAssertTrue(toggle.label.contains("Keine Zwischenhalte"), toggle.label)
            XCTAssertEqual(toggle.frame.minY, original.minY, accuracy: 1)
            XCTAssertEqual(transfer.frame.minY, originalTransfer.minY, accuracy: 1)
            captureTransit("Steinschen nonstop", app)
            return
        }
        XCTAssertEqual(toggle.frame.minY, original.minY, accuracy: 1)
        XCTAssertGreaterThanOrEqual(point.frame.minY, toggle.frame.maxY - 1)
        if transfer.exists { XCTAssertLessThan(point.frame.minY, transfer.frame.minY) }
        captureTransit("Steinschen expanded", app)
        toggle.tap()
        XCTAssertTrue(point.waitForNonExistence(timeout: 5))
        XCTAssertEqual(transfer.frame.minY, originalTransfer.minY, accuracy: 1)
        toggle.tap()
        XCTAssertTrue(point.waitForExistence(timeout: 3))
        XCTAssertEqual(toggle.frame.minY, original.minY, accuracy: 1)
    }
}
