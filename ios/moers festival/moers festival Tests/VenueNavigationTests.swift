import UIKit
import XCTest
@testable import moers_festival

@MainActor
final class VenueNavigationTests: XCTestCase {
    func testVenueEventAndItsPlaceUseTheVisibleNavigationStack() async throws {
        let coordinator = SharedCoordinator()
        let source = UIViewController()
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = source
        window.isHidden = false
        defer { window.isHidden = true }

        coordinator.showEventDetail(eventID: -101, from: source)
        try await Task.sleep(for: .milliseconds(350))
        let navigation = try XCTUnwrap(source.presentedViewController as? UINavigationController)
        XCTAssertTrue(navigation.viewControllers.first is ModernEventDetailViewController)
        XCTAssertTrue(coordinator.activeNavigationController === navigation)

        coordinator.pushPlaceDetail(placeID: -102)
        try await Task.sleep(for: .milliseconds(350))
        let venue = try XCTUnwrap(navigation.topViewController as? VenueDetailController)
        XCTAssertEqual(venue.placeID, -102)
        XCTAssertNil(coordinator.navigationController.presentedViewController)
        navigation.dismiss(animated: false)
    }
}
