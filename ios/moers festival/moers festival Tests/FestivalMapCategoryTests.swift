import Events
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class FestivalMapCategoryTests: XCTestCase {
    func testTapSelectsExactlyOneCategoryAndRepeatedTapStaysSilent() async throws {
        let feedback = FestivalMapSelectionFeedbackSpy()
        let strip = FestivalMapCategoriesView(feedbackGenerator: feedback)
        let buttons = try buttons(in: strip)
        var selections: [FestivalMapFilter] = []
        strip.onSelect = { selections.append($0) }

        buttons[1].sendActions(for: .touchDown)
        XCTAssertEqual(feedback.prepareCount, 1)
        XCTAssertEqual(feedback.selectionCount, 0)
        buttons[1].sendActions(for: .touchUpInside)
        buttons[1].sendActions(for: .touchUpInside)

        XCTAssertEqual(strip.selectedFilter, .venues)
        XCTAssertEqual(buttons.filter(\.isSelected), [buttons[1]])
        XCTAssertEqual(selections, [.venues, .venues])
        XCTAssertEqual(feedback.selectionCount, 1)
        strip.select(.food)
        XCTAssertEqual(feedback.selectionCount, 1)
        XCTAssertEqual(buttons.filter(\.isSelected), [buttons[3]])
    }

    func testSelectedCategoryStaysVisibleAfterNarrowingAndLargerText() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let controller = UIViewController()
        let strip = FestivalMapCategoriesView()
        strip.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(strip)
        let width = strip.widthAnchor.constraint(equalToConstant: 500)
        NSLayoutConstraint.activate([
            width,
            strip.leadingAnchor.constraint(equalTo: controller.view.leadingAnchor),
            strip.topAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.topAnchor)
        ])
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.layoutIfNeeded()
        strip.select(.food)
        width.constant = 280
        controller.view.layoutIfNeeded()
        let scroll = try XCTUnwrap(strip.subviews.first as? UIScrollView)
        let selected = try XCTUnwrap(try buttons(in: strip).last)
        XCTAssertTrue(scroll.bounds.contains(selected.convert(selected.bounds, to: scroll)))

        controller.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        try await Task.sleep(for: .milliseconds(40))
        controller.view.layoutIfNeeded()
        XCTAssertTrue(scroll.bounds.contains(selected.convert(selected.bounds, to: scroll)))
        XCTAssertEqual(try buttons(in: strip).filter(\.isSelected), [selected])
        XCTAssertFalse(strip.hasAmbiguousLayout)
    }

    func testCategoryTapFiltersDrawerResults() async throws {
        let drawer = NewMapDrawerViewController()
        drawer.loadViewIfNeeded()
        drawer.updatePlaces([.stub(withID: 1)])
        let buttons = try buttons(in: drawer.categoriesView)
        buttons[2].sendActions(for: .touchUpInside)
        XCTAssertEqual(drawer.selectedFilter, .booths)
        XCTAssertEqual(drawer.dataSource.snapshot().numberOfItems, 0)
        buttons[0].sendActions(for: .touchUpInside)
        XCTAssertEqual(drawer.dataSource.snapshot().itemIdentifiers, [.venue(1)])
    }

    private func buttons(in strip: FestivalMapCategoriesView) throws -> [UIButton] {
        let scroll = try XCTUnwrap(strip.subviews.first as? UIScrollView)
        let stack = try XCTUnwrap(scroll.subviews.first as? UIStackView)
        return stack.arrangedSubviews.compactMap { $0 as? UIButton }
    }
}
