import UIKit
import XCTest
@testable import EFAUI

@MainActor
final class TripConfigurationViewControllerLifetimeTests: XCTestCase {
    func testUnusedPlannerIsReleased() async {
        weak var releasedController: TripConfigurationViewController?
        autoreleasepool {
            var controller: TripConfigurationViewController? = TripConfigurationViewController()
            releasedController = controller
            controller = nil
        }
        XCTAssertNil(releasedController)
    }

    func testLoadingThePlannerDoesNotRetainItThroughCellOrLayoutClosures() async {
        weak var released: TripConfigurationViewController?
        autoreleasepool {
            let model = TripSearchViewModel(transitService: RecordingTransitService())
            let controller = TripConfigurationViewController(viewModel: model)
            controller.loadViewIfNeeded()
            controller.view.layoutIfNeeded()
            released = controller
        }
        await Task.yield()
        XCTAssertNil(released)
    }

    func testSynchronousReleasePreservesTaskLocalScope() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                TripPlannerTaskLocal.$marker.withValue(17) {
                    weak var releasedController: TripConfigurationViewController?
                    autoreleasepool {
                        var controller: TripConfigurationViewController? = TripConfigurationViewController()
                        releasedController = controller
                        controller = nil
                    }
                    XCTAssertNil(releasedController)
                    XCTAssertEqual(TripPlannerTaskLocal.marker, 17)
                }
                XCTAssertEqual(TripPlannerTaskLocal.marker, 0)
                continuation.resume()
            }
        }
    }
}
