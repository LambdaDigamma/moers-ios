import Core
import MapKit
import UIKit
import WebKit
import XCTest
@testable import MapFeature

extension MapSheetPresentationTests {
    func testPanoramaOffersRecoveryAfterANetworkFailureAndIgnoresCancellation() async throws {
        let viewer = CameraViewController()
        viewer.panoID = 1931
        viewer.loadViewIfNeeded()
        let webView = viewer.webView
        let error = URLError(.notConnectedToInternet)

        webView.stopLoading()
        XCTAssertNotNil(viewer.contentUnavailableConfiguration)
        XCTAssertNil(viewer.navigationItem.leftBarButtonItem)
        viewer.webView(webView, didFailProvisionalNavigation: nil, withError: error)
        let message = try XCTUnwrap(viewer.contentUnavailableConfiguration as? UIContentUnavailableConfiguration)
        XCTAssertEqual(message.text, error.localizedDescription)
        XCTAssertNotNil(viewer.navigationItem.leftBarButtonItem)
        XCTAssertNotNil(viewer.navigationItem.rightBarButtonItem)

        viewer.webView(webView, didFinish: nil)
        XCTAssertNil(viewer.contentUnavailableConfiguration)
        viewer.webView(webView, didFail: nil, withError: URLError(.cancelled))
        XCTAssertNil(viewer.contentUnavailableConfiguration)
    }

    func testPanoramaOpensAboveTheActionCardAndReturnsToTheSameCamera() async throws {
        let map = MapContainerTestController()
        let window = makeWindow(map)
        defer { window.isHidden = true }
        await waitForCondition { map.searchSheet.sheet != nil && !map.panelNavigationController.isBeingPresented }
        let camera = Camera.stub(withID: 1931)
        map.showLocation(camera, animated: false)
        let card = try XCTUnwrap(map.detailSheet.panel)
        await waitForCondition { card.view.window === window && card.transitionCoordinator == nil }
        let detail = try XCTUnwrap(card.topViewController as? DetailViewController)
        let originalTitle = detail.navigationItem.titleView
        let action = try XCTUnwrap(allSubviews(detail.view).compactMap { $0 as? UIButton }.first {
            $0.accessibilityIdentifier == "MapPlaceAction-camera"
        })
        action.sendActions(for: .primaryActionTriggered)
        // UIKit can forward the presentation from the short card to a full-size ancestor.
        var viewer: CameraViewController?
        await waitForCondition {
            viewer = allSubviews(window).compactMap { $0.next as? CameraViewController }.first
            return viewer != nil
        }
        let panorama = try XCTUnwrap(viewer)
        panorama.webView.stopLoading()
        await waitForCondition { panorama.transitionCoordinator == nil }
        window.layoutIfNeeded()
        let screen = try XCTUnwrap(panorama.navigationController?.view)
        let frame = screen.convert(screen.bounds, to: window)
        XCTAssertEqual(frame.minY, window.bounds.minY, accuracy: 1)
        XCTAssertEqual(frame.maxY, window.bounds.maxY, accuracy: 1)
        XCTAssertEqual(frame.width, window.bounds.width, accuracy: 1)
        XCTAssertEqual(panorama.webView.frame, panorama.view.bounds)
        XCTAssertGreaterThan(panorama.webView.bounds.height, window.bounds.height * 0.7)
        XCTAssertEqual(panorama.panoID, camera.id)
        XCTAssertNotNil(panorama.navigationItem.rightBarButtonItem)
        panorama.dismiss(animated: false)
        await waitForCondition { panorama.view.window == nil && card.view.window === window }
        XCTAssertTrue(card.topViewController === detail)
        XCTAssertTrue(detail.navigationItem.titleView === originalTitle)
        if let originalTitle { XCTAssertTrue(originalTitle.window === window) }
        XCTAssertTrue(map.selectedLocation === camera)
        XCTAssertTrue(action.isEnabled)
        map.suspendPanelPresentation()
    }

    func testPlaceTitleUsesTheBarWhenItFitsAndWrapsWhenItCannotFit() async throws {
        let map = MapContainerTestController()
        let window = makeWindow(map)
        defer { window.isHidden = true }
        await waitForCondition { map.searchSheet.sheet != nil && !map.panelNavigationController.isBeingPresented }
        let location = CLLocation(latitude: 51.451, longitude: 6.626)
        let camera = Camera(name: "Kastell", location: location, panoID: 1)
        map.showLocation(camera, animated: false)
        let panel = try XCTUnwrap(map.detailSheet.panel)
        let detail = try XCTUnwrap(panel.topViewController as? DetailViewController)
        await waitForCondition { panel.view.window === window && panel.transitionCoordinator == nil }
        window.layoutIfNeeded()
        let header = try XCTUnwrap(detail.tableView.tableHeaderView as? MapPlaceHeaderView)
        if #available(iOS 27.1, *), panel.traitCollection.verticalBarEdge != .unspecified {
            XCTAssertFalse(header.usesNavigationTitle)
        } else {
            let title = try XCTUnwrap(detail.navigationItem.titleView)
            assertInlineTitle(title, in: panel)
            let labels = allSubviews(title).compactMap { ($0 as? UILabel)?.text }
            XCTAssertEqual(labels, [camera.name, UIProperties.detailSubtitle(for: camera)])
            XCTAssertTrue(header.usesNavigationTitle)
        }

        let name = "Panoramakamera am Haupteingang des Moerser Schlosses im Schlosspark"
        detail.selectedLocation = Camera(name: name, location: location, panoID: 2)
        await waitForCondition {
            window.layoutIfNeeded()
            return detail.navigationItem.titleView == nil && !header.usesNavigationTitle
        }
        let label = try XCTUnwrap(allSubviews(header).compactMap { $0 as? UILabel }.first { $0.text == name })
        XCTAssertGreaterThan(label.bounds.height, label.font.lineHeight * 1.5)
        map.suspendPanelPresentation()
    }

    func testSelectingOneOfTwoPlacesAtTheSameCoordinateRevealsItsOwnMarker() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let map = controller.mapViewController.map
        let location = CLLocation(latitude: 51.451, longitude: 6.626)
        let first = Camera(name: "Moerser Schloss", location: location, panoID: 1)
        let second = Camera(name: "Schlossausstellung", location: location, panoID: 2)
        map.addAnnotations([first, second])
        await waitForCondition { controller.searchSheet.sheet != nil && !controller.panelNavigationController.isBeingPresented }
        controller.showCluster([first, second], at: location.coordinate, animated: false)
        await waitForCondition { controller.clusterSheet.sheet != nil }
        controller.showLocation(second, fromCluster: true, animated: false)
        await waitForCondition {
            guard controller.detailSheet.sheet != nil, let marker = map.view(for: second) else { return false }
            return marker.isSelected && marker.cluster == nil && marker.window === window
        }
        let marker = try XCTUnwrap(map.view(for: second))
        XCTAssertNil(marker.clusteringIdentifier)
        XCTAssertEqual(marker.displayPriority, .required)
        controller.closeOverlay()
        await waitForCondition { controller.detailSheet.presentedPanel == nil }
        XCTAssertFalse(map.selectedAnnotations.contains { $0 === second })
        XCTAssertNotNil(marker.clusteringIdentifier)
        controller.suspendPanelPresentation()
    }

    func testClusterAndDetailAreSeparateSheetsAboveSearch() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let first = Camera.stub(withID: 1)
        let second = Camera.stub(withID: 2)
        controller.mapViewController.map.addAnnotations([first, second])
        controller.showCluster([first, second], animated: false)
        await waitForCondition { controller.clusterSheet.sheet != nil }
        let cluster = try XCTUnwrap(controller.clusterSheet.panel)
        let selection = try XCTUnwrap(cluster.topViewController as? SelectionViewController)
        let list = try XCTUnwrap(selection.view.subviews.compactMap { $0 as? UICollectionView }.first)
        XCTAssertEqual(list.numberOfItems(inSection: 0), 2)
        if #available(iOS 27.1, *), cluster.traitCollection.verticalBarEdge != .unspecified {
            XCTAssertTrue(controller.tabBarController?.isTabBarHidden == true)
            XCTAssertTrue(cluster.presentingViewController === controller.tabBarController)
            await waitForCondition { window.layoutIfNeeded(); return !list.visibleCells.isEmpty }
            let row = try XCTUnwrap(list.visibleCells.first)
            assertVerticalBar(in: cluster.view, beside: row.convert(row.bounds, to: window), count: 1, window: window)
        }
        selection.collectionView(list, didSelectItemAt: IndexPath(item: 0, section: 0))
        await waitForCondition { controller.detailSheet.sheet != nil && controller.detailSheet.panel?.transitionCoordinator == nil }
        let detail = try XCTUnwrap(controller.detailSheet.panel)
        XCTAssertTrue((detail.topViewController as? DetailViewController)?.selectedLocation === first)
        XCTAssertFalse(detail.isModalInPresentation)
        XCTAssertTrue(controller.detailSheet.presentedPanel === detail)
        XCTAssertTrue(detail.presentingViewController !== cluster)
        XCTAssertEqual(detail.viewControllers.count, 1)
        XCTAssertEqual(cluster.viewControllers.count, 1)
        XCTAssertTrue(controller.searchSheet.isCovered)
        XCTAssertTrue(controller.clusterSheet.isCovered)
        XCTAssertFalse(controller.detailSheet.isCovered)
        XCTAssertTrue(controller.panelNavigationController.topViewController === controller.searchViewController)
        controller.closeOverlay()
        await waitForCondition {
            detail.presentingViewController == nil && cluster.view.window === window && cluster.transitionCoordinator == nil
        }
        XCTAssertTrue(controller.clusterSheet.panel === cluster)
        XCTAssertTrue(cluster.topViewController === selection)
        XCTAssertFalse(controller.clusterSheet.isCovered)
        XCTAssertNil(controller.selectedLocation)
        controller.showLocation(second, animated: false)
        await waitForCondition { controller.detailSheet.sheet != nil }
        XCTAssertNil(controller.clusterSheet.panel)
        XCTAssertTrue((controller.detailSheet.panel?.topViewController as? DetailViewController)?.selectedLocation === second)
        controller.suspendPanelPresentation()
    }

    func testDetailLeavesSelectedPinAboveTheSheetAndSuspendsWithSearch() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let camera = Camera(name: "Kastell", location: CLLocation(latitude: 51.451, longitude: 6.626), panoID: 1)
        let map = controller.mapViewController.map
        map.addAnnotation(camera)
        await waitForCondition { controller.searchSheet.sheet != nil && !controller.panelNavigationController.isBeingPresented }
        controller.showLocation(camera, animated: false)
        let panel = try XCTUnwrap(controller.detailSheet.panel)
        await waitForCondition {
            guard panel.view.window === window, !panel.isBeingPresented else { return false }
            let point = map.convert(camera.coordinate, toPointTo: window)
            let sheetTop = panel.view.convert(panel.view.bounds, to: window).minY
            return point.y < sheetTop - 32 && point.y > window.safeAreaInsets.top + 32
        }
        let detail = try XCTUnwrap(panel.topViewController as? DetailViewController)
        if #available(iOS 27.1, *), panel.traitCollection.verticalBarEdge != .unspecified {
            XCTAssertTrue(controller.tabBarController?.isTabBarHidden == true)
            XCTAssertEqual(detail.navigationItem.leadingItemGroups.first?.barButtonItems.first?.accessibilityIdentifier, "MapSheetCloseButton")
            XCTAssertEqual(detail.navigationItem.pinnedTrailingGroup?.barButtonItems.first?.accessibilityIdentifier, "MapPlaceShare")
        } else {
            XCTAssertEqual(detail.navigationItem.leftBarButtonItem?.accessibilityIdentifier, "MapPlaceShare")
            XCTAssertEqual(detail.navigationItem.rightBarButtonItem?.accessibilityIdentifier, "MapSheetCloseButton")
        }
        let sheetFrame = panel.view.convert(panel.view.bounds, to: map)
        XCTAssertLessThanOrEqual(map.layoutMarginsGuide.layoutFrame.maxY, sheetFrame.minY + 1)
        let viewCamera = try XCTUnwrap(allSubviews(detail.view).first { $0.accessibilityIdentifier == "MapPlaceAction-camera" })
        let actionFrame = viewCamera.convert(viewCamera.bounds, to: panel.view)
        XCTAssertTrue(panel.view.bounds.contains(actionFrame))
        XCTAssertLessThan(panel.view.bounds.height, window.bounds.height / 2)
        var suspended = false
        controller.suspendPanelPresentation {
            XCTAssertNil(panel.presentingViewController)
            XCTAssertNil(controller.panelNavigationController.presentingViewController)
            suspended = true
        }
        await waitForCondition { suspended }
        controller.resumePanelPresentation()
        await waitForCondition { controller.detailSheet.sheet != nil && controller.searchSheet.sheet != nil }
        XCTAssertTrue(controller.detailSheet.panel === panel)
        XCTAssertTrue(controller.selectedLocation === camera)
        XCTAssertTrue(controller.searchSheet.isCovered)
        controller.suspendPanelPresentation()
    }

    @available(iOS 27, *)
    func testLandscapeSheetKeepsTheSelectedPlaceAndRouteInView() async throws {
        let controller = MapContainerTestController()
        controller.traitOverrides.verticalSizeClass = .compact
        controller.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 62, bottom: 0, right: 62)
        let window = makeWindow(controller, size: CGSize(width: 874, height: 402))
        defer { window.isHidden = true }
        let entry = Entry(id: 1, name: "Kastell", street: "Kastell", houseNumber: "9",
                          postcode: "47441", place: "Moers", lat: 51.451, lng: 6.626)
        let map = controller.mapViewController.map
        map.addAnnotation(entry)
        await waitForCondition { controller.searchSheet.sheet != nil && !controller.panelNavigationController.isBeingPresented }
        controller.showLocation(entry, animated: false)
        let panel = try XCTUnwrap(controller.detailSheet.panel)
        await waitForCondition {
            window.layoutIfNeeded()
            guard panel.view.window === window, panel.transitionCoordinator == nil else { return false }
            let point = map.convert(entry.coordinate, toPointTo: map)
            let frame = panel.view.convert(panel.view.bounds, to: map)
            return map.safeAreaLayoutGuide.layoutFrame.contains(point) && point.x > frame.maxX + 32
        }
        let route = try XCTUnwrap(allSubviews(panel.view).first { $0.accessibilityIdentifier == "MapRouteButton" })
        let routeFrame = route.convert(route.bounds, to: panel.view)
        XCTAssertTrue(panel.view.bounds.contains(routeFrame))
        let hit = panel.view.hitTest(CGPoint(x: routeFrame.midX, y: routeFrame.midY), with: nil)
        XCTAssertTrue(hit === route || hit?.isDescendant(of: route) == true)
        let sheetFrame = panel.view.convert(panel.view.bounds, to: map)
        XCTAssertGreaterThanOrEqual(map.layoutMarginsGuide.layoutFrame.minX, sheetFrame.maxX - 1)
        XCTAssertEqual(controller.detailSheet.sheet?.preferredPlacement, .leading, "Map size \(map.bounds), sheet \(panel.view.bounds)")
        controller.suspendPanelPresentation()
    }

    func testClosingDetailRestoresSearchAndClearsMapSelection() async throws {
        let controller = MapContainerTestController()
        let window = makeWindow(controller)
        defer { window.isHidden = true }
        let camera = Camera.stub(withID: 1)
        controller.mapViewController.map.addAnnotation(camera)
        controller.showLocation(camera, animated: false)
        await waitForCondition { controller.panelNavigationController.presentingViewController != nil }
        controller.showSearch(animated: false)
        try? await Task.sleep(for: .milliseconds(250))
        XCTAssertTrue(controller.mapViewController.map.selectedAnnotations.isEmpty)
        XCTAssertNil(controller.selectedLocation)
        XCTAssertTrue(controller.panelNavigationController.topViewController === controller.searchViewController)
        let sheet = try XCTUnwrap(controller.panelNavigationController.presentationController as? UISheetPresentationController)
        XCTAssertEqual(sheet.selectedDetentIdentifier, MapSheetPresentationController.compactDetent)
        controller.suspendPanelPresentation()
    }
}
