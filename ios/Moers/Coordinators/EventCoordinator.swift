//
//  EventCoordinator.swift
//  Moers
//
//  Created by Lennart Fischer on 14.01.20.
//  Copyright © 2020 Lennart Fischer. All rights reserved.
//

import Core
import UIKit
import AppScaffold
import Events
import FactoryKit

class EventCoordinator: Coordinator {
    
    @LazyInjected(\.eventService) var eventService
    
    var navigationController: CoordinatedNavigationController

    var rootViewController: UIViewController { navigationController }

    var tabBarItem: UITabBarItem? { rootViewController.tabBarItem }

    let eventViewController: EventsViewController
    
    init(
        navigationController: CoordinatedNavigationController = CoordinatedNavigationController()
    ) {
        
        self.navigationController = navigationController
        #if DEBUG && targetEnvironment(simulator)
        let eventViewController = EventsViewController(now: { CityScreenshotFixture.current?.now ?? Date() })
        #else
        let eventViewController = EventsViewController()
        #endif
        self.eventViewController = eventViewController
        eventViewController.coordinator = self
        
        self.navigationController.coordinator = self
        navigationController.navigationBar.prefersLargeTitles = true
        self.navigationController.viewControllers = [eventViewController]
        self.navigationController.menuItem = generateMenuItem()
    }
    
    private func generateMenuItem() -> MenuItem {

        MenuItem(
            title: AppStrings.Menu.events,
            image: UIImage(systemName: "calendar"),
            accessibilityIdentifier: AccessibilityIdentifiers.Menu.events
        )
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

// Protocol to make both versions compatible with the coordinator
protocol TabBarItemProvider {
    var tabBarItem: UITabBarItem! { get set }
}

protocol CoordinatorAssignable {
    var coordinator: EventCoordinator? { get set }
}
