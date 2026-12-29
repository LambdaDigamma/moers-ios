//
//  RubbishReminderBulletinItem.swift
//  Moers
//
//  Created by Lennart Fischer on 22.04.18.
//  Copyright © 2018 Lennart Fischer. All rights reserved.
//

import Combine
import UIKit
import BLTNBoard
import UserNotifications

class RubbishReminderBulletinItem: BLTNPageItem {
    
    let picker = UIDatePicker()
    let permissionButton = UIButton(type: .system)
    private let permission: RubbishReminderPermission
    private var permissionObservation: AnyCancellable?
    private var initialDescription: String?
    private var initialActionTitle: String?

    init(title: String, hour: Int, minute: Int, permission: RubbishReminderPermission) {
        self.permission = permission
        super.init(title: title)

        let date = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date())
        
        picker.datePickerMode = .time
        picker.date = date ?? Date()
        picker.locale = Locale.current
        picker.backgroundColor = UIColor.systemBackground
        picker.preferredDatePickerStyle = .wheels
        picker.tintColor = UIColor.systemYellow
        picker.translatesAutoresizingMaskIntoConstraints = false
        picker.heightAnchor.constraint(equalToConstant: 120).isActive = true

        var permissionStyle = UIButton.Configuration.plain()
        permissionStyle.contentInsets = .init(top: 14, leading: 0, bottom: 14, trailing: 0)
        permissionButton.configuration = permissionStyle
        permissionButton.isHidden = true
        permissionButton.titleLabel?.numberOfLines = 0
        permissionButton.addAction(UIAction { [weak self] _ in
            Task { await self?.permission.handleButtonTap() }
        }, for: .touchUpInside)
        
        self.appearance.actionButtonColor = UIColor.systemYellow
        
    }
    
    override func setUp() {
        super.setUp()
        initialDescription = descriptionText
        initialActionTitle = actionButtonTitle
        permissionObservation = permission.observe { [weak self] status in
            self?.showPermission(status)
        }
    }

    override func tearDown() {
        permissionObservation = nil
        showPermission(nil)
        super.tearDown()
    }

    private func showPermission(_ status: UNAuthorizationStatus?) {
        permissionButton.isHidden = false
        actionButtonTitle = String(localized: "Save time")
        switch status {
        case .denied:
            descriptionText = String(localized: "Notifications are off in iOS. You can still save the reminder time.")
            permissionButton.setTitle(String(localized: "Open iOS settings"), for: .normal)
        case .notDetermined:
            descriptionText = String(localized: "Allow notifications to receive waste collection reminders.")
            permissionButton.setTitle(String(localized: "Allow notifications"), for: .normal)
        default:
            permissionButton.isHidden = true
            descriptionText = initialDescription
            actionButtonTitle = initialActionTitle
        }
    }

    override func makeViewsUnderDescription(with interfaceBuilder: BLTNInterfaceBuilder) -> [UIView]? {
        [permissionButton, picker]
    }
    
}
