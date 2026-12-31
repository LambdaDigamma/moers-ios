import Core
import MapKit
import UIKit
import XCTest
@testable import MapFeature

extension MapSheetPresentationTests {
    func testPlaceControlsUseTheContentWidthAndClosingRestoresTabs() async throws {
        let map = MapContainerTestController()
        let window = makeWindow(map)
        defer { window.isHidden = true }
        await waitForCondition { map.searchSheet.sheet != nil && !map.panelNavigationController.isBeingPresented }
        let tabs = try XCTUnwrap(map.tabBarController)
        let entry = Entry(id: 1, name: "Kastell", street: "Kastell", houseNumber: "9",
                          postcode: "47441", place: "Moers", lat: 51.45, lng: 6.63)
        map.showLocation(entry, animated: false)
        let panel = try XCTUnwrap(map.detailSheet.panel)
        await waitForCondition { panel.view.window === window && panel.transitionCoordinator == nil }
        let page = try XCTUnwrap(panel.topViewController as? DetailViewController)
        let sheet = try XCTUnwrap(map.detailSheet.sheet)
        let route = try XCTUnwrap(allSubviews(page.view).first { $0.accessibilityIdentifier == "MapRouteButton" })
        let header = try XCTUnwrap(page.tableView.tableHeaderView as? MapPlaceHeaderView)
        let vertical = hasVerticalBar(panel)
        let actionHeight = route.bounds.height
        if #available(iOS 18, *) { XCTAssertEqual(tabs.isTabBarHidden, vertical) }
        for height in [UISheetPresentationController.Detent.Identifier.medium, .large, .medium] {
            await changeHeight(of: sheet, to: height)
            let inline = !vertical && height == .medium
            await waitForCondition {
                window.layoutIfNeeded()
                return page.tableView.visibleCells.first != nil && header.showsLargeTitle == (height == .large)
                    && header.usesNavigationTitle == inline && (page.navigationItem.titleView?.window === window) == inline
            }
            XCTAssertEqual(route.bounds.height, actionHeight, accuracy: 1, "The title must not stretch the route button")
            let frame = panel.view.convert(panel.view.bounds, to: window)
            let button = route.convert(route.bounds, to: window)
            let row = try XCTUnwrap(page.tableView.visibleCells.first)
            let rowFrame = row.convert(row.bounds, to: window)
            XCTAssertEqual(page.tableView.bounds.width, panel.view.bounds.width, accuracy: 1)
            XCTAssertEqual(button.minX, rowFrame.minX, accuracy: 2)
            XCTAssertEqual(button.maxX, rowFrame.maxX, accuracy: 2)
            XCTAssertGreaterThanOrEqual(frame.maxY, window.bounds.height - 12)
            XCTAssertEqual(frame.midX, window.bounds.midX, accuracy: 1)
            XCTAssertGreaterThanOrEqual(frame.width, window.bounds.width - 24)
            if vertical {
                assertVerticalBar(in: panel.view, beside: button, count: 2, window: window)
                if height == .medium { XCTAssertLessThan(frame.height, window.bounds.height / 2) }
            } else if inline {
                assertInlineTitle(try XCTUnwrap(page.navigationItem.titleView), in: panel)
            }
        }
        map.closeOverlay()
        await waitForCondition { panel.presentingViewController == nil && !map.searchSheet.isCovered }
        if #available(iOS 18, *) { XCTAssertFalse(tabs.isTabBarHidden) }
        XCTAssertTrue(map.panelNavigationController.view.window === window)
        map.suspendPanelPresentation()
    }

    func testStationShowsPriceStatusAndAddressAtMediumHeight() async throws {
        let map = MapContainerTestController()
        let window = makeWindow(map)
        defer { window.isHidden = true }
        await waitForCondition { map.searchSheet.sheet != nil && !map.panelNavigationController.isBeingPresented }
        let station = PetrolStationViewModel.stub(withID: "station")
        station.name = "Aral Tankstelle"
        station.street = "Krefelder Straße"
        station.houseNumber = "10"
        station.postCode = 47441
        station.place = "Moers"
        station.lat = 51.45
        station.lng = 6.63
        station.price = 2.05
        map.showLocation(station, animated: false)
        let panel = try XCTUnwrap(map.detailSheet.panel)
        let page = try XCTUnwrap(panel.topViewController as? DetailViewController)
        await waitForCondition {
            window.layoutIfNeeded()
            return panel.view.window === window && panel.transitionCoordinator == nil && !page.tableView.visibleCells.isEmpty
        }
        let header = try XCTUnwrap(page.tableView.tableHeaderView)
        let facts = try XCTUnwrap(allSubviews(header).first { $0 is MapStationFactsView })
        let mapView = map.mapViewController.map
        let point = mapView.convert(station.coordinate, toPointTo: mapView)
        let area = mapView.layoutMarginsGuide.layoutFrame
        XCTAssertEqual(point.y, area.midY, accuracy: 18, "Pin \(point) in \(area)")
        let price = try XCTUnwrap(station.price?.formatted(.currency(code: "EUR")))
        let values = allSubviews(facts).filter(\.isAccessibilityElement).compactMap(\.accessibilityValue)
        XCTAssertTrue(values.contains(price))
        XCTAssertEqual(values.count, 2)
        let address = try XCTUnwrap(page.tableView.visibleCells.first)
        let content = try XCTUnwrap(address.contentConfiguration as? UIListContentConfiguration)
        XCTAssertEqual(content.text, "Krefelder Straße 10\n47441 Moers")
        let visible = page.tableView.bounds.inset(by: page.tableView.adjustedContentInset)
        let labels = try XCTUnwrap(allSubviews(address).compactMap { $0 as? UILabel }.first { $0.text == content.text })
        XCTAssertLessThanOrEqual(labels.convert(labels.bounds, to: page.tableView).maxY, visible.maxY + 1)
        page.traitOverrides.preferredContentSizeCategory = .accessibilityExtraLarge
        window.layoutIfNeeded()
        let groups = facts.subviews.filter { $0.isAccessibilityElement }
        XCTAssertEqual(groups.count, 2)
        XCTAssertLessThanOrEqual(try XCTUnwrap(groups.first).frame.maxY, try XCTUnwrap(groups.last).frame.minY)
        page.selectedLocation = Camera.stub(withID: 2)
        XCTAssertNil(facts.superview)
        map.suspendPanelPresentation()
    }

    func testCompactPlaceSummaryStaysClearOfTabBar() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let panel = controller.panelNavigationController
        await waitForCondition {
            panel.presentingViewController != nil && !panel.isBeingPresented && panel.transitionCoordinator == nil
        }
        let camera = Camera.stub(withID: 1)
        controller.showLocation(camera, animated: false)
        let detailPanel = try XCTUnwrap(controller.detailSheet.panel)
        await waitForCondition { detailPanel.view.window === window && detailPanel.transitionCoordinator == nil }
        let sheet = try XCTUnwrap(controller.detailSheet.sheet)
        await changeHeight(of: sheet, to: MapSheetPresentationController.compactDetent)
        let detail = try XCTUnwrap(detailPanel.topViewController as? DetailViewController)
        let title = try XCTUnwrap(detail.navigationItem.titleView ?? detail.view)
        let label = try XCTUnwrap(allSubviews(title).compactMap { $0 as? UILabel }.first { $0.text == camera.name })
        let tabBar = try XCTUnwrap(controller.tabBarController?.tabBar)
        await waitForCondition {
            window.layoutIfNeeded()
            let labelFrame = label.convert(label.bounds, to: window)
            let barFrame = tabBar.convert(tabBar.bounds, to: window)
            return !labelFrame.intersects(barFrame) && window.bounds.contains(labelFrame)
        }
        let labelFrame = label.convert(label.bounds, to: window)
        let barFrame = tabBar.convert(tabBar.bounds, to: window)
        XCTAssertFalse(labelFrame.intersects(barFrame))
        let card = detailPanel.view.convert(detailPanel.view.bounds, to: window)
        XCTAssertTrue(card.contains(labelFrame))
        if hasVerticalBar(detailPanel) {
            XCTAssertLessThan(card.maxY - labelFrame.maxY, 42)
            XCTAssertNil(detail.navigationItem.overflowPresentationSource)
            assertVerticalBar(in: detailPanel.view, beside: labelFrame, count: 1, window: window)
            await changeHeight(of: sheet, to: MapSheetPresentationController.actionsDetent)
            await waitForCondition { detail.navigationItem.pinnedTrailingGroup != nil }
            let header = try XCTUnwrap(detail.tableView.tableHeaderView)
            let route = try XCTUnwrap(allSubviews(header).first { $0.accessibilityIdentifier == "MapRouteButton" })
            let view = try XCTUnwrap(allSubviews(header).first { $0.accessibilityIdentifier == "MapPlaceAction-camera" })
            let actions = route.convert(route.bounds, to: window).union(view.convert(view.bounds, to: window))
            assertVerticalBar(in: detailPanel.view, beside: actions, count: 2, window: window)
        }
        controller.suspendPanelPresentation()
    }

    func testVoiceOverCanHideAndShowCameraActionsFromTheHeading() async throws {
        let map = MapContainerTestController()
        let window = makeWindow(map)
        defer { window.isHidden = true }
        await waitForCondition { map.searchSheet.sheet != nil && !map.panelNavigationController.isBeingPresented }
        let camera = Camera.stub(withID: 1)
        map.showLocation(camera, animated: false)
        let panel = try XCTUnwrap(map.detailSheet.panel)
        await waitForCondition { panel.view.window === window && panel.transitionCoordinator == nil }
        let detail = try XCTUnwrap(panel.topViewController as? DetailViewController)
        let header = try XCTUnwrap(detail.tableView.tableHeaderView as? MapPlaceHeaderView)
        let title = detail.navigationItem.titleView ?? header
        let label = try XCTUnwrap(allSubviews(title).compactMap { $0 as? UILabel }.first { $0.text == camera.name })
        let initialHeight = panel.view.bounds.height
        var previousAction: String?
        for expanded in [false, true] {
            let action = try XCTUnwrap(label.accessibilityCustomActions?.first)
            XCTAssertNotEqual(action.name, previousAction)
            previousAction = action.name
            XCTAssertTrue(action.actionHandler?(action) == true)
            await waitForCondition {
                window.layoutIfNeeded()
                let height = panel.view.bounds.height
                return header.showsActions == expanded && (expanded ? abs(height - initialHeight) < 1 : height < initialHeight)
            }
            if #available(iOS 18, *) {
                XCTAssertEqual(label.accessibilityExpandedStatus, expanded ? .expanded : .collapsed)
            }
        }
        map.suspendPanelPresentation()
    }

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
        let bottom = tabFrame.width > tabFrame.height && tabFrame.minY > window.bounds.midY
            ? tabFrame.minY : window.safeAreaLayoutGuide.layoutFrame.maxY
        await waitForCondition {
            window.layoutIfNeeded()
            let frame = button.convert(button.bounds, to: window)
            let usable = panel.view.convert(panel.view.safeAreaLayoutGuide.layoutFrame, to: window)
            let gap = min(usable.maxY, bottom) - frame.maxY
            return frame.height >= 44 && !tabFrame.intersects(frame) && (8...32).contains(gap)
        }
        if #available(iOS 27.1, *), panel.traitCollection.verticalBarEdge != .unspecified {
            let header = try XCTUnwrap((panel.topViewController as? DetailViewController)?.tableView.tableHeaderView)
            let route = try XCTUnwrap(allSubviews(header).first { $0.accessibilityIdentifier == "MapRouteButton" })
            let row = button.convert(button.bounds, to: window).union(route.convert(route.bounds, to: window))
            assertVerticalBar(in: panel.view, beside: row, count: 2, window: window)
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
        let usable = page.view.convert(page.view.safeAreaLayoutGuide.layoutFrame, to: panel.view)
        XCTAssertEqual(search.midX, usable.midX, accuracy: usable.width < panel.view.bounds.width ? 9 : 1)
        XCTAssertEqual(list.frame.minX, page.view.bounds.minX, accuracy: 1)
        XCTAssertEqual(list.frame.maxX, page.view.bounds.maxX, accuracy: 1)
        XCTAssertEqual(row.midX, search.midX, accuracy: 1)
        XCTAssertEqual(row.width, search.width, accuracy: 10)
        XCTAssertGreaterThanOrEqual(row.width, usable.width - 48)
        await changeHeight(of: sheet, to: .large)
        window.layoutIfNeeded()
        let frame = list.convert(list.bounds, to: panel.view)
        XCTAssertEqual(frame.minX, panel.view.bounds.minX, accuracy: 1)
        XCTAssertEqual(frame.maxX, panel.view.bounds.maxX, accuracy: 1)
        XCTAssertEqual(frame.maxY, panel.view.bounds.maxY, accuracy: 1)
        if hasVerticalBar(panel) {
            XCTAssertFalse(list.automaticallyAdjustsScrollIndicatorInsets)
            XCTAssertEqual(list.verticalScrollIndicatorInsets.right, 0)
            XCTAssertEqual(list.verticalScrollIndicatorInsets.left, 0)
            XCTAssertEqual(list.verticalScrollIndicatorInsets.top, list.safeAreaInsets.top, accuracy: 1)
        } else {
            XCTAssertTrue(list.automaticallyAdjustsScrollIndicatorInsets)
        }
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

    func testCompactSearchStaysAboveTheMiniPlayerAndReturnsAfterClosing() async throws {
        guard #available(iOS 26, *) else { throw XCTSkip("Tab accessories require iOS 26.") }
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer {
            controller.suspendPanelPresentation()
            window.isHidden = true
        }
        let tabs = try XCTUnwrap(controller.tabBarController)
        let panel = controller.panelNavigationController
        let field = controller.searchViewController.searchController.searchBar.searchTextField
        await waitForCondition {
            window.layoutIfNeeded()
            return panel.presentingViewController != nil && !panel.isBeingPresented
                && panel.transitionCoordinator == nil && field.window === window && field.bounds.width > 0
        }

        let original = field.convert(field.bounds, to: window)
        let player = UILabel()
        player.text = "NRWision"
        tabs.setBottomAccessory(UITabAccessory(contentView: player), animated: false)
        await waitForCondition {
            window.layoutIfNeeded()
            let frame = player.convert(player.bounds, to: window)
            let search = field.convert(field.bounds, to: window)
            return player.window === window && !frame.isEmpty && search.maxY <= frame.minY
        }
        XCTAssertFalse(field.convert(field.bounds, to: window).intersects(player.convert(player.bounds, to: window)))
        XCTAssertTrue(panel.presentingViewController != nil)

        tabs.setBottomAccessory(nil, animated: false)
        await waitForCondition {
            window.layoutIfNeeded()
            return abs(field.convert(field.bounds, to: window).midY - original.midY) <= 1
        }
        XCTAssertTrue(field.window === window)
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
        XCTAssertGreaterThanOrEqual(searchRowFrame.width, page.view.safeAreaLayoutGuide.layoutFrame.width - 48)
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
        XCTAssertGreaterThanOrEqual(fieldFrame.width, page.view.safeAreaLayoutGuide.layoutFrame.width - 48)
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
                    && field.bounds.width >= page.view.safeAreaLayoutGuide.layoutFrame.width - 48
            }
            let frame = field.convert(field.bounds, to: controller.panelNavigationController.view)
            XCTAssertLessThanOrEqual(frame.minY, 32)
            XCTAssertGreaterThanOrEqual(frame.width, page.view.safeAreaLayoutGuide.layoutFrame.width - 48)
            XCTAssertFalse(field.isHidden)
            XCTAssertFalse(search.searchBar.isHidden)
        }
        controller.suspendPanelPresentation()
    }
}
