#if DEBUG && targetEnvironment(simulator)
import FactoryKit
import ParkingFeature
import SwiftUI

extension AppTabBarController {
    func showScreenshot(_ screen: String) {
        switch screen {
        case "home": break
        case "news": selectedViewController = news.rootViewController
        case "events": selectedViewController = events.rootViewController
        case "fuel": dashboard.pushFuelStationListViewController()
        case "rubbish": dashboard.pushRubbishViewController()
        case "parking":
            let list = ParkingAreaList(parkingService: Container.shared.parkingService())
            dashboard.navigationController.pushViewController(UIHostingController(rootView: list), animated: false)
        default: fatalError("Unknown city screenshot: \(screen)")
        }
    }
}
#endif
