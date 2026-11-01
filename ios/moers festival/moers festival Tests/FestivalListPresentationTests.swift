import AppScaffold
import Events
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class FestivalListPresentationTests: XCTestCase {
    func testInfoSelectionAndReuseKeepReadableTextWithoutAddingConstraints() async throws {
        let info = makeInfoView()
        let controller = UIViewController()
        controller.view = info
        let window = mount(controller)
        defer { window.isHidden = true }
        let indexPath = IndexPath(item: 0, section: 1)

        for style in [UIUserInterfaceStyle.light, .dark] {
            controller.overrideUserInterfaceStyle = style
            for _ in 0..<5 {
                info.collectionView.reloadData()
                await settle(window)
                let cell = try XCTUnwrap(info.collectionView.cellForItem(at: indexPath))
                cell.tintColor = .black
                info.collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
                await settle(window)
                try assertReadableSelection(cell)
                let separatorConstraints = constraints(in: cell).filter {
                    ($0.firstItem as? UILayoutGuide) === (cell as? UICollectionViewListCell)?.separatorLayoutGuide
                        && $0.firstAttribute == .leading
                        && ($0.secondItem as? UIView) === cell.contentView
                        && $0.secondAttribute == .leading
                }
                XCTAssertEqual(separatorConstraints.count, 1, "Reuse must not add separator constraints.")
                info.collectionView.deselectItem(at: indexPath, animated: false)
            }
        }
    }

    func testTimetableSelectionKeepsPrimaryAndSecondaryTextReadable() async throws {
        let controller = UIViewController()
        let page = TimetableDayPageCell(frame: CGRect(x: 0, y: 0, width: 390, height: 650))
        controller.view.addSubview(page)
        let window = mount(controller)
        defer { window.isHidden = true }
        page.configure(
            events: [EventListItemViewModel(eventID: 1, title: "Selected concert")],
            isFilterActive: false, displayMode: .compact, onSelectEvent: { _ in }
        )
        for style in [UIUserInterfaceStyle.light, .dark] {
            controller.overrideUserInterfaceStyle = style
            for selection in [1, nil, 1] as [Int?] {
                page.selectedEventID = selection
                await settle(window)
                let cell = try XCTUnwrap(page.listView.cellForItem(at: IndexPath(item: 0, section: 0)))
                cell.tintColor = .black
                cell.setNeedsUpdateConfiguration()
                await settle(window)
                if selection != nil { try assertReadableSelection(cell, includesSecondaryText: true) }
                XCTAssertEqual(cell.isSelected, selection != nil)
            }
        }
    }

    func testInfoHeroGrowsWhenTextSizeChangesWhileVisible() async throws {
        let controller = UIViewController()
        controller.traitOverrides.preferredContentSizeCategory = .large
        let info = makeInfoView()
        controller.view = info
        let window = mount(controller)
        defer { window.isHidden = true }
        await settle(window)
        let indexPath = IndexPath(item: 0, section: 0)
        let hero = try XCTUnwrap(info.collectionView.cellForItem(at: indexPath))
        let title = try XCTUnwrap(labels(in: hero).first { $0.text == "Plan your festival visit" })
        let initialFontSize = title.font.pointSize
        let initialHeight = hero.bounds.height

        controller.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        await settle(window)
        XCTAssertGreaterThan(title.font.pointSize, initialFontSize * 1.5)
        XCTAssertGreaterThan(hero.bounds.height, initialHeight)
        XCTAssertFalse(title.hasAmbiguousLayout)
        XCTAssertGreaterThanOrEqual(title.bounds.height + 1, title.sizeThatFits(title.bounds.size).height)
    }

    private func makeInfoView() -> OtherView {
        OtherView(viewModel: OtherViewModel(
            hero: OtherHeroContent(
                title: "Plan your festival visit", subtitle: "Tickets, travel and access information.",
                symbolName: "info.circle.fill", iconStyle: .indigo
            ),
            sections: [Section(title: "Information", rows: [
                Row(title: "Licenses", symbolName: "curlybraces.square.fill", iconStyle: .gray)
            ])]
        ))
    }

    private func mount(_ controller: UIViewController) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        return window
    }

    private func assertReadableSelection(
        _ cell: UICollectionViewCell, includesSecondaryText: Bool = false,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let background = try XCTUnwrap(cell.backgroundConfiguration, file: file, line: line)
        let traits = cell.traitCollection
        let base = components(.systemBackground, traits: traits)
        let fill = composite(components(background.resolvedBackgroundColor(for: cell.tintColor), traits: traits), over: base)
        let primary = composite(components(.label, traits: traits), over: fill)
        XCTAssertGreaterThanOrEqual(contrast(primary, fill), 4.5, file: file, line: line)
        if includesSecondaryText {
            let secondary = composite(components(.secondaryLabel, traits: traits), over: fill)
            XCTAssertGreaterThanOrEqual(contrast(secondary, fill), 3, file: file, line: line)
        }
    }

    private func components(_ color: UIColor, traits: UITraitCollection) -> [CGFloat] {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue, alpha]
    }

    private func composite(_ color: [CGFloat], over background: [CGFloat]) -> [CGFloat] {
        (0..<3).map { color[$0] * color[3] + background[$0] * (1 - color[3]) } + [1]
    }

    private func contrast(_ first: [CGFloat], _ second: [CGFloat]) -> CGFloat {
        func luminance(_ color: [CGFloat]) -> CGFloat {
            let linear = color.prefix(3).map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return linear[0] * 0.2126 + linear[1] * 0.7152 + linear[2] * 0.0722
        }
        let values = [luminance(first), luminance(second)]
        return (values.max()! + 0.05) / (values.min()! + 0.05)
    }

    private func labels(in view: UIView) -> [UILabel] {
        (view as? UILabel).map { [$0] } ?? view.subviews.flatMap { labels(in: $0) }
    }

    private func constraints(in view: UIView) -> [NSLayoutConstraint] {
        view.constraints + view.subviews.flatMap { constraints(in: $0) }
    }

    private func settle(_ view: UIView) async {
        for _ in 0..<8 {
            view.setNeedsLayout()
            view.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }
}
