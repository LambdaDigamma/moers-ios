//
//  ServiceConfiguration.swift
//  moers festival
//
//  Created by Lennart Fischer on 06.05.22.
//  Copyright © 2022 Code for Niederrhein. All rights reserved.
//

import UIKit
import Foundation
import AppScaffold
import ModernNetworking
import Core
import Events
import FactoryKit

class ServiceConfiguration: BootstrappingProcedureStep {

    func execute(with application: UIApplication) {

        Container.shared.locationService.register {
            DefaultLocationService() as LocationService
        }

    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
