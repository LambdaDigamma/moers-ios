import Core
import UIKit
import XCTest
@testable import MapFeature

extension MapSheetPresentationTests {
    func testExpandedCameraFitsTheActionsWithoutAnEmptyPage() async throws {
        let map = MapContainerTestController()
        let window = makeWindow(map)
        defer { window.isHidden = true }
        await waitForCondition { map.searchSheet.sheet != nil && !map.panelNavigationController.isBeingPresented }
        map.showLocation(Camera.stub(withID: 1), animated: false)
        let panel = try XCTUnwrap(map.detailSheet.panel)
        await waitForCondition { panel.view.window === window && panel.transitionCoordinator == nil }
        let sheet = try XCTUnwrap(map.detailSheet.sheet)
        sheet.selectedDetentIdentifier = sheet.detents.last?.identifier
        let button = try XCTUnwrap(allSubviews(panel.view).first { $0.accessibilityIdentifier == "MapPlaceAction-camera" })
        let tabs = try XCTUnwrap(map.tabBarController?.tabBar)
        let tabFrame = tabs.convert(tabs.bounds, to: window)
        let bottom = tabFrame.width > tabFrame.height && tabFrame.minY > window.bounds.midY ? tabFrame.minY : window.bounds.maxY
        await waitForCondition {
            window.layoutIfNeeded()
            let frame = button.convert(button.bounds, to: window)
            let panelFrame = panel.view.convert(panel.view.bounds, to: window)
            let gap = min(panelFrame.maxY, bottom) - frame.maxY
            return frame.height >= 44 && !tabFrame.intersects(frame) && (8...32).contains(gap)
        }
        let point = CGPoint(x: button.bounds.midX, y: button.bounds.midY)
        let hit = window.hitTest(button.convert(point, to: window), with: nil)
        XCTAssertTrue(hit === button || hit?.isDescendant(of: button) == true)
        map.suspendPanelPresentation()
    }

    func testTravelTimeKeepsRouteAccessibleInTheActionRow() async throws {
        let header = MapPlaceHeaderView(frame: CGRect(x: 0, y: 0, width: 360, height: 160))
        header.configure(title: "Moerser Schloss", subtitle: "Kastell", availableActions: [.route, .call, .website])
        header.layoutIfNeeded()
        let buttons = allSubviews(header).compactMap { $0 as? UIButton }
        XCTAssertEqual(buttons.count, 3)
        let route = try XCTUnwrap(buttons.first { $0.accessibilityIdentifier == "MapRouteButton" })
        let action = try XCTUnwrap(route.accessibilityLabel)
        let height = header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height
        header.showTravelTime(minutes: 9)
        header.layoutIfNeeded()

        XCTAssertTrue(route.configuration?.title?.contains("9") == true)
        XCTAssertEqual(route.accessibilityLabel, action)
        XCTAssertEqual(route.accessibilityValue, route.configuration?.title)
        XCTAssertEqual(header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height, height, accuracy: 1)
        for button in buttons {
            XCTAssertEqual(button.frame.midY, route.frame.midY, accuracy: 1)
            XCTAssertGreaterThanOrEqual(button.bounds.height, 44)
        }
        var selected: MapPlaceAction?
        header.performAction = { selected = $0 }
        route.sendActions(for: .primaryActionTriggered)
        XCTAssertEqual(selected, .route)
    }

    func testSearchAndResultsHaveMatchingMarginsInsideTheSheet() async throws {
        let map = MapContainerTestController()
        let window = makeWindow(map)
        defer { window.isHidden = true }
        let panel = map.panelNavigationController
        let page = map.searchViewController
        let list = page.searchDrawer.collectionView
        let field = page.searchController.searchBar.searchTextField
        let first = IndexPath(item: 0, section: 1)
        page.didReceiveCameras([Camera.stub(withID: 1)])
        await waitForCondition { map.searchSheet.sheet != nil && panel.transitionCoordinator == nil }
        let sheet = try XCTUnwrap(map.searchSheet.sheet)
        sheet.selectedDetentIdentifier = .medium
        await waitForCondition {
            window.layoutIfNeeded()
            return !list.isHidden && list.cellForItem(at: first) != nil
        }

        let cell = try XCTUnwrap(list.cellForItem(at: first))
        let row = cell.convert(cell.bounds, to: panel.view)
        let search = field.convert(field.bounds, to: panel.view)
        XCTAssertEqual(search.midX, panel.view.bounds.midX, accuracy: 1)
        XCTAssertEqual(row.midX, search.midX, accuracy: 1)
        XCTAssertEqual(row.width, search.width, accuracy: 10)
        XCTAssertGreaterThanOrEqual(row.width, panel.view.bounds.width - 48)
        map.suspendPanelPresentation()
    }

    func testCategoryTapFiltersPlacesAndKeepsTheSearchFieldAvailable() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let panel = controller.panelNavigationController
        let page = controller.searchViewController
        let list = page.searchDrawer.collectionView
        let camera = Camera.stub(withID: 1)
        let entry = Entry(id: 2, name: "Bakery", street: "Street", houseNumber: "1",
                          postcode: "47441", place: "Moers", lat: 51.45, lng: 6.63)
        entry.tags = ["Bakery"]
        page.didReceiveCameras([camera])
        page.didReceiveEntries([entry])
        await waitForCondition { panel.presentingViewController != nil && panel.transitionCoordinator == nil }
        let sheet = try XCTUnwrap(panel.presentationController as? UISheetPresentationController)
        sheet.selectedDetentIdentifier = .medium
        let first = IndexPath(item: 0, section: 0)
        let second = IndexPath(item: 1, section: 0)
        let place = IndexPath(item: 0, section: 1)
        await waitForCondition {
            window.layoutIfNeeded()
            return !list.isHidden && list.cellForItem(at: first) != nil && list.cellForItem(at: place) != nil
        }
        let firstCategory = try XCTUnwrap(list.cellForItem(at: first))
        let secondCategory = try XCTUnwrap(list.cellForItem(at: second))
        XCTAssertEqual(firstCategory.frame.minY, secondCategory.frame.minY, accuracy: 1)
        XCTAssertGreaterThanOrEqual(firstCategory.bounds.height, 44)
        XCTAssertTrue(firstCategory.accessibilityTraits.contains(.button))
        XCTAssertEqual(list.numberOfItems(inSection: 1), 2)
        let result = try XCTUnwrap(list.cellForItem(at: place))
        XCTAssertTrue(list.bounds.contains(result.convert(result.bounds, to: list)))
        page.collectionView(list, didSelectItemAt: first)
        let field = page.searchController.searchBar.searchTextField
        XCTAssertTrue(field.window === window)
        XCTAssertEqual(field.tokens.first?.representedObject as? String, camera.localizedCategory)
        XCTAssertEqual(list.numberOfItems(inSection: 1), 1)
        XCTAssertEqual(list.numberOfItems(inSection: 0), 0, "Incompatible categories must not be suggested")
        page.focusSearch()
        await waitForCondition {
            field.isFirstResponder && !page.searchController.isBeingPresented
                && page.searchController.transitionCoordinator == nil
        }
        window.layoutIfNeeded()
        let frame = field.convert(field.bounds, to: panel.view)
        XCTAssertGreaterThan(frame.width, panel.view.bounds.width / 2)
        XCTAssertTrue(panel.view.bounds.contains(frame))
        XCTAssertGreaterThan(list.bounds.height, 0)
        XCTAssertFalse(list.isHidden)
        field.tokens = []
        XCTAssertEqual(list.numberOfItems(inSection: 1), 2)
        controller.suspendPanelPresentation()
    }

    func testShrinkingSearchKeepsFieldVisibleAboveTabBar() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let panel = controller.panelNavigationController
        await waitForCondition {
            panel.presentingViewController != nil && !panel.isBeingPresented
                && panel.transitionCoordinator == nil
        }
        let sheet = try XCTUnwrap(panel.presentationController as? UISheetPresentationController)
        let page = controller.searchViewController
        let search = page.searchController
        let field = search.searchBar.searchTextField
        controller.showSearch(focusSearch: true, animated: false)
        await waitForCondition { field.isFirstResponder && !search.isBeingPresented && search.transitionCoordinator == nil }
        search.searchBar.text = "Shell"
        let token = UISearchToken(icon: nil, text: "Diesel")
        token.representedObject = "Diesel"
        field.tokens = [token]
        sheet.animateChanges { sheet.selectedDetentIdentifier = MapSheetPresentationController.compactDetent }
        // Simulate UIKit's notification after a user changes the selected detent.
        controller.sheetPresentationControllerDidChangeSelectedDetentIdentifier(sheet)
        await waitForCondition {
            window.layoutIfNeeded()
            return panel.view.bounds.height < window.bounds.height / 2
                && field.window === window && !field.isFirstResponder
        }
        XCTAssertNotNil(panel.presentingViewController)
        XCTAssertTrue(panel.topViewController === page)
        XCTAssertTrue(search.isActive)
        XCTAssertFalse(panel.isNavigationBarHidden)
        XCTAssertFalse(search.searchBar.isHidden || field.isHidden)
        XCTAssertTrue(page.searchDrawer.collectionView.isHidden)
        XCTAssertEqual(search.searchBar.text, "Shell")
        XCTAssertEqual(field.tokens.first?.representedObject as? String, "Diesel")
        let fieldFrame = field.convert(field.bounds, to: window)
        let panelFrame = panel.view.convert(panel.view.bounds, to: window)
        let tabBar = try XCTUnwrap(controller.tabBarController?.tabBar)
        let tabFrame = tabBar.convert(tabBar.bounds, to: window)
        let searchRowFrame = search.searchBar.convert(search.searchBar.bounds, to: window)
        XCTAssertGreaterThanOrEqual(searchRowFrame.width, panelFrame.width - 48)
        XCTAssertGreaterThan(fieldFrame.width, 0)
        XCTAssertGreaterThanOrEqual(fieldFrame.minY, panelFrame.minY)
        XCTAssertLessThanOrEqual(fieldFrame.maxY, panelFrame.maxY)
        assertSearchPlacement(field: fieldFrame, sheet: panelFrame, tabs: tabFrame, in: window)

        page.focusSearch()
        await waitForCondition { field.isFirstResponder }
        XCTAssertEqual(sheet.selectedDetentIdentifier, .large)
        await waitForCondition { !page.searchDrawer.collectionView.isHidden }
        XCTAssertEqual(search.searchBar.text, "Shell")
        controller.suspendPanelPresentation()
    }

    func testSearchHasNoEmptyNavigationRowOrBottomGap() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let panel = controller.panelNavigationController
        await waitForCondition {
            window.layoutIfNeeded()
            return panel.presentingViewController != nil && !panel.isBeingPresented
                && panel.transitionCoordinator == nil
        }
        let sheet = try XCTUnwrap(panel.presentationController as? UISheetPresentationController)
        sheet.selectedDetentIdentifier = .large
        await waitForCondition { window.layoutIfNeeded(); return panel.view.bounds.height > window.bounds.height / 2 }
        let page = controller.searchViewController
        let field = page.searchController.searchBar.searchTextField
        let fieldFrame = field.convert(field.bounds, to: panel.view)
        XCTAssertLessThanOrEqual(fieldFrame.minY, 32)
        XCTAssertGreaterThanOrEqual(fieldFrame.width, panel.view.bounds.width - 48)
        let list = page.searchDrawer.collectionView
        XCTAssertEqual(list.frame.maxY, page.view.bounds.maxY, accuracy: 1)
        XCTAssertEqual(panel.additionalSafeAreaInsets, .zero)
        XCTAssertGreaterThanOrEqual(list.adjustedContentInset.bottom, page.view.safeAreaInsets.bottom)
        let bar = try XCTUnwrap(controller.tabBarController?.tabBar)
        let tabs = bar.convert(bar.bounds, to: window)
        if tabs.width > tabs.height && tabs.minY > window.bounds.midY {
            let frame = list.convert(list.bounds, to: window)
            XCTAssertLessThanOrEqual(frame.maxY - list.adjustedContentInset.bottom, tabs.minY + 1,
                                     "List \(frame), insets \(list.adjustedContentInset), tabs \(tabs)")
        }
        controller.suspendPanelPresentation()
    }

    func testSearchFieldRemainsVisibleAfterRepeatedDismissal() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let page = controller.searchViewController
        let search = page.searchController
        let field = search.searchBar.searchTextField
        for _ in 0..<3 {
            controller.showSearch(focusSearch: true, animated: false)
            await waitForCondition { field.isFirstResponder && !search.isBeingPresented && search.transitionCoordinator == nil }
            search.isActive = false
            await waitForCondition {
                window.layoutIfNeeded()
                return search.presentingViewController == nil && field.window === window
                    && !controller.panelNavigationController.isNavigationBarHidden
                    && field.bounds.width >= controller.panelNavigationController.view.bounds.width - 48
            }
            let frame = field.convert(field.bounds, to: controller.panelNavigationController.view)
            XCTAssertLessThanOrEqual(frame.minY, 32)
            XCTAssertGreaterThanOrEqual(frame.width, controller.panelNavigationController.view.bounds.width - 48)
            XCTAssertFalse(field.isHidden)
            XCTAssertFalse(search.searchBar.isHidden)
        }
        controller.suspendPanelPresentation()
    }
}
