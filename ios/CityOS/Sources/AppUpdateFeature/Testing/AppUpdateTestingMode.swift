//
//  AppUpdateTestingMode.swift
//
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

#if DEBUG
public enum AppUpdateTestingMode: String, CaseIterable, Sendable {
    case banner
    case forcedSheet
    case forcedSheetRequired

    public static let launchArgumentName = "-AppUpdateTestingMode"

    public init?(launchArguments arguments: [String] = CommandLine.arguments) {
        if let argument = arguments.first(where: { $0.hasPrefix("\(Self.launchArgumentName)=") }) {
            let value = String(argument.dropFirst(Self.launchArgumentName.count + 1))
            self.init(rawValue: value)
            return
        }

        guard
            let flagIndex = arguments.firstIndex(of: Self.launchArgumentName),
            arguments.indices.contains(arguments.index(after: flagIndex))
        else {
            return nil
        }

        self.init(rawValue: arguments[arguments.index(after: flagIndex)])
    }
}
#endif
