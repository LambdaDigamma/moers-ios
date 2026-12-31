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
        let bus = changes.matching(NSPredicate(format: "label CONTAINS 'SB30'")).firstMatch
        if train.exists {
            train.tap()
            XCTAssertTrue(app.staticTexts["transit.transfer"].firstMatch.waitForExistence(timeout: 4))
            captureTransit("Steinschen train", app)
            navigateBackInTransit(app)
        }

        let trip = bus.exists ? bus : changes.firstMatch
        trip.tap()
        let toggle = app.cells["transit.intermediate"].firstMatch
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
