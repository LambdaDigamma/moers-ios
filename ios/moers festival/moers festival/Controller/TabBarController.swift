//
//  TabBarViewController.swift
//  moers festival
//
//  Created by Lennart Fischer on 28.01.18.
//  Copyright © 2018 CodeForNiederrhein. All rights reserved.
//

import Core
import UIKit
import BLTNBoard
import CoreSpotlight
import UserNotifications
import CoreLocation
import Waxwing
import WhatsNewKit
import ModernNetworking
import AppScaffold
import WebKit
import SafariServices
import Combine
import Events
import SwiftUI
import AppUpdateFeature
import FactoryKit

public class TabBarController: UITabBarController, UITabBarControllerDelegate {

    let news: NewsCoordinator
    let live: LiveCoordinator
    let userSchedule: UserScheduleCoordinator
    let map: MapCoordinator
    let event: EventCoordinator
    let other: OtherCoordinator
    
    private let isMapEnabled = true
    private var cancellalbes = Set<AnyCancellable>()
    private lazy var appUpdatePresenter = makeAppUpdatePresenter()
    private var pendingTabSelection: UIViewController?
    private var isSuspendingMapForTabSelection = false
    private let launchInterceptor: LaunchInterceptor?
    private var didRunLaunchInterception = false
    
    public var events: [Event] = []
    
    init(launchInterceptor: LaunchInterceptor? = nil) {
        
        self.news = NewsCoordinator()
        self.live = LiveCoordinator()
        self.userSchedule = UserScheduleCoordinator()
        self.event = EventCoordinator()
        self.map = MapCoordinator(eventCoordinator: event)
        self.other = OtherCoordinator()
        self.launchInterceptor = launchInterceptor
        
        super.init(nibName: nil, bundle: nil)
        
        self.setupNotificationCenter()
        
    }
    
    private func makeAppUpdatePresenter() -> AppUpdatePresenter {
        let presenter = AppUpdatePresenter(controller: Self.makeAppUpdateController(), tabBarController: self)
        presenter.suspendCompetingPresentation = { [weak self] completion in
            self?.map.mainViewController.suspendDrawerPresentation(completion: completion)
        }
        presenter.resumeCompetingPresentation = { [weak self] in
            self?.resumeMapDrawerIfSelected()
        }
        return presenter
    }

    private static func makeAppUpdateController() -> AppUpdateController {
        let storeURL = URL(string: "itms-apps://itunes.apple.com/app/id1341448683")!

        #if DEBUG
        if let mode = AppUpdateTestingMode(launchArguments: CommandLine.arguments) {
            return AppUpdateController(testingMode: mode, storeURL: storeURL)
        }
        #endif

        return AppUpdateController(
            statusFetcher: AppStoreUpdateStatusFetcher(lookup: .appID("1341448683")),
            remoteConfigurationLoader: APIAppUpdateConfigurationLoader(api: Container.shared.festivalAPI()),
            fallbackStoreURL: storeURL
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - UIViewController Lifecycle
    
    public override func viewDidLoad() {
        super.viewDidLoad()

        self.delegate = self
        self.configureDisplayMode()
        
        self.viewControllers = [
            news.rootViewController,
//            live.navigationController,
            map.rootViewController,
            userSchedule.rootViewController,
//            tour.navigationController,
            event.rootViewController,
            other.rootViewController
        ]
        
        self.setupTheming()
        if !Self.isRunningTests && !isSnapshotting() {
            appUpdatePresenter.start()
        }
        self.removeAllPendingNotifications()
//        self.testingNotifications()
        
        self.selectedIndex = 3
        
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        guard !didRunLaunchInterception else { return }
        didRunLaunchInterception = true

        launchInterceptor?.onAppear()
    }
    
    // MARK: - Public Methods
    
    public func handle(_ launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        if let item = launchOptions?[.shortcutItem] as? UIApplicationShortcutItem {
            handle(shortcutItem: item)
        }
    }
    
    public func handle(shortcutItem: UIApplicationShortcutItem) {
        
        if shortcutItem.type == AppShortcuts.favorites {
            
            selectedViewController = userSchedule.rootViewController
            userSchedule.showOverview()
            
        } else if shortcutItem.type == AppShortcuts.events {
            
            selectedViewController = event.rootViewController
            
        } else if shortcutItem.type == AppShortcuts.news {
            
            selectedViewController = news.rootViewController
            
        } else {
            fatalError("Unknown shortcut item type: \(shortcutItem.type).")
        }
        
    }
    
    public func handle(userActivity: NSUserActivity) {
        
        if userActivity.activityType == CSSearchableItemActionType {
            
            if let userInfo = userActivity.userInfo {
                
                guard let activityIdentifier = userInfo[CSSearchableItemActivityIdentifier] as? String else { return }
                
                if let identifier = activityIdentifier.components(separatedBy: ".").last, let id = Int(identifier) {
                    
                    self.selectedViewController = event.rootViewController
                    self.event.showDetail(for: id)
                    
                }
                
            }
            
        } else if userActivity.activityType == "de.okfn.niederrhein.moers-festival.openNextEvents" {
            
            self.selectedViewController = event.rootViewController
            
        } else if userActivity.activityType == "de.okfn.niederrhein.moers-festival.openFavouriteEvents" {
            
            self.selectedViewController = userSchedule.rootViewController
            self.userSchedule.showOverview()
            
        } else if userActivity.activityType == "de.okfn.niederrhein.moers-festival.openEvent", let parameters = userActivity.userInfo as? [String: Int] {
            
            self.selectedViewController = event.rootViewController
            
            if let id = parameters["id"] {
                
                self.event.showDetail(for: id)
                
            }
            
        }
        
        if let webUrl = userActivity.webpageURL {
            showWebpage(url: webUrl)
        }
        
    }

    public func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        if isSuspendingMapForTabSelection {
            pendingTabSelection = viewController
            return false
        }
        if selectedViewController === map.rootViewController, viewController !== map.rootViewController {
            pendingTabSelection = viewController
            isSuspendingMapForTabSelection = true
            map.mainViewController.suspendDrawerPresentation { [weak self] in
                guard let self else { return }
                let selection = self.pendingTabSelection
                self.pendingTabSelection = nil
                self.isSuspendingMapForTabSelection = false
                if let selection {
                    self.selectedViewController = selection
                    self.tabBarController(self, didSelect: selection)
                }
            }
            return false
        }
        if viewController === map.rootViewController {
            resumeMapDrawerIfSelected()
        }
        return true
    }

    public func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        if viewController === map.rootViewController {
            resumeMapDrawerIfSelected()
        }
    }
    
    // MARK: - Private Methods -

    private func configureDisplayMode() {
        // The idiom selects iPad tab chrome. Content sizes use bounds and size classes.
        guard #available(iOS 18.0, *), traitCollection.userInterfaceIdiom == .pad else {
            return
        }

        self.mode = .tabBar
    }
    
    private func setupTheming() {
        
        let viewControllers = [
            self.news.navigationController,
            self.live.navigationController,
            self.userSchedule.navigationController,
            self.event.navigationController,
            self.other.navigationController
        ]
        
        for nav in viewControllers {
            
            if #available(iOS 26.0, *) {
                
            } else {
                
                let barButtonAppearance = UIBarButtonItemAppearance(style: .plain)
                barButtonAppearance.normal.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.label]
                
                let barAppearance = UINavigationBarAppearance()
                barAppearance.configureWithDefaultBackground()
                barAppearance.backgroundColor = UIColor.systemBackground
                barAppearance.buttonAppearance = barButtonAppearance
                barAppearance.backButtonAppearance = barButtonAppearance
                barAppearance.doneButtonAppearance = barButtonAppearance
                
                nav.navigationBar.tintColor = UIColor.label
                nav.navigationBar.compactAppearance = barAppearance
                nav.navigationBar.standardAppearance = barAppearance
                nav.navigationBar.scrollEdgeAppearance = barAppearance
                nav.navigationBar.barTintColor = UIColor.label
                nav.navigationBar.prefersLargeTitles = true
                nav.navigationBar.barStyle = .black
                nav.navigationBar.isTranslucent = true
                nav.navigationBar.largeTitleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.label]
                nav.navigationBar.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.label]
                
                UINavigationBar.appearance().standardAppearance = barAppearance
                UINavigationBar.appearance().compactAppearance = barAppearance
                
            }
            
        }
        
        if #available(iOS 26.0, *) {
            
            self.tabBar.tintColor = AppColors.navigationAccent
            
        } else {
            
            self.tabBar.barTintColor = UIColor.systemBackground
            self.tabBar.tintColor = AppColors.navigationAccent
            self.tabBar.barStyle = .black
            self.tabBar.isTranslucent = true
            
            self.tabBar.barStyle = .black
            
            let barAppearance = UIBarAppearance()
            barAppearance.configureWithDefaultBackground()
            barAppearance.backgroundColor = UIColor.systemBackground
            
            self.tabBar.standardAppearance = UITabBarAppearance(barAppearance: barAppearance)
            
            self.tabBar.scrollEdgeAppearance = UITabBarAppearance(barAppearance: barAppearance)
            
        }
        
    }
    
    private func setupNotificationCenter() {
        
        NotificationCenter.default.publisher(for: .DidReceiveRemoteConfig)
            .sink { (notification: Notification) in
                
                if self.isMapEnabled {
                    
//                    let isMapEnabled = ConfigManager.shared.isMapEnabled
//                    let numberOfVCs = self.viewControllers?.count ?? 0
//
//                    if numberOfVCs == 4 && !isMapEnabled {
//                        self.viewControllers?.remove(at: 1)
//                    } else if numberOfVCs == 3 && isMapEnabled {
//                        self.viewControllers?.insert(self.map.navigationController, at: 1)
//                    }
                    
                }
                
            }
            .store(in: &cancellalbes)
        
    }

    private func resumeMapDrawerIfSelected() {
        guard !appUpdatePresenter.isForcedSheetActive,
              !isSuspendingMapForTabSelection else { return }
        if selectedViewController === map.rootViewController {
            map.mainViewController.resumeDrawerPresentation()
        }
    }
    
    private func testingNotifications() {
        
        let center = CLLocationCoordinate2D(latitude: 51.4397, longitude: 6.6183)
        let regionEntry = CLCircularRegion(center: center, radius: 175.0, identifier: "Festival-Village-Entry")
        regionEntry.notifyOnEntry = true
        regionEntry.notifyOnExit = false
        
        let regionExit = CLCircularRegion(center: center, radius: 220.0, identifier: "Festival-Village-Exit")
        regionExit.notifyOnEntry = false
        regionExit.notifyOnExit = true
        
        let triggerEntry = UNLocationNotificationTrigger(region: regionEntry, repeats: true)
        let triggerExit = UNLocationNotificationTrigger(region: regionExit, repeats: true)
        
        let contentEntry = UNMutableNotificationContent()
        contentEntry.badge = nil
        contentEntry.title = String(localized: "Welcome to the festival village!")
        contentEntry.body = String(localized: "The moers festival app helps you to easily find your way around the program. You can also put together your own program in the app and get lots of other important information.")
        contentEntry.subtitle = String(localized: "Nice to see you!")
        
        let contentExit = UNMutableNotificationContent()
        contentExit.badge = nil
        contentExit.body = String(localized: "Thanks for coming. We hope you had fun!")
        contentExit.title = String(localized: "See you later!")
        
        let exitRequest = UNNotificationRequest(identifier: "festival-village-exit", content: contentExit, trigger: triggerExit)
        let entryRequest = UNNotificationRequest(identifier: "festival-village-entry", content: contentEntry, trigger: triggerEntry)
        
        UNUserNotificationCenter.current().add(entryRequest) { (error) in
            
            if let error = error {
                print(error.localizedDescription)
            } else {
                print("Successfully scheduled.")
            }
        }
            
        
        UNUserNotificationCenter.current().add(exitRequest) { (error) in
            
            if let error = error {
                print(error.localizedDescription)
            } else {
                print("Successfully scheduled.")
            
            }
            UNUserNotificationCenter.current().getPendingNotificationRequests(completionHandler: { (requests) in
                print("\(requests.count) Pending Notification Requests")
            })
            
        }
        
    }
    
    private func removeAllPendingNotifications() {
        
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        
    }
    
    internal func showWebpage(url: URL) {
        other.showPage(url: url)
    }

}

extension TabBarController {

    /// Unit tests build the tab bar without a network, so they request update prompts themselves.
    private static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    func updateForcedUpdateSheet(_ presentation: AppUpdatePresentation?) {
        appUpdatePresenter.updateForcedSheet(presentation)
    }

}
