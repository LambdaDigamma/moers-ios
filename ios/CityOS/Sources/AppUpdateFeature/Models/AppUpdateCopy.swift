//
//  AppUpdateCopy.swift
//  AppUpdateFeature
//
//  Created by Lennart Fischer on 11.12.26.
//  Copyright © 2026 Lennart Fischer. All rights reserved.
//

import Foundation

public struct AppUpdateCopy: Equatable, Sendable {
    public let bannerTitle: String
    public let bannerMessage: String
    public let updateButtonTitle: String
    public let closeButtonTitle: String
    public let sheetTitle: String
    public let sheetMessage: String
    public let sheetRequiredFooter: String
    public let requiredSheetTitle: String
    public let requiredSheetMessage: String
    public let requiredUpdateButtonTitle: String
    public let releaseNotesTitle: String
    public let releaseNotesMoreButtonTitle: String

    public init(
        bannerTitle: String? = nil,
        bannerMessage: String? = nil,
        updateButtonTitle: String? = nil,
        closeButtonTitle: String? = nil,
        sheetTitle: String? = nil,
        sheetMessage: String? = nil,
        sheetRequiredFooter: String? = nil,
        requiredSheetTitle: String? = nil,
        requiredSheetMessage: String? = nil,
        requiredUpdateButtonTitle: String? = nil,
        releaseNotesTitle: String? = nil,
        releaseNotesMoreButtonTitle: String? = nil
    ) {
        self.bannerTitle = bannerTitle ?? String(localized: "Update available", bundle: .module)
        self.bannerMessage = bannerMessage ?? String(localized: "A newer version is available in the App Store.", bundle: .module)
        self.updateButtonTitle = updateButtonTitle ?? String(localized: "Update now", bundle: .module)
        self.closeButtonTitle = closeButtonTitle ?? String(localized: "Close", bundle: .module)
        self.sheetTitle = sheetTitle ?? String(localized: "Update recommended", bundle: .module)
        self.sheetMessage = sheetMessage ?? String(
            localized: "Install the latest version from the App Store. This version may no longer support all app features.",
            bundle: .module
        )
        self.sheetRequiredFooter = sheetRequiredFooter ?? String(localized: "The app can be used again after the update is installed.", bundle: .module)
        self.requiredSheetTitle = requiredSheetTitle ?? String(localized: "Update required", bundle: .module)
        self.requiredSheetMessage = requiredSheetMessage ?? String(
            localized: "This version is no longer supported. Install the latest version to continue using the app.",
            bundle: .module
        )
        self.requiredUpdateButtonTitle = requiredUpdateButtonTitle ?? String(localized: "Update now", bundle: .module)
        self.releaseNotesTitle = releaseNotesTitle ?? String(
            localized: "What’s New",
            bundle: .module,
            comment: "Heading above the App Store release notes in the update sheet."
        )
        self.releaseNotesMoreButtonTitle = releaseNotesMoreButtonTitle ?? String(
            localized: "More",
            bundle: .module,
            comment: "Button that shows the rest of shortened release notes in the update sheet."
        )
    }
}
