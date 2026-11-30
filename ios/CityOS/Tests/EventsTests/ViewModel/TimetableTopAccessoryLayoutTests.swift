import UIKit
import XCTest
@testable import Events

@MainActor
final class TimetableTopAccessoryLayoutTests: XCTestCase {
    func testControlsFollowHorizontalSafeAreaChangesWithoutResize() async throws {
        let accessory = TimetableTopAccessoryView()
        let date = Date(timeIntervalSince1970: 1_779_408_000)
        accessory.bubbleView.setDates([date], selectedDate: date)
        accessory.setFilterActive(true)
        var selectedDates: [Date] = []
        var clearCount = 0
        accessory.bubbleView.onSelectDate = { selectedDates.append($0) }
        accessory.onClearFilter = { clearCount += 1 }

        let (window, controller) = mount(accessory)
        defer { window.isHidden = true }

        let dayButton = try XCTUnwrap(descendants(of: accessory.bubbleView).compactMap { $0 as? UIButton }.first)
        let clearButton = try XCTUnwrap(descendants(of: accessory).compactMap { $0 as? UIButton }.first {
            !$0.isDescendant(of: accessory.bubbleView)
        })

        for (index, insets) in [
            UIEdgeInsets(top: 0, left: 180, bottom: 0, right: 0),
            UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 120),
            .zero
        ].enumerated() {
            controller.additionalSafeAreaInsets = insets
            await settle(controller, accessory: accessory)

            let safeFrame = accessory.safeAreaLayoutGuide.layoutFrame
            let dayFrame = accessory.bubbleView.convert(accessory.bubbleView.bounds, to: accessory)
            XCTAssertEqual(accessory.bounds.width, 760)
            XCTAssertGreaterThanOrEqual(accessory.safeAreaInsets.left, insets.left)
            XCTAssertGreaterThanOrEqual(accessory.safeAreaInsets.right, insets.right)
            XCTAssertEqual(dayFrame.minX, accessory.bounds.minX, accuracy: 1)
            XCTAssertEqual(dayFrame.maxX, accessory.bounds.maxX, accuracy: 1)

            for button in [dayButton, clearButton] {
                let frame = button.convert(button.bounds, to: accessory)
                XCTAssertGreaterThanOrEqual(frame.minX, safeFrame.minX)
                XCTAssertLessThanOrEqual(frame.maxX, safeFrame.maxX)
                XCTAssertGreaterThanOrEqual(frame.height, 44)
            }
            XCTAssertTrue(dayButton.isSelected)
            dayButton.sendActions(for: .touchUpInside)
            clearButton.sendActions(for: .touchUpInside)
            XCTAssertEqual(selectedDates, Array(repeating: date, count: index + 1))
            XCTAssertEqual(clearCount, index + 1)
        }
    }

    func testFullWidthStripCanScrollUnderBarAndKeepSelectionSafeAfterInsetChanges() async throws {
        let accessory = TimetableTopAccessoryView()
        let start = Date(timeIntervalSince1970: 1_779_408_000)
        let dates = (0..<12).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: start) }
        accessory.bubbleView.setDates(dates, selectedDate: dates.first)
        let (window, controller) = mount(accessory)
        defer { window.isHidden = true }
        controller.additionalSafeAreaInsets.left = 180
        await settle(controller, accessory: accessory)

        let scroll = try XCTUnwrap(accessory.bubbleView.subviews.first as? UIScrollView)
        let buttons = descendants(of: scroll).compactMap { $0 as? UIButton }
        let first = try XCTUnwrap(buttons.first)
        let last = try XCTUnwrap(buttons.last)
        XCTAssertEqual(scroll.bounds.width, accessory.bounds.width, accuracy: 1)
        XCTAssertGreaterThan(scroll.contentSize.width, scroll.bounds.width + 80)
        assertSafe(first, in: accessory)

        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x + 80, y: scroll.contentOffset.y), animated: false)
        await settle(controller, accessory: accessory)
        let scrollingFrame = first.convert(first.bounds, to: accessory)
        XCTAssertLessThan(scrollingFrame.minX, accessory.safeAreaLayoutGuide.layoutFrame.minX)
        XCTAssertGreaterThan(scrollingFrame.maxX, accessory.bounds.minX)

        accessory.bubbleView.setSelectedDate(dates.last, animated: false)
        await settle(controller, accessory: accessory)
        assertSafe(last, in: accessory)
        controller.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 120)
        await settle(controller, accessory: accessory)
        assertSafe(last, in: accessory)
        XCTAssertTrue(last.isSelected)
    }

    func testSafeAreaCreatesScrollRoomWhenButtonsFitTheFullViewport() async throws {
        let accessory = TimetableTopAccessoryView()
        let start = Date(timeIntervalSince1970: 1_779_408_000)
        let dates = (0..<5).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: start) }
        accessory.bubbleView.setDates(dates, selectedDate: dates.last)
        let (window, controller) = mount(accessory)
        defer { window.isHidden = true }
        controller.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 200, bottom: 0, right: 200)
        await settle(controller, accessory: accessory)

        let scroll = try XCTUnwrap(accessory.bubbleView.subviews.first as? UIScrollView)
        let buttons = descendants(of: scroll).compactMap { $0 as? UIButton }
        let first = try XCTUnwrap(buttons.first)
        let last = try XCTUnwrap(buttons.last)
        XCTAssertLessThan(scroll.contentSize.width, scroll.bounds.width)
        XCTAssertGreaterThan(scroll.contentSize.width, accessory.safeAreaLayoutGuide.layoutFrame.width)
        assertSafe(last, in: accessory)

        accessory.bubbleView.setSelectedDate(dates.first, animated: false)
        await settle(controller, accessory: accessory)
        assertSafe(first, in: accessory)
    }

    private func mount(_ accessory: TimetableTopAccessoryView) -> (UIWindow, UIViewController) {
        let controller = UIViewController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 760, height: 500))
        window.rootViewController = controller
        accessory.frame = CGRect(x: 0, y: 100, width: 760, height: 130)
        controller.view.addSubview(accessory)
        window.isHidden = false
        return (window, controller)
    }

    private func settle(_ controller: UIViewController, accessory: UIView) async {
        for _ in 0..<3 {
            controller.view.setNeedsLayout()
            controller.view.layoutIfNeeded()
            accessory.layoutIfNeeded()
            await Task.yield()
        }
    }

    private func assertSafe(_ button: UIButton, in accessory: UIView, file: StaticString = #filePath, line: UInt = #line) {
        let frame = button.convert(button.bounds, to: accessory)
        let safeFrame = accessory.safeAreaLayoutGuide.layoutFrame
        XCTAssertGreaterThanOrEqual(frame.minX, safeFrame.minX - 1, file: file, line: line)
        XCTAssertLessThanOrEqual(frame.maxX, safeFrame.maxX + 1, file: file, line: line)
    }

    private func descendants(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }
}
