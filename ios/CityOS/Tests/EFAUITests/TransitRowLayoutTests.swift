import UIKit
import XCTest
@testable import EFAAPI
@testable import EFAUI

@MainActor
final class TransitRowLayoutTests: XCTestCase {
    func testDelayedClocksFitOnTheSameLineAndReflowAtAccessibilitySizes() async throws {
        let cell = TripResultCell(frame: CGRect(x: 0, y: 0, width: 382, height: 80))
        let summary = TripSummary(
            departure: "11:13", arrival: "11:46", arrivalDay: nil, departureDelay: 2, arrivalDelay: 12, cancelled: false,
            times: "11:13 → 11:46", day: nil, duration: "33 Min.", changes: "1 Umstieg", status: nil,
            lines: [.init(name: "912", type: .cityBus, minutes: 8), .init(name: "RB31", type: .regionalTrain, minutes: 17)],
            speech: "11:13 → 11:46"
        )
        for width: CGFloat in [382, 320, 375, 382] {
            cell.apply(summary)
            fit(cell, width: width)
            let first = try label("11:13", in: cell)
            let last = try label("11:46", in: cell)
            XCTAssertGreaterThanOrEqual(first.frame.width + 1, first.intrinsicContentSize.width)
            XCTAssertGreaterThanOrEqual(last.frame.width + 1, last.intrinsicContentSize.width)
            XCTAssertEqual(first.frame.midY, last.frame.midY, accuracy: 1)
            XCTAssertLessThan(cell.bounds.height, width >= 375 ? 90 : 116)
            XCTAssertGreaterThan(cell.bounds.height, 55)
        }

        // UIKit propagates Dynamic Type overrides through the window's view hierarchy.
        let controller = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.addSubview(cell)
        controller.traitOverrides.preferredContentSizeCategory = .accessibilityExtraLarge
        controller.view.layoutIfNeeded()
        XCTAssertEqual(cell.traitCollection.preferredContentSizeCategory, .accessibilityExtraLarge)
        cell.apply(summary)
        fit(cell, width: 320)
        let first = try label("11:13", in: cell)
        let last = try label("11:46", in: cell)
        XCTAssertLessThanOrEqual(first.frame.maxY, last.frame.minY)
        XCTAssertGreaterThan(cell.bounds.height, 100)
    }

    func testShortLinesKeepADestinationColumnEvenWhenTheNameWraps() async throws {
        let cell = TransitDepartureCell(frame: CGRect(x: 0, y: 0, width: 382, height: 80))
        var previous: CGFloat?
        for (line, name) in [("921", "Duisburg Hbf Osteingang"), ("3", "Duisburg Kaldenhausen Krölls"), ("RB31", "Duisburg Hbf")] {
            var departure = ITDDeparture.stub()
            departure.servingLine.symbol = line
            departure.servingLine.direction = name
            cell.apply(DepartureRow(departure: DepartureViewModel(departure: departure), now: Date()))
            fit(cell, width: 382)
            let label = try label(name, in: cell)
            let frame = label.convert(label.bounds, to: cell)
            if let previous { XCTAssertEqual(frame.minX, previous, accuracy: 1) }
            previous = frame.minX
            XCTAssertGreaterThan(frame.width, 145)
            XCTAssertLessThan(cell.bounds.height, 105)
        }
    }

    func testPlannerKeepsTheStopsTimeAndSearchAccessibleAtNarrowWidths() async throws {
        let model = TripSearchViewModel(transitService: StaticTransitService(), origin: TransitStops.suggestions[1], destination: TransitStops.suggestions[2])
        model.options.date = .arrival(Date.now.addingTimeInterval(48 * 60 * 60))
        model.options.configuration.maxChanges = 1
        let cell = TripPlannerCell(frame: CGRect(x: 0, y: 0, width: 342, height: 160))
        let controller = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 382, height: 678))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.addSubview(cell)
        for category in [UIContentSizeCategory.large, .accessibilityMedium, .large] {
            controller.traitOverrides.preferredContentSizeCategory = category
            controller.view.layoutIfNeeded()
            cell.apply(model)
            for width: CGFloat in [342, 280, 540] {
                fit(cell, width: width)
                var frames: [CGRect] = []
                for name in ["origin", "destination", "swap", "options", "search"] {
                    let control = try button("transit." + name, in: cell)
                    let frame = control.convert(control.bounds, to: cell)
                    XCTAssertTrue(cell.bounds.insetBy(dx: -1, dy: -1).contains(frame), "\(name) \(frame) outside \(cell.bounds)")
                    XCTAssertGreaterThanOrEqual(frame.width, 44)
                    XCTAssertGreaterThanOrEqual(frame.height, 44)
                    XCTAssertFalse(frames.contains { $0.intersects(frame.insetBy(dx: 1, dy: 1)) }, "\(name) overlaps another action")
                    frames.append(frame)
                }
                let time = try button("transit.options", in: cell)
                XCTAssertTrue(time.accessibilityValue?.contains(model.options.title) == true)
            }
        }
    }

    func testBoardRowKeepsTheFullTimeAndAReadableDestinationInBothAppearances() async throws {
        var departure = ITDDeparture.stub()
        departure.servingLine.symbol = "SB30"
        departure.servingLine.direction = "Duisburg Hbf Osteingang"
        let row = DepartureRow(departure: DepartureViewModel(departure: departure), now: .now)
        let view = DepartureBoardRow()
        view.apply(row, stale: false)
        let direction = try label(row.direction, in: view)
        let time = try label(row.time, in: view)
        for width: CGFloat in [342, 280, 370, 420] {
            view.adapt(width: width)
            view.frame.size = view.systemLayoutSizeFitting(
                CGSize(width: width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel
            )
            view.layoutIfNeeded()
            XCTAssertGreaterThanOrEqual(time.bounds.width + 1, time.intrinsicContentSize.width)
            XCTAssertGreaterThan(direction.bounds.width, width * 0.35)
            let textFrame = direction.convert(direction.bounds, to: view)
            let clockFrame = time.convert(time.bounds, to: view)
            XCTAssertFalse(textFrame.intersects(clockFrame))
            if width == 420 {
                let singleLineSize = direction.sizeThatFits(.init(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude))
                XCTAssertGreaterThanOrEqual(textFrame.width + 1, singleLineSize.width)
            }
            XCTAssertGreaterThanOrEqual(direction.bounds.height + 1, direction.sizeThatFits(.init(width: direction.bounds.width, height: .greatestFiniteMagnitude)).height)
        }
        let light = UITraitCollection(userInterfaceStyle: .light)
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        for label in [direction, time] {
            XCTAssertNotEqual(label.textColor.resolvedColor(with: light), label.textColor.resolvedColor(with: dark))
        }
        XCTAssertEqual(view.accessibilityLabel, row.spoken())
    }

    func testSavedBoardKeepsOneInsetAndShowsTheWholeDestination() async throws {
        let service = RecordingTransitService()
        let names = ["Breinig Entengasse", "Brand Schulzentrum", "Neukirchen-Vl. Vluyner Südring"]
        service.board = names.enumerated().map { index, name in
            var departure = ITDDeparture.stub()
            departure.regularDateTime = .stub(date: Date.now.addingTimeInterval(Double(index + 1) * 60))
            departure.servingLine.transportType = .cityBus
            departure.servingLine.symbol = ["35", "45", "912"][index]
            departure.servingLine.direction = name
            departure.platform = "H.1"
            return departure
        }
        let board = StopDepartureViewModel(service: service)
        await board.refresh()
        let cell = DepartureBoardCell(frame: CGRect(x: 0, y: 0, width: 362, height: 210))
        cell.apply(board, menu: UIMenu(children: []))
        for width: CGFloat in [362, 280, 540, 362] {
            fit(cell, width: width)
            for name in names {
                let direction = try label(name, in: cell)
                let row: DepartureBoardRow = try descendant(in: cell) { direction.isDescendant(of: $0) }
                let badge: TransitLineBadge = try descendant(in: row) { _ in true }
                let clock = try XCTUnwrap(board.departures.values.first { $0.direction == name }?.time)
                let time = try label(clock, in: row)
                let frame = direction.convert(direction.bounds, to: cell)
                XCTAssertEqual(badge.convert(badge.bounds, to: cell).minX, 20, accuracy: 1)
                if width >= 310 { XCTAssertEqual(time.convert(time.bounds, to: cell).maxX, width - 20, accuracy: 1) }
                let needed = direction.sizeThatFits(.init(width: frame.width, height: .greatestFiniteMagnitude))
                XCTAssertGreaterThanOrEqual(frame.height + 1, needed.height, "\(name) at \(width) pt. Frame \(frame)")
                if width == 362 && name == "Brand Schulzentrum" {
                    XCTAssertLessThanOrEqual(frame.height, ceil(direction.font.lineHeight) + 1, "The clock column leaves enough room for \(name).")
                }
            }
        }
    }

    func testPaletteKeepsTheTimeAndTwoTapTargetsWhenItNarrows() async throws {
        let model = TripSearchViewModel(transitService: StaticTransitService())
        let palette = TripQueryControls(frame: CGRect(x: 0, y: 0, width: 669, height: 54))
        model.options.date = .arrival(Date.now.addingTimeInterval(48 * 60 * 60))
        palette.apply(model, canGoEarlier: true, canGoLater: true)
        let time = try button("transit.connections.options", in: palette)
        let earlier = try button("transit.earlier", in: palette)
        let later = try button("transit.later", in: palette)
        for width: CGFloat in [669, 320, 382, 669] {
            palette.frame.size.width = width
            palette.layoutIfNeeded()
            if width == 382 {
                // A new query can replace the date while the old button is still wrapped.
                model.options.date = .arrival(.now)
                palette.apply(model, canGoEarlier: true, canGoLater: true)
                palette.layoutIfNeeded()
            }
            palette.frame.size.height = palette.preferredHeight
            palette.layoutIfNeeded()
            var edge: CGFloat = 0
            for control in [time, earlier, later] {
                let frame = control.convert(control.bounds, to: palette)
                XCTAssertGreaterThanOrEqual(frame.minX, edge)
                XCTAssertGreaterThanOrEqual(frame.width, 44)
                XCTAssertGreaterThanOrEqual(frame.height, 44)
                XCTAssertLessThanOrEqual(frame.maxX, width)
                XCTAssertLessThanOrEqual(frame.maxY, palette.bounds.maxY)
                XCTAssertFalse(control.accessibilityLabel?.isEmpty ?? true)
                edge = frame.maxX
            }
            XCTAssertEqual(time.accessibilityValue, model.options.title)
            if width == 382 { XCTAssertEqual(time.frame.height, earlier.frame.height, accuracy: 1) }
            for direction in [earlier, later] {
                XCTAssertEqual(direction.configuration?.title != nil, width == 669)
                if width == 669, let title = direction.titleLabel {
                    XCTAssertGreaterThanOrEqual(title.bounds.width + 1, title.intrinsicContentSize.width)
                }
            }
        }
    }

    private func fit(_ cell: UICollectionViewListCell, width: CGFloat) {
        let attributes = UICollectionViewLayoutAttributes(forCellWith: IndexPath(item: 0, section: 0))
        attributes.size = CGSize(width: width, height: 80)
        _ = cell.preferredLayoutAttributesFitting(attributes)
        let size = cell.contentView.systemLayoutSizeFitting(
            CGSize(width: width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel
        )
        cell.bounds.size = size
        cell.setNeedsLayout()
        cell.layoutIfNeeded()
    }

    private func button(_ identifier: String, in view: UIView) throws -> UIButton {
        try descendant(in: view) { $0.accessibilityIdentifier == identifier }
    }

    private func label(_ prefix: String, in view: UIView) throws -> UILabel {
        try descendant(in: view) { $0.text?.hasPrefix(prefix) == true }
    }

    private func descendant<T: UIView>(in view: UIView, matching predicate: (T) -> Bool) throws -> T {
        var queue = view.subviews
        while let child = queue.popLast() {
            if let match = child as? T, predicate(match) { return match }
            queue.append(contentsOf: child.subviews)
        }
        return try XCTUnwrap(nil as T?, "No matching \(T.self) in \(view)")
    }
}
