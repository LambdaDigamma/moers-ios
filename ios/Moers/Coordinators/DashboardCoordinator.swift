//
//  DashboardCoordinator.swift
//  Moers
//
//  Created by Lennart Fischer on 12.01.20.
//  Copyright © 2020 Lennart Fischer. All rights reserved.
//

import Core
import UIKit
import AppScaffold
import SwiftUI
import DashboardFeature
import RubbishFeature
import FuelFeature
import EFAUI

public class DashboardCoordinator: Coordinator {
    
    public var navigationController: CoordinatedNavigationController

    public var rootViewController: UIViewController { navigationController }

    public var tabBarItem: UITabBarItem? { rootViewController.tabBarItem }
    
    public init(
        navigationController: CoordinatedNavigationController = CoordinatedNavigationController()
    ) {
        
        self.navigationController = navigationController
        self.navigationController.coordinator = self
        
        let controller = DashboardController(onOpenCurrentTrip: { [weak self] in
            self?.openTrip()
        })
//        let activity = UserActivities.configureDashboardActivity()
//        controller.userActivity = activity
//        controller.navigationItem.rightBarButtonItems = [
//            .init(image: UIImage(systemName: "slider.vertical.3"), style: .plain, target: self, action: #selector(showEditDashboard))
//        ]
//        activity.becomeCurrent()
        
        self.navigationController.setViewControllers([controller], animated: false)
        self.navigationController.menuItem = generateMenuItem()
        
        Styling.applyStyling(navigationController: navigationController, statusBarStyle: .darkContent)
    }
    
    private func generateMenuItem() -> MenuItem {
        
        MenuItem(
            title: AppStrings.Menu.dashboard,
            image: UIImage(systemName: "doc.text.image"),
            accessibilityIdentifier: AccessibilityIdentifiers.Menu.dashboard
        )
        
    }
    
    // MARK: - Navigation
    
    public func pushRubbishViewController() {
        
        let rubbishCollectionViewController = RubbishScheduleController()
        
        navigationController.popToRootViewController(animated: true)
        navigationController.pushViewController(rubbishCollectionViewController, animated: true)
        
    }
    
    public func pushFuelStationListViewController() {
        
        let fuelStationListViewController = FuelStationListViewController()
        
        navigationController.popToRootViewController(animated: true)
        navigationController.pushViewController(fuelStationListViewController, animated: true)
        
    }
    
    public func updateUI() {
        
        NotificationCenter.default.post(name: .updateDashboard, object: nil)
        
    }
    
    @objc private func showEditDashboard() {
        
        let viewController = EditDashboardViewController()
        
        navigationController.pushViewController(viewController, animated: true)
        
    }
    
    private func openTrip() {
        
        let viewController = TripExperienceViewController()
        let navigation = UINavigationController(rootViewController: viewController)
        
        viewController.navigationItem.leftBarButtonItems = [
            .init(systemItem: .close, primaryAction: UIAction(handler: { [weak self] _ in
                self?.navigationController.dismiss(animated: true)
            }))
        ]
        
        viewController.onCancel = { [weak self] in
            self?.navigationController.dismiss(animated: true)
        }
        
        navigationController.present(navigation, animated: true)
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
