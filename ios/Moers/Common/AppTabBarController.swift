//
//  AppTabBarController.swift
//  Moers
//
//  Created by Lennart Fischer on 15.04.18.
//  Copyright © 2018 Lennart Fischer. All rights reserved.
//

import Core
import AppScaffold
import AppUpdateFeature
import PlaybackKit
import UIKit
import BLTNBoard
import Events
import CoreLocation
import Combine
import FactoryKit
import RubbishFeature
import MapFeature
import FuelFeature

@MainActor
public class AppTabBarController: AppScaffold.TabBarController {

    @LazyInjected(\.rubbishService) var rubbishService
    @LazyInjected(\.petrolService) var petrolService
    @LazyInjected(\.locationManager) var locationManager
    
    var firstLaunch: FirstLaunch

    private var isSnapshotting: Bool {
        LaunchArgumentsHandler.isSnapshotting()
    }
    
    let dashboard: DashboardCoordinator
    let news: NewsCoordinator
    let map: MapCoordintor
    let events: EventCoordinator
    let other: OtherCoordinator
    
    private var userInterfaceStyleRegistration: UITraitChangeRegistration?
    private var rubbishRefresh: Task<Void, Never>?
    private var lastRubbishRefresh: Date?
    private var isSuspendingMapForTabSelection = false
    private weak var pendingTabSelection: UIViewController?
    private lazy var appUpdatePresenter = makeAppUpdatePresenter()
    private lazy var radioBar = RadioPlayerBar(presenter: self)
    private var showsRadioBar = false
    
    public var internalTabs: [any AppScaffold.TabRepresentable] {
        [dashboard, news, map, events, other]
    }
    
    init(firstLaunch: FirstLaunch) {
        
        self.firstLaunch = firstLaunch

        #if DEBUG && targetEnvironment(simulator)
        CityScreenshotFixture.current?.registerServices()
        #endif
        
        self.dashboard = DashboardCoordinator()
        self.news = NewsCoordinator()
        self.map = MapCoordintor()
        self.events = EventCoordinator()
        self.other = OtherCoordinator()
        
        super.init(nibName: nil, bundle: nil)

        map.mainViewController.onLocationDetail = CityMapIntents.configureDetail
        map.mainViewController.onEntriesLoaded = { entries in
            let places = CityPlaceQuery.update(entries)
            if #available(iOS 18, *) { CitySpotlight.publish(places) }
        }

        if #available(iOS 18.0, *) {
            mode = .tabBar
        }

        if isSnapshotting {
            setupMocked()
        }
        
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - UIViewController Lifecycle -
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        
        self.loadCurrentLocation()
        
        self.viewControllers = internalTabs.map(\.rootViewController)
        delegate = self
        
        self.tabBar.accessibilityIdentifier = AccessibilityIdentifiers.tabBar
        
        self.applyTheming()
        self.registerForTraitChanges()

        radioBar.onVisibilityChange = { [weak self] in self?.updateTabAccessory() }
        updateTabAccessory()
        if !LaunchArgumentsHandler.usesStaticServices {
            appUpdatePresenter.start()
            for name in [UIApplication.didBecomeActiveNotification, UIApplication.significantTimeChangeNotification] {
                NotificationCenter.default.addObserver(self, selector: #selector(loadRubbishData), name: name, object: nil)
            }
        }
        
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        applyTheming()
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        #if DEBUG && targetEnvironment(simulator)
        if isSnapshotting, let screen = UserDefaults.standard.string(forKey: "CityCapture") {
            showScreenshot(screen)
        }
        #endif

        self.firstLaunch = FirstLaunch(
            userDefaults: .appGroup,
            key: Constants.firstLaunch
        )

        if (firstLaunch.isFirstLaunch || !onboardingManager.userDidCompleteSetup) && !isSnapshotting {
            showBulletin()
        } else if !LaunchArgumentsHandler.usesStaticServices {
            loadRubbishData()
        }

    }
    
    public override var selectedIndex: Int {
        didSet { updateTabAccessory() }
    }

    public override var selectedViewController: UIViewController? {
        didSet { updateTabAccessory() }
    }

    private func updateTabAccessory() {
        let onMap = selectedViewController === map.rootViewController
        let showPlayer = radioBar.hasTrack
        if showPlayer { appUpdatePresenter.isBannerHidden = true }
        if showPlayer != showsRadioBar {
            showsRadioBar = showPlayer
            if #available(iOS 26, *) {
                setBottomAccessory(showPlayer ? UITabAccessory(contentView: radioBar) : nil, animated: true)
            } else if showPlayer {
                radioBar.translatesAutoresizingMaskIntoConstraints = false
                view.addSubview(radioBar)
                NSLayoutConstraint.activate([
                    radioBar.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 12),
                    radioBar.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
                    radioBar.bottomAnchor.constraint(equalTo: tabBar.topAnchor, constant: -8),
                    radioBar.heightAnchor.constraint(equalToConstant: 54)
                ])
                additionalSafeAreaInsets.bottom = 70
            } else {
                radioBar.removeFromSuperview()
                additionalSafeAreaInsets.bottom = 0
            }
        }
        if !showPlayer { appUpdatePresenter.isBannerHidden = onMap }
    }

    // MARK: - App Update -

    private func makeAppUpdatePresenter() -> AppUpdatePresenter {
        let presenter = AppUpdatePresenter(controller: Self.makeAppUpdateController(), tabBarController: self)
        presenter.suspendCompetingPresentation = { [weak self] completion in
            self?.map.mainViewController.suspendPanelPresentation(completion: completion)
        }
        presenter.resumeCompetingPresentation = { [weak self] in
            guard let self, selectedViewController === map.rootViewController,
                  !isSuspendingMapForTabSelection else { return }
            map.mainViewController.resumePanelPresentation()
        }
        return presenter
    }

    private static func makeAppUpdateController() -> AppUpdateController {
        let storeURL = URL(string: "itms-apps://itunes.apple.com/app/id\(Constants.appStoreID)")!

        #if DEBUG
        if let mode = AppUpdateTestingMode(launchArguments: CommandLine.arguments) {
            return AppUpdateController(testingMode: mode, storeURL: storeURL)
        }
        #endif

        return AppUpdateController(
            statusFetcher: AppStoreUpdateStatusFetcher(lookup: .appID(Constants.appStoreID)),
            remoteConfigurationLoader: NoForcedAppUpdateConfigurationLoader(),
            fallbackStoreURL: storeURL
        )
    }

    func updateForcedUpdateSheet(_ presentation: AppUpdatePresentation?) {
        appUpdatePresenter.updateForcedSheet(presentation)
    }

    // MARK: - UI -

    public func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        if isSuspendingMapForTabSelection {
            pendingTabSelection = viewController
            return false
        }
        guard selectedViewController === map.rootViewController,
              viewController !== map.rootViewController else { return true }
        let mapController = map.mainViewController
        pendingTabSelection = viewController
        isSuspendingMapForTabSelection = true
        mapController.suspendPanelPresentation { [weak self] in
            guard let self else { return }
            let selection = pendingTabSelection
            pendingTabSelection = nil
            isSuspendingMapForTabSelection = false
            if let selection {
                selectedViewController = selection
                if selection === map.rootViewController { mapController.resumePanelPresentation() }
            }
        }
        return false
    }

    public func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        updateTabAccessory()
        if viewController === map.rootViewController {
            map.mainViewController.resumePanelPresentation()
        }
    }
    
    private func registerForTraitChanges() {
        userInterfaceStyleRegistration = registerForTraitChanges([UITraitUserInterfaceStyle.self]) {
            (controller: Self, previousTraitCollection: UITraitCollection) in
            
            if controller.traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
                controller.applyTheming()
            }
        }
    }
    
    private func applyTheming() {
        let theme = ApplicationTheme.current
        
        self.view.backgroundColor = theme.backgroundColor
        self.bulletinManager.backgroundColor = theme.backgroundColor
        self.bulletinManager.hidesHomeIndicator = false
        self.bulletinManager.edgeSpacing = .compact
        self.rubbishMigrationManager.backgroundColor = theme.backgroundColor
        self.rubbishMigrationManager.hidesHomeIndicator = false
        self.rubbishMigrationManager.edgeSpacing = .compact
        self.tabBar.tintColor = theme.accentColor
        self.tabBar.barTintColor = UIColor.systemBackground
        
        let barAppearance = UIBarAppearance()
        barAppearance.configureWithDefaultBackground()
        barAppearance.backgroundColor = UIColor.systemBackground
        
        self.tabBar.standardAppearance = UITabBarAppearance(barAppearance: barAppearance)
        self.tabBar.scrollEdgeAppearance = UITabBarAppearance(barAppearance: barAppearance)
        
//        let appearance = UINavigationBarAppearance()
//        
//        appearance.configureWithDefaultBackground()
//        appearance.backgroundColor = theme.navigationBarColor
//        
//        appearance.titleTextAttributes = [.foregroundColor: theme.accentColor]
//        appearance.largeTitleTextAttributes = [.foregroundColor: theme.accentColor]
//        
//        guard let controller = self.viewControllers?[2] as? UINavigationController else {
//            return
//        }
//        
//        controller.navigationBar.scrollEdgeAppearance = appearance
        
    }
    
    // MARK: - Onboarding -

    lazy var onboardingManager: OnboardingManager = {
        return OnboardingManager()
    }()

    lazy var bulletinManager: BLTNItemManager = {
        let onboarding = onboardingManager.makeOnboarding()
        return BLTNItemManager(rootItem: onboarding)
    }()

    lazy var rubbishMigrationManager: BLTNItemManager = {
        let page = makeRubbishMigrationPage()
        return BLTNItemManager(rootItem: page)
    }()

    // MARK: - Actions -

    public func updateDashboard() {
        dashboard.updateUI()
    }

    @objc func setupDidComplete() {

        AnalyticsManager.shared.logCompletedOnboarding()

        self.onboardingManager.userDidCompleteSetup = true
        self.updateDashboard()

    }

    private func showBulletin() {

        NotificationCenter.default.addObserver(self, selector: #selector(setupDidComplete), name: .SetupDidComplete, object: nil)

        bulletinManager.backgroundViewStyle = .dimmed
        bulletinManager.statusBarAppearance = .hidden
        bulletinManager.showBulletin(above: self)

    }

    func registerRubbishMigrationStreet(_ street: RubbishCollectionStreet) {
        rubbishService.register(street)
        rubbishService.isEnabled = true
        rubbishService.refreshRemindersIfEnabled()
    }

    private func makeRubbishMigrationPage() -> BLTNPageItem {

        let page = onboardingManager.makeRubbishStreetPage()
        page.descriptionText = String(localized: "Select your street again to see the current waste collection dates.")

        page.actionHandler = { [weak self] item in

            guard let item = item as? RubbishStreetPickerItem, let street = item.selectedStreet else { return }

            self?.registerRubbishMigrationStreet(street)

            item.manager?.dismissBulletin(animated: true)

            self?.updateDashboard()

        }

        page.alternativeHandler = { [weak self] item in

            // “Not now” leaves the saved address and reminder time available for a later retry.
            item.manager?.dismissBulletin(animated: true)

            self?.updateDashboard()

        }

        return page

    }

    // MARK: - Data Handling -
    
    private func loadCurrentLocation() {
        
        locationManager.authorizationStatus.sink { [weak self] (authorizationStatus: CLAuthorizationStatus) in
            if authorizationStatus == .authorizedWhenInUse {
                self?.locationManager.requestCurrentLocation()
            }
        }
        .store(in: &cancellables)
        
    }
    
    @objc private func loadRubbishData() {
        let calendar = RubbishPickupItem.collectionCalendar
        let today = calendar.startOfDay(for: Date())
        guard viewIfLoaded?.window != nil, rubbishRefresh == nil,
              !firstLaunch.isFirstLaunch, onboardingManager.userDidCompleteSetup,
              rubbishService.isEnabled, let saved = rubbishService.rubbishStreet else { return }
        if lastRubbishRefresh == today {
            rubbishService.refreshRemindersIfEnabled()
            return
        }

        rubbishRefresh = Task { [weak self, rubbishService] in
            defer { self?.rubbishRefresh = nil }
            do {
                let streets = try await rubbishService.loadRubbishCollectionStreets()
                guard let self, !Task.isCancelled, !streets.isEmpty, rubbishService.isEnabled,
                      rubbishService.rubbishStreet == saved else { return }

                if let current = saved.currentMatch(in: streets) {
                    if current != saved {
                        rubbishService.register(current)
                        updateDashboard()
                    }
                    rubbishService.refreshRemindersIfEnabled()
                } else {
                    rubbishService.invalidateRubbishReminderNotifications()
                    guard presentedViewController == nil, !rubbishMigrationManager.isShowingBulletin else { return }
                    rubbishMigrationManager.backgroundViewStyle = .dimmed
                    rubbishMigrationManager.statusBarAppearance = .hidden
                    rubbishMigrationManager.showBulletin(above: self)
                }
                lastRubbishRefresh = today
            } catch {
                guard !Task.isCancelled, rubbishService.isEnabled, rubbishService.rubbishStreet == saved else { return }
                _ = rubbishService.restoreCachedReminders()
                print("Error loading rubbish collection streets: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Helper -
    
    private func setupMocked() {
        
        UserManager.shared.register(User(type: .citizen, id: nil, name: nil, description: nil))
        petrolService.petrolType = .diesel
        
    }
    
    public override var preferredStatusBarStyle: UIStatusBarStyle {
        return .default
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

/// The city backend has no forced-update switch yet, so updates are only ever offered.
private nonisolated struct NoForcedAppUpdateConfigurationLoader: RemoteAppUpdateConfigurationLoading {
    func fetchConfiguration() async throws -> RemoteAppUpdateConfiguration {
        .disabled
    }
}
