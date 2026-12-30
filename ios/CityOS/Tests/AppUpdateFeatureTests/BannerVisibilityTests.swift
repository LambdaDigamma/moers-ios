#if os(iOS) && DEBUG
import AppUpdateFeature
import Testing
import UIKit

@available(iOS 26.0, *)
@MainActor
@Test func bannerReturnsAfterAnUpdateArrivesWhileHidden() async throws {
    let tabs = UITabBarController()
    tabs.loadViewIfNeeded()
    let controller = AppUpdateController(testingMode: .banner, storeURL: .fallback)
    let presenter = AppUpdatePresenter(controller: controller, tabBarController: tabs)
    presenter.isBannerHidden = true
    presenter.start()
    await controller.refresh()
    try #require(controller.banner != nil)
    #expect(tabs.bottomAccessory == nil)
    presenter.isBannerHidden = false
    #expect(tabs.bottomAccessory != nil)
    presenter.isBannerHidden = true
    #expect(tabs.bottomAccessory == nil)
}
#endif
