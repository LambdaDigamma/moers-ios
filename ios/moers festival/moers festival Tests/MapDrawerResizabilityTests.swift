import MapKit
import Core
import FactoryKit
import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class MapDrawerResizabilityTests: XCTestCase {
    func testInitialSidebarKeepsFestivalMapArea() async throws {
        let map = FestivalMapViewController()
        map.traitOverrides.horizontalSizeClass = .regular
        let tabs = UITabBarController()
        tabs.viewControllers = [map]
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 1_000, height: 800)
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        await settle(tabs.view)
        let mapView = try XCTUnwrap(descendants(of: map.view).compactMap { $0 as? MKMapView }.first)
        XCTAssertEqual(mapView.camera.centerCoordinate.latitude, 51.45020, accuracy: 0.001)
        XCTAssertEqual(mapView.camera.centerCoordinate.longitude, 6.62546, accuracy: 0.001)
        XCTAssertGreaterThan(mapView.camera.centerCoordinateDistance, 1_000)
        XCTAssertLessThan(mapView.camera.centerCoordinateDistance, 1_400)
        map.suspendDrawerPresentation()
        await settle(tabs.view)
    }

    func testDrawerAndVenueSurviveCompactRegularRoundTrip() async throws {
        let map = FestivalMapViewController()
        let tabs = UITabBarController()
        tabs.viewControllers = [map, UIViewController()]
        tabs.selectedViewController = map
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 1_000, height: 800))
        map.traitOverrides.horizontalSizeClass = .compact
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        await settle(tabs.view)
        let drawer = try XCTUnwrap(controllers(in: tabs).compactMap { $0 as? NewMapDrawerViewController }.first)
        XCTAssertTrue(isPresented(drawer.navigationController, by: map))
        XCTAssertGreaterThan(drawer.view.bounds.height, 0)
        XCTAssertTrue(tabs.tabBar.isDescendant(of: tabs.view))
        let collection = try XCTUnwrap(descendants(of: drawer.view).compactMap { $0 as? UICollectionView }.first)
        XCTAssertTrue(collection.isHidden)
        let mapView = try XCTUnwrap(descendants(of: map.view).compactMap { $0 as? MKMapView }.first)
        let camera = try XCTUnwrap(mapView.camera.copy() as? MKMapCamera)
        drawer.searchField.text = "Resize fixture"
        drawer.searchField.sendActions(for: .editingChanged)
        let sheet = try XCTUnwrap(drawer.navigationController?.presentationController as? UISheetPresentationController)
        map.drawerDidSelectCategory()
        await settle(tabs.view)
        XCTAssertEqual(sheet.selectedDetentIdentifier, .medium)
        XCTAssertFalse(collection.isHidden)
        sheet.selectedDetentIdentifier = .large
        map.drawerDidSelectCategory()
        XCTAssertEqual(sheet.selectedDetentIdentifier, .large)
        sheet.selectedDetentIdentifier = .medium

        map.traitOverrides.horizontalSizeClass = .regular
        await settle(tabs.view)
        let panel = map.children.compactMap { $0 as? MapPanelContainerController }.first
        if TabSheetPresentationController.supportsDocking {
            // The same sheet stays up and docks, like Apple Maps.
            XCTAssertNil(panel)
            XCTAssertTrue(isPresented(drawer.navigationController, by: map))
            XCTAssertEqual((sheet as? TabSheetPresentationController)?.isDocked, true)
            XCTAssertEqual(sheet.selectedDetentIdentifier, .medium)
        } else {
            XCTAssertTrue(panel?.viewController(for: .primary) === drawer.navigationController)
            XCTAssertEqual(panel?.baseState, .expanded)
        }
        XCTAssertEqual(drawer.searchField.text, "Resize fixture")
        XCTAssertTrue(descendants(of: drawer.view).contains { $0 === collection })
        XCTAssertFalse(collection.isHidden)
        XCTAssertGreaterThan(drawer.view.bounds.height, 300)
        map.drawerDidSelectVenue(FestivalPlaceRowUi(id: -101, name: "Resize fixture", description: "", timeInformation: nil))
        await settle(tabs.view)
        let venue = try XCTUnwrap(controllers(in: tabs).compactMap { $0 as? VenueDetailController }.first)
        let detail = try XCTUnwrap(venue.navigationController)
        XCTAssertFalse(detail.isNavigationBarHidden)

        map.traitOverrides.horizontalSizeClass = .compact
        await settle(tabs.view)
        XCTAssertNil(panel?.parent)
        XCTAssertNotNil(detail.presentingViewController)
        XCTAssertTrue(controllers(in: tabs).contains { $0 === detail })
        XCTAssertTrue(detail.viewControllers.first === venue)
        XCTAssertFalse(detail.isNavigationBarHidden)
        XCTAssertEqual((drawer.navigationController?.presentationController as? UISheetPresentationController)?.selectedDetentIdentifier, .medium)
        XCTAssertEqual(drawer.searchField.text, "Resize fixture")
        let originalCenter = CLLocation(latitude: camera.centerCoordinate.latitude, longitude: camera.centerCoordinate.longitude)
        let restoredCenter = CLLocation(latitude: mapView.camera.centerCoordinate.latitude, longitude: mapView.camera.centerCoordinate.longitude)
        // Native MapKit adjusts its camera for the new usable viewport.
        // Keep the festival area, scale, and heading across that adjustment.
        XCTAssertLessThan(restoredCenter.distance(from: originalCenter), camera.centerCoordinateDistance * 0.05)
        XCTAssertEqual(mapView.camera.centerCoordinateDistance, camera.centerCoordinateDistance, accuracy: camera.centerCoordinateDistance * 0.15)
        XCTAssertEqual(mapView.camera.heading, camera.heading, accuracy: 0.5)
        try await closeVenueAndReturnToRegular(venue, map: map, tabs: tabs, drawer: drawer)
        map.suspendDrawerPresentation()
        await settle(tabs.view)
    }

    func testLeavingMapDuringTransferDoesNotReopenItsSheet() async throws {
        let map = FestivalMapViewController()
        let other = UIViewController()
        let tabs = UITabBarController()
        tabs.viewControllers = [map, other]
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 1_000, height: 800))
        map.traitOverrides.horizontalSizeClass = .compact
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        await settle(tabs.view)
        let drawer = try XCTUnwrap(controllers(in: tabs).compactMap { $0 as? NewMapDrawerViewController }.first)
        map.traitOverrides.horizontalSizeClass = .regular
        map.suspendDrawerPresentation()
        tabs.selectedViewController = other
        map.traitOverrides.horizontalSizeClass = .compact
        await settle(tabs.view)
        XCTAssertNil(drawer.navigationController?.presentingViewController)
        XCTAssertNil(tabs.presentedViewController)
        tabs.selectedViewController = map
        await settle(tabs.view)
        XCTAssertNotNil(drawer.navigationController?.presentingViewController)
        XCTAssertTrue(isPresented(drawer.navigationController, by: map))
        XCTAssertGreaterThan(drawer.view.bounds.height, 0)
        XCTAssertTrue(tabs.tabBar.isDescendant(of: tabs.view))
        map.suspendDrawerPresentation()
        await settle(tabs.view)
    }

    func testImmediateTabReturnQueuesPresentationUntilSuspensionCompletes() async throws {
        let tabs = TabBarController()
        tabs.loadViewIfNeeded()
        let map = tabs.map.mainViewController
        let other = tabs.event.rootViewController
        tabs.selectedViewController = map
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 1_000, height: 800))
        map.traitOverrides.horizontalSizeClass = .compact
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        await settle(tabs.view)
        let drawer = try XCTUnwrap(controllers(in: tabs).compactMap { $0 as? NewMapDrawerViewController }.first)
        if tabs.tabBarController(tabs, shouldSelect: other) {
            tabs.selectedViewController = other
            tabs.tabBarController(tabs, didSelect: other)
        }
        if tabs.tabBarController(tabs, shouldSelect: map) {
            tabs.selectedViewController = map
            tabs.tabBarController(tabs, didSelect: map)
        }
        await settle(tabs.view)
        XCTAssertTrue(tabs.selectedViewController === map)
        XCTAssertTrue(isPresented(drawer.navigationController, by: map))
        let drawers = controllers(in: tabs).compactMap { $0 as? NewMapDrawerViewController }
        XCTAssertEqual(Set(drawers.map { ObjectIdentifier($0) }).count, 1)
        map.suspendDrawerPresentation()
        await settle(tabs.view)
    }

    func testLatestVenueSelectionWaitsForActivePresentation() async throws {
        let map = FestivalMapViewController()
        let tabs = UITabBarController()
        tabs.viewControllers = [map]
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 1_000, height: 800))
        map.traitOverrides.horizontalSizeClass = .compact
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        await settle(tabs.view)
        map.drawerDidSelectVenue(FestivalPlaceRowUi(id: -101, name: "First venue", description: "", timeInformation: nil))
        map.drawerDidSelectVenue(FestivalPlaceRowUi(id: -102, name: "Latest venue", description: "", timeInformation: nil))
        await settle(tabs.view)
        let venues = controllers(in: tabs).compactMap { $0 as? VenueDetailController }
        let venue = try XCTUnwrap(venues.first)
        XCTAssertEqual(Set(venues.map { ObjectIdentifier($0) }).count, 1)
        XCTAssertEqual(venue.placeID, -102)
        map.traitOverrides.horizontalSizeClass = .regular
        await settle(tabs.view)
        if TabSheetPresentationController.supportsDocking {
            XCTAssertNotNil(venue.navigationController?.presentingViewController)
            XCTAssertEqual((venue.navigationController?.presentationController as? TabSheetPresentationController)?.isDocked, true)
        } else {
            let panel = try XCTUnwrap(map.children.compactMap { $0 as? MapPanelContainerController }.first)
            XCTAssertTrue(controllers(in: panel).contains { $0 === venue })
        }
        map.suspendDrawerPresentation()
        await settle(tabs.view)
    }

    private func closeVenueAndReturnToRegular(
        _ venue: VenueDetailController,
        map: FestivalMapViewController,
        tabs: UITabBarController,
        drawer: NewMapDrawerViewController
    ) async throws {
        venue.onClose?()
        map.traitOverrides.horizontalSizeClass = .regular
        await settle(tabs.view)
        if TabSheetPresentationController.supportsDocking {
            XCTAssertNil(venue.navigationController?.presentingViewController)
            XCTAssertTrue(isPresented(drawer.navigationController, by: map))
            XCTAssertEqual((drawer.navigationController?.presentationController as? TabSheetPresentationController)?.isDocked, true)
        } else {
            let panel = try XCTUnwrap(map.children.compactMap { $0 as? MapPanelContainerController }.first)
            XCTAssertTrue((panel.viewController(for: .primary) as? UINavigationController)?.viewControllers.first === drawer)
            XCTAssertTrue(panel.viewController(for: .primary) === drawer.navigationController)
        }
    }

    /// The map presents its sheets from a child it keeps beside the tab bar.
    private func isPresented(_ controller: UIViewController?, by map: FestivalMapViewController) -> Bool {
        controller?.presentingViewController?.parent === map
    }

    private func controllers(in controller: UIViewController) -> [UIViewController] {
        let presented = controller.presentedViewController.map { [$0] + controllers(in: $0) } ?? []
        return [controller] + controller.children.flatMap { controllers(in: $0) } + presented
    }

    private func descendants(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }

    private func settle(_ view: UIView) async {
        for _ in 0..<12 {
            view.setNeedsLayout()
            view.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }
}
