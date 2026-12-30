import UIKit
import XCTest

extension MapSheetPresentationTests {
    func allSubviews(_ view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap(allSubviews)
    }

    func waitForCondition(file: StaticString = #filePath, line: UInt = #line, _ condition: () -> Bool) async {
        for _ in 0..<60 {
            // Layout must run while UIKit finishes a presentation or a trait change.
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(50))
        }
        XCTFail("The UIKit presentation did not reach the expected state.", file: file, line: line)
    }

    func hasVerticalBar(_ panel: UIViewController) -> Bool {
        guard #available(iOS 27.1, *) else { return false }
        return panel.traitCollection.verticalBarEdge != .unspecified
    }

    func changeHeight(of sheet: UISheetPresentationController, to height: UISheetPresentationController.Detent.Identifier) async {
        await withCheckedContinuation { continuation in
            CATransaction.begin()
            CATransaction.setCompletionBlock { continuation.resume() }
            sheet.animateChanges { sheet.selectedDetentIdentifier = height }
            CATransaction.commit()
        }
    }

    func assertInlineTitle(
        _ title: UIView, in panel: UINavigationController, file: StaticString = #filePath, line: UInt = #line
    ) {
        let bar = panel.navigationBar
        let frame = title.convert(title.bounds, to: bar)
        XCTAssertTrue(title.isDescendant(of: bar), file: file, line: line)
        XCTAssertEqual(frame.midX, bar.bounds.midX, accuracy: 2, file: file, line: line)
        XCTAssertTrue(bar.bounds.contains(CGPoint(x: frame.midX, y: frame.midY)), file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.minX, 52, file: file, line: line)
        XCTAssertLessThanOrEqual(frame.maxX, bar.bounds.width - 52, file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.height, 34, file: file, line: line)
    }

    func assertVerticalBar(
        in panel: UIView, beside content: CGRect, count: Int, window: UIWindow,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        // UIKit exposes identifiers on the bar items, but only their buttons have screen positions.
        let card = panel.convert(panel.bounds, to: window)
        let buttons = allSubviews(window).compactMap { $0 as? UIButton }.map {
            $0.convert($0.bounds, to: window)
        }.filter { !$0.isEmpty && ($0.minX > content.maxX || $0.maxX < content.minX) }
        XCTAssertEqual(buttons.count, count, "Side controls \(buttons)", file: file, line: line)
        for button in buttons {
            XCTAssertTrue(card.contains(button), "Control \(button) outside sheet \(card)", file: file, line: line)
        }
    }

    func assertSearchPlacement(
        field: CGRect, sheet: CGRect, tabs: CGRect, in window: UIWindow,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        XCTAssertFalse(field.intersects(tabs), file: file, line: line)
        if window.traitCollection.userInterfaceIdiom == .phone && tabs.width > tabs.height && tabs.minY > window.bounds.midY {
            XCTAssertGreaterThan(sheet.maxY, tabs.midY, file: file, line: line)
            XCTAssertLessThanOrEqual(field.minY - sheet.minY, 20, file: file, line: line)
            XCTAssertLessThanOrEqual(tabs.minY - field.maxY, 22, file: file, line: line)
            XCTAssertEqual(field.midY, (sheet.minY + tabs.minY) / 2, accuracy: 8,
                           "Field \(field), sheet \(sheet), tabs \(tabs)", file: file, line: line)
        } else if #available(iOS 27.1, *), window.traitCollection.verticalBarEdge != .unspecified {
            // A floating search card has a wider system margin than a medium or large sheet.
            XCTAssertEqual(sheet.midX, window.bounds.midX, accuracy: 1, file: file, line: line)
            XCTAssertGreaterThanOrEqual(sheet.width, window.bounds.width - 64, file: file, line: line)
            XCTAssertGreaterThanOrEqual(sheet.maxY, window.safeAreaLayoutGuide.layoutFrame.maxY, file: file, line: line)
        } else {
            XCTAssertFalse(sheet.intersects(tabs), file: file, line: line)
        }
    }

    func makeWindow(
        _ controller: UIViewController,
        size: CGSize? = nil,
        horizontalSizeClass: UIUserInterfaceSizeClass = .compact
    ) -> UIWindow {
        let window: UIWindow
        if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) {
            window = UIWindow(windowScene: scene)
            // Keep the scene’s actual geometry and bar placement unless a test requests another size.
            if let size { window.frame = CGRect(origin: .zero, size: size) }
        } else {
            window = UIWindow(frame: CGRect(origin: .zero, size: size ?? CGSize(width: 402, height: 874)))
        }
        controller.traitOverrides.horizontalSizeClass = horizontalSizeClass
        let tabs = UITabBarController()
        if #available(iOS 18.0, *) { tabs.mode = .tabBar }
        tabs.viewControllers = [controller]
        if let size, size.width > size.height {
            // The foreground scene can reset the window to the simulator's portrait size.
            // Size the child tabs independently to exercise the requested landscape layout.
            let root = UIViewController()
            window.rootViewController = root
            root.addChild(tabs)
            tabs.view.frame = CGRect(origin: .zero, size: size)
            root.view.addSubview(tabs.view)
            tabs.didMove(toParent: root)
        } else {
            window.rootViewController = tabs
        }
        window.makeKeyAndVisible()
        controller.loadViewIfNeeded()
        window.layoutIfNeeded()
        return window
    }
}
