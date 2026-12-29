import Core
import AppScaffold
import MapKit
import UIKit
import XCTest
@testable import MapFeature

@MainActor
final class MapSheetPresentationTests: XCTestCase {
    func testMapAutomaticallyShowsPersistentCompactSearch() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        await waitForCondition { controller.panelNavigationController.presentingViewController != nil }
        let panel = controller.panelNavigationController
        let sheet = try XCTUnwrap(panel.presentationController as? UISheetPresentationController)
        XCTAssertTrue(panel.topViewController === controller.searchViewController)
        XCTAssertTrue(controller.mapViewController.view.window === window)
        XCTAssertTrue(panel.isModalInPresentation)
        XCTAssertEqual(sheet.selectedDetentIdentifier, MapSheetPresentationController.compactDetent)
        XCTAssertEqual(sheet.detents.count, 3)
        XCTAssertEqual(sheet.largestUndimmedDetentIdentifier, .large)
        let search = controller.searchViewController.searchController
        await waitForCondition { window.layoutIfNeeded(); return search.searchBar.searchTextField.bounds.width > 0 }
        XCTAssertFalse(panel.isNavigationBarHidden)
        XCTAssertTrue(controller.searchViewController.searchDrawer.collectionView.isHidden)
        let fieldFrame = search.searchBar.searchTextField.convert(search.searchBar.searchTextField.bounds, to: window)
        let panelFrame = panel.view.convert(panel.view.bounds, to: window)
        let tabBar = try XCTUnwrap(controller.tabBarController?.tabBar)
        let tabFrame = tabBar.convert(tabBar.bounds, to: window)
        XCTAssertGreaterThan(fieldFrame.height, 0)
        XCTAssertGreaterThanOrEqual(fieldFrame.width, panelFrame.width - 48)
        XCTAssertTrue(panelFrame.insetBy(dx: 8, dy: 0).contains(fieldFrame), "\(fieldFrame) inside \(panelFrame)")
        assertSearchPlacement(field: fieldFrame, sheet: panelFrame, tabs: tabFrame, in: window)
        controller.suspendPanelPresentation()
    }

    func testFocusedSearchUsesLargeSheet() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        controller.showSearch(focusSearch: true, animated: false)
        await waitForCondition { controller.searchViewController.searchController.searchBar.searchTextField.isFirstResponder }
        let sheet = try XCTUnwrap(controller.panelNavigationController.presentationController as? UISheetPresentationController)
        XCTAssertEqual(sheet.selectedDetentIdentifier, .large)
        XCTAssertTrue(controller.searchViewController.searchController.searchBar.searchTextField.isFirstResponder)
        let search = controller.searchViewController.searchController
        XCTAssertTrue(search.isActive)
        await waitForCondition { !search.isBeingPresented && search.transitionCoordinator == nil }
        window.layoutIfNeeded()
        let panel = try XCTUnwrap(controller.panelNavigationController.view)
        let bar = search.searchBar.convert(search.searchBar.bounds, to: panel)
        XCTAssertGreaterThanOrEqual(bar.minX, 8)
        XCTAssertLessThanOrEqual(bar.maxX, panel.bounds.width - 8, "Include the system Close button in the search bar bounds.")
        controller.searchViewController.view.layoutIfNeeded()
        XCTAssertFalse(controller.searchViewController.searchDrawer.collectionView.isHidden)
        controller.suspendPanelPresentation()
    }

    func testMapTabKeepsItsOwnTitleWhenSearchAndDetailsChange() async throws {
        let coordinator = MapCoordintor()
        let controller = coordinator.mainViewController
        let title = controller.tabBarItem.title
        let item = controller.tabBarItem
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        await waitForCondition { controller.panelNavigationController.presentingViewController != nil }
        XCTAssertFalse(controller.tabBarItem === coordinator.navigationController.tabBarItem)
        controller.showSearch(focusSearch: true, animated: false)
        try? await Task.sleep(for: .milliseconds(350))
        XCTAssertEqual(controller.tabBarItem.title, title)
        XCTAssertTrue(controller.tabBarItem === item)
        XCTAssertFalse(controller.searchViewController.searchDrawer.collectionView.isHidden)
        controller.showLocation(Camera.stub(withID: 1), animated: false)
        controller.showSearch(animated: false)
        XCTAssertEqual(controller.tabBarItem.title, title)
        controller.suspendPanelPresentation()
    }

    func testSearchEditingFromMediumKeepsFocusAfterExpansion() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        await waitForCondition {
            controller.panelNavigationController.presentingViewController != nil
                && !controller.panelNavigationController.isBeingPresented
                && controller.panelNavigationController.transitionCoordinator == nil
        }
        let sheet = try XCTUnwrap(controller.panelNavigationController.presentationController as? UISheetPresentationController)
        sheet.selectedDetentIdentifier = .medium
        controller.searchViewController.focusSearch()
        await waitForCondition { controller.searchViewController.searchController.searchBar.searchTextField.isFirstResponder }
        XCTAssertTrue(controller.searchViewController.searchController.searchBar.searchTextField.isFirstResponder)
        XCTAssertEqual(sheet.selectedDetentIdentifier, .large)
        controller.suspendPanelPresentation()
    }

    func testSuspendingUnloadedMapCompletes() async {
        let controller = MapContainerTestController()
        var completed = false
        controller.suspendPanelPresentation { completed = true }
        XCTAssertTrue(completed)
        XCTAssertFalse(controller.isViewLoaded)
    }

    func testSuspensionAndImmediateReturnKeepSearchState() async {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let panel = controller.panelNavigationController
        await waitForCondition { panel.presentingViewController != nil }
        controller.showSearch(focusSearch: true, animated: false)
        let search = controller.searchViewController.searchController
        await waitForCondition { search.searchBar.searchTextField.isFirstResponder }
        search.searchBar.text = "Moers"
        let token = UISearchToken(icon: nil, text: "Cafe")
        token.representedObject = "Cafe"
        search.searchBar.searchTextField.tokens = [token]
        controller.suspendPanelPresentation()
        controller.resumePanelPresentation()
        await waitForCondition { panel.presentingViewController != nil }
        XCTAssertTrue(controller.panelNavigationController === panel)
        XCTAssertEqual(search.searchBar.text, "Moers")
        XCTAssertEqual(search.searchBar.searchTextField.tokens.first?.representedObject as? String, "Cafe")
        XCTAssertTrue(panel.topViewController === controller.searchViewController)
        controller.suspendPanelPresentation()
    }

    func testWidthChangeKeepsDetailSheetAndSearchState() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller, size: CGSize(width: 1000, height: 700))
        defer { window.isHidden = true }
        controller.searchViewController.searchController.searchBar.text = "Moers"
        let camera = Camera.stub(withID: 1)
        controller.mapViewController.map.addAnnotation(camera)
        controller.showLocation(camera, animated: false)
        await waitForCondition { controller.panelNavigationController.presentingViewController != nil }
        controller.traitOverrides.horizontalSizeClass = .regular
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        await waitForCondition { controller.showsRegularMap }
        if #available(iOS 27, *) {
            await waitForCondition { controller.searchSheet.sheet?.preferredPlacement == .leading }
        } else {
            XCTAssertTrue(controller.viewController(for: .primary) === controller.panelNavigationController)
            XCTAssertNil(controller.panelNavigationController.presentingViewController)
        }
        let mapNavigation = try XCTUnwrap(controller.viewController(for: .secondary) as? UINavigationController)
        XCTAssertTrue(mapNavigation.topViewController === controller.mapViewController)
        XCTAssertTrue(mapNavigation.isNavigationBarHidden)
        await waitForCondition { controller.detailSheet.sheet != nil }
        XCTAssertTrue((controller.detailSheet.panel?.topViewController as? DetailViewController)?.selectedLocation === camera)
        controller.traitOverrides.horizontalSizeClass = .compact
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        await waitForCondition { !controller.showsRegularMap && controller.panelNavigationController.presentingViewController != nil }
        XCTAssertTrue(controller.mapViewController.view.window === window)
        await waitForCondition { controller.detailSheet.sheet != nil }
        XCTAssertEqual(controller.panelNavigationController.viewControllers.count, 1)
        XCTAssertTrue((controller.detailSheet.panel?.topViewController as? DetailViewController)?.selectedLocation === camera)
        XCTAssertEqual(controller.searchViewController.searchController.searchBar.text, "Moers")
        controller.suspendPanelPresentation()
    }

    func testPlaceCardReplacesLocationContentAndAvailableActions() async throws {
        let controller = DetailViewController()
        let entry = Entry(id: 1, name: "Cafe", street: "Street", houseNumber: "1", postcode: "47441", place: "Moers", lat: 51.45, lng: 6.63)
        entry.phone = "+49 2841 123"
        entry.url = "example.org"
        entry.monday = "09:00–18:00"
        controller.selectedLocation = entry
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 600)
        controller.view.layoutIfNeeded()
        let header = try XCTUnwrap(controller.tableView.tableHeaderView as? MapPlaceHeaderView)
        XCTAssertTrue(allSubviews(header).contains { $0.accessibilityIdentifier == "MapPlaceAction-call" })
        XCTAssertTrue(allSubviews(header).contains { $0.accessibilityIdentifier == "MapPlaceAction-website" })
        XCTAssertGreaterThan(controller.tableView.numberOfSections, 1)
        controller.selectedLocation = Camera.stub(withID: 2)
        controller.view.layoutIfNeeded()
        XCTAssertEqual(controller.tableView.numberOfSections, 0)
        XCTAssertFalse(allSubviews(header).contains { $0.accessibilityIdentifier == "MapPlaceAction-call" })
        XCTAssertTrue(allSubviews(header).contains { $0.accessibilityIdentifier == "MapPlaceAction-camera" })
    }

    func testCompactPlaceCardKeepsSummaryAndRestoresActionsWhenExpanded() async throws {
        let controller = DetailViewController()
        controller.selectedLocation = Camera.stub(withID: 1)
        controller.loadViewIfNeeded()
        let header = try XCTUnwrap(controller.tableView.tableHeaderView as? MapPlaceHeaderView)
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 100)
        controller.view.layoutIfNeeded()
        XCTAssertFalse(header.showsActions)
        XCTAssertFalse(controller.tableView.isScrollEnabled)
        controller.view.frame.size.height = 600
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        XCTAssertTrue(header.showsActions)
        XCTAssertTrue(controller.tableView.isScrollEnabled)
        XCTAssertGreaterThan(header.bounds.height, 100)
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
        sheet.animateChanges { sheet.selectedDetentIdentifier = MapSheetPresentationController.compactDetent }
        // Check the compact layout after UIKit's detent animation, rather than the preceding medium layout.
        try? await Task.sleep(for: .milliseconds(700))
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
        XCTAssertTrue(detailPanel.view.convert(detailPanel.view.bounds, to: window).contains(labelFrame))
        controller.suspendPanelPresentation()
    }

    func testRegularWidthPlaceSheetDoesNotAddTopInsetToMap() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller, size: CGSize(width: 1000, height: 700))
        defer { window.isHidden = true }
        controller.traitOverrides.horizontalSizeClass = .regular
        await waitForCondition { controller.showsRegularMap }
        window.layoutIfNeeded()
        let map = controller.mapViewController.map
        let initialTop = map.convert(map.bounds, to: controller.view).minY
        controller.showLocation(Camera.stub(withID: 1), animated: false)
        for _ in 0..<6 {
            window.setNeedsLayout()
            window.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertEqual(map.convert(map.bounds, to: controller.view).minY, initialTop, accuracy: 1)
        controller.suspendPanelPresentation()
    }

    func testRegularWidthSearchLeavesMapVisibleAndKeepsFieldInsidePanel() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller, size: CGSize(width: 1210, height: 834), horizontalSizeClass: .regular)
        defer { window.isHidden = true }
        await waitForCondition { controller.showsRegularMap }
        for _ in 0..<6 {
            window.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
        let panel = controller.panelNavigationController
        let map = controller.mapViewController.map
        if #available(iOS 27, *) {
            await waitForCondition { controller.searchSheet.sheet != nil && panel.transitionCoordinator == nil }
            let sheet = try XCTUnwrap(controller.searchSheet.sheet)
            XCTAssertEqual(sheet.preferredPlacement, .leading)
            XCTAssertEqual(map.bounds.width, controller.view.bounds.width, accuracy: 1)
        } else {
            let secondary = try XCTUnwrap(controller.viewController(for: .secondary))
            XCTAssertTrue(controller.viewController(for: .primary) === panel)
            XCTAssertEqual(panel.view.safeAreaInsets.top, secondary.view.safeAreaInsets.top, accuracy: 1)
        }
        controller.showSearch(focusSearch: true, animated: false)
        let search = controller.searchViewController.searchController
        let field = search.searchBar.searchTextField
        await waitForCondition { field.isFirstResponder && search.transitionCoordinator == nil && panel.transitionCoordinator == nil }
        search.searchBar.text = "Aral"
        window.layoutIfNeeded()
        let frame = field.convert(field.bounds, to: panel.view)
        XCTAssertTrue(panel.view.bounds.contains(frame), "Search field \(frame) outside \(panel.view.bounds)")
        XCTAssertGreaterThan(frame.width, panel.view.bounds.width / 2)
        controller.suspendPanelPresentation()
    }

    func testDetailWithLocationCanReleaseOutsideSwiftTask() async {
        weak var releasedController: DetailViewController?
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                autoreleasepool {
                    var controller: DetailViewController? = DetailViewController()
                    controller?.selectedLocation = Camera.stub(withID: 1)
                    controller?.loadViewIfNeeded()
                    releasedController = controller
                    controller = nil
                }
                continuation.resume()
            }
        }
        try? await Task.sleep(for: .milliseconds(200))
        XCTAssertNil(releasedController)
    }

}

extension MapSheetPresentationTests {
    func testClosingSearchResultSheetRetainsCriteriaAndRestoresSearchField() async throws {
        let controller = MapContainerTestController()
        controller.overrideUserInterfaceStyle = .light
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        controller.showSearch(focusSearch: true, animated: false)
        let search = controller.searchViewController.searchController
        await waitForCondition { search.searchBar.searchTextField.isFirstResponder }
        let entry = Entry(id: 1, name: "Cafe One", street: "Street", houseNumber: "1", postcode: "47441", place: "Moers", lat: 51.45, lng: 6.63)
        entry.tags = ["Cafe"]
        controller.addLocation(entry)
        let token = UISearchToken(icon: nil, text: "Cafe")
        token.representedObject = "Cafe"
        search.searchBar.searchTextField.tokens = [token]
        search.searchBar.text = "Cafe"
        let list = controller.searchViewController.searchDrawer.collectionView
        controller.searchViewController.collectionView(list, didSelectItemAt: IndexPath(item: 0, section: list.numberOfSections - 1))
        let panel = controller.panelNavigationController
        await waitForCondition { controller.detailSheet.sheet != nil && controller.detailSheet.panel?.transitionCoordinator == nil }
        XCTAssertFalse(search.searchBar.searchTextField.isFirstResponder)
        XCTAssertTrue(panel.topViewController === controller.searchViewController)
        let detail = try XCTUnwrap(controller.detailSheet.panel)
        XCTAssertTrue((detail.topViewController as? DetailViewController)?.selectedLocation === entry)
        XCTAssertEqual(detail.viewControllers.count, 1)
        XCTAssertNotNil(detail.topViewController?.navigationItem.rightBarButtonItem)
        controller.closeOverlay()
        await waitForCondition { detail.presentingViewController == nil && !list.isHidden }
        XCTAssertFalse(controller.searchSheet.isCovered)
        window.layoutIfNeeded()
        XCTAssertTrue(panel.topViewController === controller.searchViewController)
        XCTAssertFalse(panel.isNavigationBarHidden)
        XCTAssertTrue(search.searchBar.searchTextField.window === window)
        XCTAssertEqual(search.searchBar.text, "Cafe")
        XCTAssertEqual(search.searchBar.searchTextField.tokens.first?.representedObject as? String, "Cafe")
        XCTAssertEqual(list.numberOfItems(inSection: list.numberOfSections - 1), 1)
        controller.searchViewController.focusSearch()
        await waitForCondition { search.searchBar.searchTextField.isFirstResponder }
        window.layoutIfNeeded()
        let label = try XCTUnwrap(allSubviews(list).compactMap { $0 as? UILabel }.first { $0.text == entry.name })
        XCTAssertEqual(label.textColor.resolvedColor(with: label.traitCollection),
                       UIColor.label.resolvedColor(with: controller.searchViewController.traitCollection))
        controller.overrideUserInterfaceStyle = .dark
        await waitForCondition {
            window.layoutIfNeeded()
            let label = self.allSubviews(list).compactMap { $0 as? UILabel }.first { $0.text == entry.name }
            return label?.textColor.resolvedColor(with: label?.traitCollection ?? controller.traitCollection)
                == UIColor.label.resolvedColor(with: controller.searchViewController.traitCollection)
        }
        controller.suspendPanelPresentation()
    }

    func testCancelSearchClearsTextAndCategoryFilters() async {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        controller.showSearch(focusSearch: true, animated: false)
        let search = controller.searchViewController.searchController
        await waitForCondition {
            search.searchBar.searchTextField.isFirstResponder && !search.isBeingPresented && search.transitionCoordinator == nil
        }
        controller.searchViewController.didReceiveCameras([Camera.stub(withID: 1)])
        search.searchBar.text = "Missing"
        let token = UISearchToken(icon: nil, text: "Cafe")
        token.representedObject = "Cafe"
        search.searchBar.searchTextField.tokens = [token]
        search.isActive = false
        await waitForCondition { search.presentingViewController == nil }
        XCTAssertEqual(search.searchBar.text, "")
        XCTAssertTrue(search.searchBar.searchTextField.tokens.isEmpty)
        let list = controller.searchViewController.searchDrawer.collectionView
        XCTAssertEqual(list.numberOfItems(inSection: list.numberOfSections - 1), 1)
        XCTAssertNil(list.backgroundView)
        controller.suspendPanelPresentation()
    }

    func testActiveSearchSurvivesAChangeOfWidth() async {
        let controller = MapContainerTestController()
        let window = makeWindow(controller, size: CGSize(width: 1000, height: 700))
        defer { window.isHidden = true }
        controller.showSearch(focusSearch: true, animated: false)
        let search = controller.searchViewController.searchController
        await waitForCondition { search.searchBar.searchTextField.isFirstResponder }
        search.searchBar.text = "Moers"
        controller.traitOverrides.horizontalSizeClass = .regular
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        await waitForCondition { controller.showsRegularMap }
        XCTAssertEqual(search.searchBar.text, "Moers")
        await waitForCondition {
            window.layoutIfNeeded()
            return search.searchBar.searchTextField.window === window
                && search.searchBar.searchTextField.bounds.width > 0
        }
        XCTAssertFalse(controller.searchViewController.searchDrawer.collectionView.isHidden)
        controller.traitOverrides.horizontalSizeClass = .compact
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        await waitForCondition { controller.panelNavigationController.presentingViewController != nil }
        XCTAssertEqual(search.searchBar.text, "Moers")
        controller.suspendPanelPresentation()
    }

    func testSearchListFitsSmallWindowAndAsymmetricSafeArea() async {
        let controller = SearchDrawerViewController()
        let navigation = UINavigationController(rootViewController: controller)
        let window = makeWindow(navigation, size: CGSize(width: 600, height: 320))
        defer { window.isHidden = true }
        navigation.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 70, bottom: 0, right: 10)
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        let search = controller.searchController.searchBar
        await waitForCondition { window.layoutIfNeeded(); return search.bounds.width > 0 }
        let fieldFrame = search.searchTextField.convert(search.searchTextField.bounds, to: navigation.view)
        let navigationSafeFrame = navigation.view.safeAreaLayoutGuide.layoutFrame
        XCTAssertGreaterThanOrEqual(fieldFrame.minX, navigationSafeFrame.minX)
        XCTAssertLessThanOrEqual(fieldFrame.maxX, navigationSafeFrame.maxX)
        let safeFrame = controller.view.safeAreaLayoutGuide.layoutFrame
        let list = controller.searchDrawer.collectionView
        XCTAssertGreaterThanOrEqual(list.frame.minY + list.adjustedContentInset.top, safeFrame.minY)
        XCTAssertGreaterThan(controller.searchDrawer.collectionView.bounds.height, 0)
        XCTAssertEqual(list.frame.maxY, controller.view.bounds.maxY, accuracy: 1)
        XCTAssertGreaterThanOrEqual(list.adjustedContentInset.bottom, controller.view.safeAreaInsets.bottom)
    }

    func testSearchShowsLoadedLocationsBeforeDistanceUpdates() async {
        let controller = SearchDrawerViewController()
        controller.loadViewIfNeeded()
        controller.didReceiveCameras([Camera.stub(withID: 1), Camera.stub(withID: 2)])
        let list = controller.searchDrawer.collectionView
        XCTAssertEqual(list.numberOfItems(inSection: list.numberOfSections - 1), 2)
    }

    func testMapSearchRanksExactNamesBeforeSubstringsAndUsesTypoFallback() async throws {
        let page = SearchDrawerViewController()
        let window = makeWindow(UINavigationController(rootViewController: page))
        defer { window.isHidden = true }
        let center = CLLocation(latitude: 51.451, longitude: 6.626)
        page.didReceiveCameras([
            Camera(name: "Haagstr-Kastell-Klosterstr", location: center, panoID: 1),
            Camera(name: "Tankstelle Duisburg", location: center, panoID: 2),
            Camera(name: "Kastell", location: center, panoID: 3)
        ])
        let list = page.searchDrawer.collectionView
        let search = page.searchController.searchBar
        let entry = Entry(id: 5, name: "Aral", street: "A", houseNumber: "1", postcode: "47441", place: "Moers", lat: 51.45, lng: 6.63)
        entry.tags = ["Tankstelle"]
        page.didReceiveEntries([entry])
        search.text = "kastell"
        window.layoutIfNeeded()
        XCTAssertEqual(list.numberOfItems(inSection: 0), 0)
        XCTAssertEqual(list.numberOfItems(inSection: 1), 2)
        let first = try XCTUnwrap(list.cellForItem(at: IndexPath(item: 0, section: 1)))
        XCTAssertEqual((first.contentConfiguration as? UIListContentConfiguration)?.text, "Kastell")
        search.text = "Kastelx"
        window.layoutIfNeeded()
        // The typo also matches the longer street name. The fuel station must stay out of both lists.
        XCTAssertEqual(list.numberOfItems(inSection: 1), 2)
        let suggestion = try XCTUnwrap(list.cellForItem(at: IndexPath(item: 0, section: 1)))
        XCTAssertEqual((suggestion.contentConfiguration as? UIListContentConfiguration)?.text, "Kastell")
    }

    func testSearchTokensCombineWithTextAndCanBeRemoved() async {
        let controller = SearchDrawerViewController()
        controller.loadViewIfNeeded()
        let first = Entry(id: 1, name: "Cafe One", street: "Street", houseNumber: "1", postcode: "47441", place: "Moers", lat: 51.45, lng: 6.63)
        first.tags = ["Cafe"]
        let second = Entry(id: 2, name: "Cafe Two", street: "Street", houseNumber: "2", postcode: "47441", place: "Moers", lat: 51.45, lng: 6.63)
        second.tags = ["Bakery"]
        controller.didReceiveEntries([first, second])
        let bar = controller.searchController.searchBar
        let token = UISearchToken(icon: nil, text: "Cafe")
        token.representedObject = "Cafe"
        bar.searchTextField.tokens = [token]
        bar.text = "Cafe"
        let list = controller.searchDrawer.collectionView
        XCTAssertEqual(list.numberOfItems(inSection: list.numberOfSections - 1), 1)
        bar.searchTextField.tokens = []
        XCTAssertEqual(list.numberOfItems(inSection: list.numberOfSections - 1), 2)
        bar.text = "zzzzzz"
        XCTAssertEqual(list.numberOfItems(inSection: list.numberOfSections - 1), 0)
        XCTAssertNotNil(list.backgroundView as? UIContentUnavailableView)
    }
}
