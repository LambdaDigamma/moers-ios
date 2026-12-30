import Events
import UIKit
import XCTest
@testable import Moers

@MainActor
final class EventsAdaptiveLayoutTests: XCTestCase {
    func testQuickFiltersGrowAtTheLargestTextSize() async throws {
        for width in [CGFloat(375), 1024] {
            let normalHeight = try await quickFilterHeight(width: width, category: .large)
            let accessibleHeight = try await quickFilterHeight(width: width, category: .accessibilityExtraExtraExtraLarge)
            XCTAssertGreaterThanOrEqual(normalHeight, 44)
            XCTAssertGreaterThan(accessibleHeight, normalHeight)
        }
    }

    func testSpotlightTextGrowsAndFitsWhenAccessibilityLayoutHidesThePhoto() async throws {
        for width in [CGFloat(375), 1024] {
            let normalHeight = try await spotlightTitleHeight(width: width, category: .large)
            let accessibleHeight = try await spotlightTitleHeight(width: width, category: .accessibilityExtraExtraExtraLarge)
            XCTAssertGreaterThan(accessibleHeight, normalHeight)
        }
    }

    func testCollectionFillsViewAndFirstCardsRespectAsymmetricInsets() async throws {
        for width in [CGFloat(375), 1024] {
            for category in [UIContentSizeCategory.large, .accessibilityExtraExtraExtraLarge] {
                let (window, collection) = try install(width: width, category: category)
                defer { window.isHidden = true }
                await settle(collection)
                let rootView = try XCTUnwrap(collection.superview)
                let safeFrame = rootView.safeAreaLayoutGuide.layoutFrame
                XCTAssertEqual(collection.frame, rootView.bounds)
                XCTAssertGreaterThanOrEqual(collection.adjustedContentInset.top, rootView.safeAreaInsets.top)
                XCTAssertGreaterThanOrEqual(collection.adjustedContentInset.bottom, rootView.safeAreaInsets.bottom)

                // The scrolling surface reaches the edges. At rest the first image and event stay readable.
                for section in [0, 1] {
                    let path = IndexPath(item: 0, section: section)
                    collection.scrollToItem(at: path, at: .top, animated: false)
                    await settle(collection)
                    let cell = try XCTUnwrap(collection.cellForItem(at: path))
                    let frame = cell.convert(cell.bounds, to: rootView)
                    XCTAssertGreaterThanOrEqual(frame.minX, safeFrame.minX - 1)
                    XCTAssertLessThanOrEqual(frame.maxX, safeFrame.maxX + 1)
                }
            }
        }
    }

    func testCalendarUsesTwoColumnsOnlyWhenThereIsRoomAndWrapsLongTitles() async throws {
        let name = "Museum tour with the artists and a walk through the old town"
        let events = [Event(id: 1, name: name, startDate: Date()), Event(id: 2, name: "Tour", startDate: Date())]
        for (width, category) in [(CGFloat(375), UIContentSizeCategory.large), (1024, .large), (1024, .accessibilityExtraExtraLarge)] {
            let (window, collection) = try install(width: width, category: category, events: events)
            defer { window.isHidden = true }
            await settle(collection)
            let first = IndexPath(item: 0, section: 0)
            collection.scrollToItem(at: first, at: .top, animated: false)
            await settle(collection)
            let cell = try XCTUnwrap(collection.cellForItem(at: first))
            let second = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: 1, section: 0)))
            if width > 800 && !category.isAccessibilityCategory {
                XCTAssertEqual(cell.frame.minY, second.frame.minY, accuracy: 1)
                XCTAssertGreaterThan(second.frame.minX, cell.frame.maxX)
                let safeFrame = collection.safeAreaLayoutGuide.layoutFrame
                XCTAssertGreaterThanOrEqual(cell.frame.minX, safeFrame.minX)
                XCTAssertLessThanOrEqual(second.frame.maxX, safeFrame.maxX)
                XCTAssertEqual(second.frame.width, cell.frame.width, accuracy: 1)
            } else {
                XCTAssertGreaterThanOrEqual(second.frame.minY, cell.frame.maxY)
            }
            let label = try XCTUnwrap(labels(in: cell).first { $0.text == name })
            XCTAssertEqual(label.numberOfLines, 0)
            assertTextFits(in: cell, context: "width \(width), text \(category.rawValue)")
        }
    }

    private func quickFilterHeight(width: CGFloat, category: UIContentSizeCategory) async throws -> CGFloat {
        let (window, collection) = try install(width: width, category: category)
        defer { window.isHidden = true }
        await settle(collection)
        let navigation = try XCTUnwrap(window.rootViewController as? UINavigationController)
        guard let palette = navigation.topViewController?.navigationItem.timetableBottomPalette else {
            throw XCTSkip("Navigation bar palette unavailable")
        }
        let label = try XCTUnwrap(labels(in: palette).first { $0.text == EventQuickFilter.today.title })
        XCTAssertGreaterThanOrEqual(palette.bounds.height, label.bounds.height)
        return palette.bounds.height
    }

    private func spotlightTitleHeight(width: CGFloat, category: UIContentSizeCategory) async throws -> CGFloat {
        let (window, collection) = try install(width: width, category: category)
        defer { window.isHidden = true }
        await settle(collection)
        let path = IndexPath(item: 0, section: 0)
        collection.scrollToItem(at: path, at: .top, animated: false)
        await settle(collection)
        let cell = try XCTUnwrap(collection.cellForItem(at: path))
        assertTextFits(in: cell, context: "width \(width), text \(category.rawValue)")
        let title = try XCTUnwrap(labels(in: cell).first { $0.text == "Museum tour with the artists and a walk through the old town" })
        XCTAssertEqual(title.numberOfLines, 0)
        // The large-text layout removes the photo. The text must still grow, even on a wide iPad.
        return title.bounds.height
    }

    private func install(
        width: CGFloat,
        category: UIContentSizeCategory,
        events: [Event]? = nil
    ) throws -> (UIWindow, UICollectionView) {
        let event = Event(
            id: 1,
            name: "Museum tour with the artists and a walk through the old town",
            startDate: Date(),
            category: "Art",
            image: URL(fileURLWithPath: "/nonexistent-events-layout-test-image")
        )
        let controller = Moers.EventsViewController(eventService: StaticEventService(events: .success(events ?? [event])))
        controller.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 24, bottom: 0, right: 72)
        let navigation = UINavigationController(rootViewController: controller)
        navigation.traitOverrides.preferredContentSizeCategory = category
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 1200))
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        controller.loadViewIfNeeded()
        let collection = try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UICollectionView }.first)
        return (window, collection)
    }

    private func settle(_ view: UIView) async {
        for _ in 0..<12 {
            view.setNeedsLayout()
            view.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    private func assertTextFits(in cell: UICollectionViewCell, context: String, file: StaticString = #filePath, line: UInt = #line) {
        for label in labels(in: cell) where !(label.text ?? "").isEmpty {
            let fitting = label.sizeThatFits(CGSize(width: label.bounds.width, height: .greatestFiniteMagnitude))
            XCTAssertLessThanOrEqual(
                fitting.height, label.bounds.height + 1,
                "\(context): \(label.text ?? "") in \(label.bounds), cell \(cell.bounds)", file: file, line: line
            )
            let frame = label.convert(label.bounds, to: cell.contentView)
            XCTAssertGreaterThanOrEqual(frame.minY, -1, file: file, line: line)
            XCTAssertLessThanOrEqual(frame.maxY, cell.contentView.bounds.maxY + 1, file: file, line: line)
            XCTAssertGreaterThanOrEqual(frame.minX, -1, file: file, line: line)
            XCTAssertLessThanOrEqual(frame.maxX, cell.contentView.bounds.maxX + 1, file: file, line: line)
        }
    }

    private func labels(in view: UIView) -> [UILabel] {
        guard !view.isHidden else { return [] }
        return (view as? UILabel).map { [$0] } ?? view.subviews.flatMap(labels(in:))
    }
}
