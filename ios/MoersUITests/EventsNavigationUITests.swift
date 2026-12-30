import Core
import XCTest

@MainActor
final class EventsNavigationUITests: XCTestCase {

    func testQuickFiltersRemainAvailableDuringSearch() async {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "NO", "-UserDidCompleteSetup", "YES"]
        app.setLanguageTag(.en)
        app.launch()
        defer { app.terminate() }
        let tab = app.buttons[AccessibilityIdentifiers.Menu.events].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        let today = app.buttons["events.quickFilter.today"].firstMatch
        let available = today.waitForExistence(timeout: 4)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Event overview"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        guard available else {
            XCTAssertTrue(app.buttons["Filter"].exists)
            return
        }
        XCTAssertTrue(today.isHittable)
        searchEvents(in: app, query: "Moers")
        XCTAssertTrue(today.waitForExistence(timeout: 5))
        today.tap()
        XCTAssertTrue(today.isSelected)
        let field = openSearch(in: app)
        XCTAssertEqual(field.value as? String, "Moers")
    }

    func testEventsSearchAndFiltersKeepTabLabels() async {
        continueAfterFailure = false

        let app = XCUIApplication()
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "NO", "-UserDidCompleteSetup", "YES"]
        app.setLanguageTag(.en)
        app.launch()
        defer { app.terminate() }

        let eventsTab = app.buttons[AccessibilityIdentifiers.Menu.events].firstMatch
        XCTAssertTrue(eventsTab.waitForExistence(timeout: 10))
        eventsTab.tap()

        searchEvents(in: app, query: "Moers")
        XCTAssertTrue(eventsTab.isSelected)
        XCTAssertEqual(eventsTab.label, "Events")

        let filterButton = app.buttons.matching(
            NSPredicate(format: "label ==[cd] %@", "Filter")
        ).firstMatch
        XCTAssertTrue(filterButton.waitForExistence(timeout: 10))
        filterButton.tap()
        let filterNavigation = filterNavigationBar(in: app)
        XCTAssertTrue(filterNavigation.waitForExistence(timeout: 10))
        app.cells.containing(.staticText, identifier: "Today").firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label ==[cd] %@", "Done")).firstMatch.tap()

        let activeFilterButton = app.buttons.matching(
            NSPredicate(format: "label ==[cd] %@", "Filter, 1 active")
        ).firstMatch
        XCTAssertTrue(activeFilterButton.waitForExistence(timeout: 10))
        XCTAssertEqual(eventsTab.label, "Events")
        activeFilterButton.tap()
        filterNavigation.buttons.matching(NSPredicate(format: "label ==[cd] %@", "Reset")).firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label ==[cd] %@", "Done")).firstMatch.tap()

        XCTAssertTrue(filterButton.waitForExistence(timeout: 10))
        XCTAssertEqual(eventsTab.label, "Events")

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Recovered Events tab"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        let mapTab = app.buttons[AccessibilityIdentifiers.Menu.map].firstMatch
        mapTab.tap()
        XCTAssertTrue(mapTab.isSelected)
        XCTAssertEqual(eventsTab.label, "Events")
        let mapScreenshot = XCTAttachment(screenshot: app.screenshot())
        mapScreenshot.name = "Map with native tabs"
        mapScreenshot.lifetime = .keepAlways
        add(mapScreenshot)

        eventsTab.tap()
        XCTAssertTrue(eventsTab.isSelected)
        XCTAssertTrue(filterButton.waitForExistence(timeout: 10))
    }

    func testGermanEventFilterLabels() async {
        continueAfterFailure = false

        let app = XCUIApplication()
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "NO", "-UserDidCompleteSetup", "YES"]
        app.setLanguageTag(.de)
        app.launch()
        defer { app.terminate() }

        let eventsTab = app.buttons[AccessibilityIdentifiers.Menu.events].firstMatch
        XCTAssertTrue(eventsTab.waitForExistence(timeout: 10))
        XCTAssertEqual(eventsTab.label, "Veranstaltungen")
        eventsTab.tap()

        let filterButton = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH[cd] %@", "Filter")
        ).firstMatch
        XCTAssertTrue(filterButton.waitForExistence(timeout: 10))
        filterButton.tap()

        let resetButton = filterNavigationBar(in: app).buttons.matching(
            NSPredicate(format: "label ==[cd] %@", "Zurücksetzen")
        ).firstMatch
        XCTAssertTrue(resetButton.waitForExistence(timeout: 10))
        XCTAssertTrue(app.cells.containing(.staticText, identifier: "Heute").firstMatch.exists)
        XCTAssertTrue(app.cells.containing(.staticText, identifier: "Wochenende").firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ==[cd] %@", "Zeitraum")).firstMatch.exists)
    }

    private func filterNavigationBar(in app: XCUIApplication) -> XCUIElement {
        app.navigationBars.matching(
            NSPredicate(format: "identifier ==[cd] %@ OR label ==[cd] %@", "Filter", "Filter")
        ).firstMatch
    }

    private func openSearch(in app: XCUIApplication) -> XCUIElement {
        if #available(iOS 26, *), !app.searchFields.firstMatch.exists {
            let search = app.buttons.matching(NSPredicate(format: "label IN %@", ["Search", "Search Events"])).firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: 5))
            search.tap()
        }
        let searchField = app.searchFields.matching(
            NSPredicate(format: "label ==[cd] %@", "Search Events")
        ).firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 10))
        searchField.tap()
        return searchField
    }

    private func searchEvents(in app: XCUIApplication, query: String) {
        let searchField = openSearch(in: app)
        searchField.typeText(query)
        XCTAssertEqual(searchField.value as? String, query)
        searchField.typeText("\n")
    }
}
