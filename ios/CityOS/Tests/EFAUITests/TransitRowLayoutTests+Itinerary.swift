import UIKit
import XCTest
@testable import EFAAPI
@testable import EFAUI

extension TransitRowLayoutTests {
    func testSixAndSevenLegJourneysFitOnOneStripWithAllLineNumbers() async throws {
        let routes: [[TripSegment]] = [
            [.init(name: "912", type: .cityBus, minutes: 9), .init(name: "RB31", type: .regionalTrain, minutes: 18),
             .init(name: "RE1", type: .regionalTrain, minutes: 105), .init(name: "5 Min.", type: nil, minutes: 5),
             .init(name: "51", type: .cityBus, minutes: 5), .init(name: "55", type: .cityBus, minutes: 1)],
            [.init(name: "912", type: .cityBus, minutes: 2), .init(name: "SB10", type: .rapidBus, minutes: 22),
             .init(name: "RE42", type: .regionalTrain, minutes: 41), .init(name: "RE4", type: .regionalTrain, minutes: 47),
             .init(name: "5 Min.", type: nil, minutes: 5), .init(name: "51", type: .cityBus, minutes: 5), .init(name: "35", type: .cityBus, minutes: 1)]
        ]
        let cell = TripResultCell(frame: CGRect(x: 0, y: 0, width: 382, height: 80))
        for route in routes {
            let summary = TripSummary(
                departure: "13:38", arrival: "16:24", arrivalDay: nil, departureDelay: 1, arrivalDelay: 9, cancelled: false,
                times: "13:38 → 16:24", day: nil, duration: "2 Std., 46 Min.", compactDuration: "2h 46min", transferCount: route.count - 2,
                status: nil, lines: route, speech: route.map(\.name).joined(separator: ", ")
            )
            cell.apply(summary)
            for width: CGFloat in [382, 620, 340, 382] {
                fit(cell, width: width)
                let strip: TripRouteStrip = try descendant(in: cell) { _ in true }
                let badges = strip.arrangedSubviews.compactMap { $0 as? TransitLineBadge }
                XCTAssertEqual(badges.count, route.count)
                let departure = try label(summary.departure, in: cell)
                let duration = try label(summary.compactDuration, in: cell)
                let clockFrame = departure.convert(departure.bounds, to: cell)
                let durationFrame = duration.convert(duration.bounds, to: cell)
                XCTAssertEqual(clockFrame.midY, durationFrame.midY, accuracy: 3, "At \(width) pt, \(clockFrame) vs \(durationFrame)")
                XCTAssertGreaterThanOrEqual(durationFrame.width + 1, duration.intrinsicContentSize.width)
                XCTAssertLessThan(cell.bounds.height, 90, "\(route.count) segments at \(width) pt, strip \(strip.bounds)")
                let first = try XCTUnwrap(badges.first)
                for (badge, leg) in zip(badges, route) {
                    XCTAssertEqual(badge.frame.minY, first.frame.minY, accuracy: 1)
                    XCTAssertGreaterThanOrEqual(badge.bounds.width + 1, badge.minimumWidth, "\(leg.name) at \(width)")
                    XCTAssertTrue(strip.bounds.insetBy(dx: -1, dy: -1).contains(badge.frame))
                    if leg.type != nil || width == 620 {
                        let number = try label(leg.name, in: badge)
                        XCTAssertFalse(number.isHidden)
                        XCTAssertGreaterThanOrEqual(number.bounds.width + 1, number.intrinsicContentSize.width)
                    } else {
                        let walker: UIImageView = try descendant(in: badge) { !$0.isHidden }
                        XCTAssertGreaterThan(walker.bounds.width, 0)
                    }
                }
                XCTAssertEqual(cell.accessibilityLabel, summary.speech)
            }
        }
    }

    func testVeryLongRouteRemainsOneLineAndRegainsLabelsWhenUnfolded() async throws {
        let trains = (1...10).map { TripSegment(name: "ICE \(2000 + $0)", type: .highSpeedTrain, minutes: $0 * 5) }
        let walk = TripSegment(name: "5 Min.", type: nil, minutes: 5)
        let route = [walk] + trains + [walk]
        let strip = TripRouteStrip()
        for width: CGFloat in [280, 1200, 280] {
            strip.apply(route, cancelled: false, width: width)
            strip.frame.size = strip.systemLayoutSizeFitting(
                CGSize(width: width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel
            )
            strip.layoutIfNeeded()
            XCTAssertLessThan(strip.bounds.height, 32)
            let first = try XCTUnwrap(strip.arrangedSubviews.first)
            let last = try XCTUnwrap(strip.arrangedSubviews.last)
            XCTAssertEqual(first.frame.minX, 0, accuracy: 1)
            XCTAssertEqual(last.frame.maxX, width, accuracy: 1)
            if width == 280 {
                XCTAssertFalse(try label("…", in: strip).isHidden)
                XCTAssertFalse(try label("ICE 2001", in: first).isHidden)
                XCTAssertFalse(try label("ICE 2010", in: last).isHidden)
            } else {
                XCTAssertEqual(strip.arrangedSubviews.count, route.count)
                XCTAssertFalse(try label(walk.name, in: first).isHidden)
                XCTAssertFalse(try label(walk.name, in: last).isHidden)
                for train in trains { XCTAssertFalse(try label(train.name, in: strip).isHidden) }
            }
        }
    }

    func testPlatformRemainsReadableAndMovesBelowTheStopAtLargeTextSizes() async throws {
        let cell = TransitStopCell()
        let controller = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 382, height: 678))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.addSubview(cell)
        for category in [UIContentSizeCategory.large, .accessibilityMedium, .large] {
            controller.traitOverrides.preferredContentSizeCategory = category
            controller.view.layoutIfNeeded()
            cell.apply(name: "Moers Königlicher Hof", position: .start, color: .systemBlue, emphasized: true,
                       detail: "Steig 5", compactPlatform: "St. 5", expected: .now)
            for width: CGFloat in [350, 280] {
                fit(cell, width: width)
                let name = try label("Moers Königlicher Hof", in: cell)
                let platform = try label(category.isAccessibilityCategory ? "Steig 5" : "St. 5", in: cell)
                let textFrame = name.convert(name.bounds, to: cell)
                let frame = platform.convert(platform.bounds, to: cell)
                XCTAssertFalse(frame.intersects(textFrame))
                XCTAssertTrue(cell.bounds.insetBy(dx: -1, dy: -1).contains(frame))
                if category.isAccessibilityCategory {
                    XCTAssertGreaterThanOrEqual(frame.minY, textFrame.maxY)
                } else {
                    XCTAssertGreaterThan(frame.minX, textFrame.maxX)
                    XCTAssertGreaterThanOrEqual(frame.width + 1, platform.intrinsicContentSize.width)
                }
                XCTAssertTrue(cell.accessibilityLabel?.contains("Steig 5") == true)
            }
        }
    }
}
