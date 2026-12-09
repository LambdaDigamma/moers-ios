import XCTest
@testable import Moers

final class EventFilterOptionTests: XCTestCase {

    func testADateScopeInTheSheetStaysSelectedWhenChosenAgain() {
        var filter = Moers.EventFilter()
        let option = EventDateScopeOption(scope: .weekend)

        option.toggle(in: &filter)
        option.toggle(in: &filter)

        XCTAssertEqual(filter.dateScope, .weekend)
        XCTAssertTrue(option.isSelected(in: filter))
    }

    func testAQuickDateFilterReturnsToAllDatesWhenChosenAgain() {
        var filter = Moers.EventFilter()

        EventQuickFilter.today.option.toggle(in: &filter)
        XCTAssertEqual(filter.dateScope, .today)
        EventQuickFilter.tomorrow.option.toggle(in: &filter)
        XCTAssertEqual(filter.dateScope, .tomorrow)
        EventQuickFilter.tomorrow.option.toggle(in: &filter)
        XCTAssertEqual(filter.dateScope, .all)
    }

    func testFlagsAndValuesSwitchOnAndOff() {
        var filter = Moers.EventFilter()
        let options: [any EventFilterOption] = [
            EventFlagOption.favorites, EventFlagOption.withImages, EventFlagOption.free,
            EventValueOption.category("Music"), EventValueOption.venue("Hall"),
            EventValueOption.organizer("City"), EventQuickFilter.online.option
        ]

        options.forEach { $0.toggle(in: &filter) }
        XCTAssertTrue(options.allSatisfy { $0.isSelected(in: filter) })
        XCTAssertEqual(filter.activeFilterCount, options.count)
        XCTAssertEqual(filter.attendanceModes, ["online"])

        options.forEach { $0.toggle(in: &filter) }
        XCTAssertTrue(filter.isEmpty)
    }

    func testQuickFiltersKeepTheirIdentifiers() {
        XCTAssertEqual(
            EventQuickFilter.all.map(\.id),
            ["today", "tomorrow", "nextSevenDays", "weekend", "withImages", "favorites", "free", "online"]
        )
    }
}
