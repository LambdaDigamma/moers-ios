import UIKit
import XCTest
@testable import EFAAPI
@testable import EFAUI

extension TransitRowLayoutTests {
    func testPlannerKeepsTheStopsTimeAndSearchAccessibleAtNarrowWidths() async throws {
        let model = TripSearchViewModel(transitService: StaticTransitService(), origin: TransitStops.suggestions[1], destination: TransitStops.suggestions[2])
        model.options.date = .arrival(Date.now.addingTimeInterval(48 * 60 * 60))
        model.options.configuration.maxChanges = 1
        let stops = TripPlannerCell(frame: CGRect(x: 0, y: 0, width: 342, height: 110))
        let actions = TripPlannerActionsCell(frame: CGRect(x: 0, y: 116, width: 342, height: 48))
        let controller = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 382, height: 678))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.addSubview(stops)
        controller.view.addSubview(actions)
        for category in [UIContentSizeCategory.large, .accessibilityMedium, .large] {
            controller.traitOverrides.preferredContentSizeCategory = category
            controller.view.layoutIfNeeded()
            stops.apply(model)
            actions.apply(model.options)
            for width: CGFloat in [342, 280, 540] {
                try checkPlannerControls(["origin", "destination", "swap"], in: stops, width: width)
                try checkPlannerControls(["time", "options", "search"], in: actions, width: width)
                let time = try button("transit.time", in: actions)
                XCTAssertEqual(time.accessibilityValue, model.options.title)
                let search = try button("transit.search", in: actions)
                if category.isAccessibilityCategory {
                    XCTAssertGreaterThanOrEqual(search.frame.minY, time.frame.maxY)
                } else {
                    XCTAssertEqual(time.convert(time.bounds, to: actions).midY, search.convert(search.bounds, to: actions).midY, accuracy: 1)
                    for button in [time, search] {
                        let label = try XCTUnwrap(button.titleLabel)
                        let fullTitle = try XCTUnwrap(button.configuration?.title) as NSString
                        let needed = fullTitle.size(withAttributes: [.font: try XCTUnwrap(label.font)]).width
                        XCTAssertGreaterThanOrEqual(label.bounds.width + 1, needed, "\(fullTitle) in \(button.frame) at width \(width)")
                    }
                }
            }
        }
    }

    private func checkPlannerControls(_ names: [String], in cell: UICollectionViewListCell, width: CGFloat) throws {
        fit(cell, width: width)
        var frames: [CGRect] = []
        for name in names {
            let control = try button("transit." + name, in: cell)
            let frame = control.convert(control.bounds, to: cell)
            XCTAssertTrue(cell.bounds.insetBy(dx: -1, dy: -1).contains(frame), "\(name) \(frame) outside \(cell.bounds)")
            XCTAssertGreaterThanOrEqual(control.bounds.width, 44)
            XCTAssertGreaterThanOrEqual(control.bounds.height, 44)
            XCTAssertFalse(frames.contains { $0.intersects(frame.insetBy(dx: 1, dy: 1)) }, "\(name) overlaps another action")
            XCTAssertFalse(control.accessibilityLabel?.isEmpty ?? true)
            frames.append(frame)
        }
    }

    func testVisiblePlannerRemeasuresLongNamesAndActionsWhenTextSizeChanges() async throws {
        let name = "Aachen, Annastraße (Hans-Stercken-Platz)"
        let end = TransitLocation(stationID: 21001019, statelessIdentifier: "21001019", locationType: .stop, name: name, description: "")
        let model = TripSearchViewModel(transitService: StaticTransitService(), origin: TransitStops.moers, destination: end)
        model.options.date = .departure(.now)
        let controller = TripConfigurationViewController(viewModel: model)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 382, height: 1100))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }

        // Exercise the list while it is on screen, without fitting or applying a cell by hand.
        var normalHeight: CGFloat = 0
        for category in [UIContentSizeCategory.large, .accessibilityMedium, .accessibilityExtraLarge, .accessibilityExtraExtraExtraLarge, .large] {
            controller.traitOverrides.preferredContentSizeCategory = category
            window.layoutIfNeeded()
            await Task.yield()
            controller.view.layoutIfNeeded()
            let destination = try button("transit.destination", in: controller.view)
            XCTAssertEqual(destination.accessibilityValue, name)
            let font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: .init(preferredContentSizeCategory: category))
            XCTAssertEqual(try XCTUnwrap(destination.titleLabel?.font.pointSize), font.pointSize, accuracy: 0.1)
            if category == .large {
                if normalHeight == 0 { normalHeight = destination.bounds.height }
                XCTAssertEqual(destination.bounds.height, normalHeight, accuracy: 1)
            } else {
                XCTAssertGreaterThan(destination.bounds.height, normalHeight)
            }
            for key in ["origin", "destination", "time", "search"] {
                let button = try button("transit." + key, in: controller.view)
                let label = try XCTUnwrap(button.titleLabel)
                let textFrame = label.convert(label.bounds, to: button)
                XCTAssertTrue(button.bounds.insetBy(dx: -1, dy: -1).contains(textFrame), "\(key) at \(category) clips \(textFrame) in \(button.bounds)")
            }
        }
    }

    func testLongStopMovesToOtherRowWithoutLosingItsNameOrCrowdingTheSwapButton() async throws {
        let name = "Aachen, Annastraße (Hans-Stercken-Platz)"
        let stop = TransitLocation(stationID: 21001019, statelessIdentifier: "21001019", locationType: .stop, name: name, description: "")
        let model = TripSearchViewModel(transitService: StaticTransitService(), origin: stop, destination: TransitStops.moers)
        let cell = TripPlannerCell(frame: CGRect(x: 0, y: 0, width: 310, height: 110))
        for field in ["origin", "destination"] {
            cell.apply(model)
            try checkPlannerControls(["origin", "destination", "swap"], in: cell, width: 310)
            let origin = try button("transit.origin", in: cell)
            let swap = try button("transit.swap", in: cell)
            XCTAssertEqual(swap.convert(swap.bounds, to: cell).midY, origin.convert(origin.bounds, to: cell).maxY, accuracy: 1)
            let control = try button("transit." + field, in: cell)
            XCTAssertEqual(control.accessibilityValue, name)
            let label = try XCTUnwrap(control.titleLabel)
            XCTAssertEqual(label.text, name)
            let needed = label.sizeThatFits(CGSize(width: label.bounds.width, height: CGFloat.greatestFiniteMagnitude))
            XCTAssertGreaterThan(needed.height, label.font.lineHeight * 1.5)
            XCTAssertGreaterThanOrEqual(label.bounds.height + 1, needed.height)
            model.swapOriginDestination()
        }
    }

    func testTimeEditorsRestoreTheSelectedDateAndOnlyTheCombinedEditorOffersNow() async throws {
        let date = Date(timeIntervalSince1970: 1_798_500_000)
        let cell = TripTimeCell()
        let mode: UISegmentedControl = try descendant(in: cell) { $0.accessibilityIdentifier == "transit.time.mode" }
        let picker: UIDatePicker = try descendant(in: cell) { $0.accessibilityIdentifier == "transit.time.picker" }
        for allowsNow in [true, false, true] {
            cell.apply(.arrival(date), allowsNow: allowsNow)
            XCTAssertEqual(mode.numberOfSegments, allowsNow ? 3 : 2)
            XCTAssertEqual(mode.selectedSegmentIndex, mode.numberOfSegments - 1)
            XCTAssertEqual(picker.date, date)
            XCTAssertFalse(picker.isHidden)
            let later = date.addingTimeInterval(3600)
            cell.apply(.departure(later), allowsNow: allowsNow)
            XCTAssertEqual(mode.selectedSegmentIndex, mode.numberOfSegments - 2)
            XCTAssertEqual(picker.date, later)
            if allowsNow {
                cell.apply(nil)
                XCTAssertEqual(mode.selectedSegmentIndex, 0)
                XCTAssertTrue(picker.isHidden)
            }
        }
    }
}
