import RubbishFeature
import UIKit
import UserNotifications
import XCTest
@testable import Moers

@MainActor
final class RubbishReminderPermissionTests: XCTestCase {
    func testDeniedReminderShowsSettingsAndRestoresWithoutChangingSelection() async throws {
        var status = UNAuthorizationStatus.denied
        let opened = expectation(description: "Open the iOS notification settings")
        let permission = RubbishReminderPermission(
            readStatus: { status },
            request: { XCTFail("Denied or authorized reminders must never prompt") },
            openSettings: { opened.fulfill() }
        )
        let service = StaticRubbishService(remindersEnabled: true, reminderHour: 18, reminderMinute: 2)
        let streets = try await service.loadRubbishCollectionStreets()
        let street = try XCTUnwrap(streets.first)
        service.register(street)
        let manager = OnboardingManager()
        manager.reminderPermission = permission
        let page = try XCTUnwrap(manager.makeRubbishReminderPage(for: service) as? RubbishReminderBulletinItem)
        let originalDescription = page.descriptionText
        let originalAction = page.actionButtonTitle
        _ = page.makeArrangedSubviews()
        page.setUp()
        defer { page.tearDown() }
        await permission.refresh()
        XCTAssertFalse(page.permissionButton.isHidden)
        XCTAssertEqual(page.permissionButton.currentTitle, String(localized: "Open iOS settings"))
        XCTAssertNotEqual(page.descriptionLabel?.text, originalDescription)
        XCTAssertEqual(page.actionButtonTitle, String(localized: "Save time"))
        let deniedTitle = permission.settingsTitle(for: service)
        XCTAssertTrue(deniedTitle.contains("18:02"))
        XCTAssertEqual(Calendar.current.component(.minute, from: page.picker.date), 2)

        let unsavedTime = try XCTUnwrap(Calendar.current.date(bySettingHour: 19, minute: 5, second: 0, of: Date()))
        page.picker.date = unsavedTime
        page.permissionButton.sendActions(for: .touchUpInside)
        await fulfillment(of: [opened], timeout: 2)
        status = .authorized
        await permission.refresh()

        XCTAssertTrue(page.permissionButton.isHidden)
        XCTAssertEqual(page.descriptionLabel?.text, originalDescription)
        XCTAssertEqual(page.actionButtonTitle, originalAction)
        XCTAssertEqual(page.picker.date, unsavedTime)
        XCTAssertNotEqual(permission.settingsTitle(for: service), deniedTitle)
        XCTAssertTrue(permission.settingsTitle(for: service).contains("18:02"))
        XCTAssertTrue(service.remindersEnabled)
        XCTAssertEqual(service.rubbishStreet, street)
        XCTAssertEqual(service.reminderHour, 18)
        XCTAssertEqual(service.reminderMinute, 2)
    }

    func testPermissionRequiresAnExplicitTapAndDenialPreservesDisabledIntent() async throws {
        var status = UNAuthorizationStatus.notDetermined
        var requests = 0
        let permission = RubbishReminderPermission(
            readStatus: { status },
            request: {
                requests += 1
                status = .denied
            },
            openSettings: { XCTFail("Undecided reminders must request in the app first") }
        )
        let service = StaticRubbishService(remindersEnabled: false, reminderHour: 9, reminderMinute: 5)
        let manager = OnboardingManager()
        manager.reminderPermission = permission
        manager.rubbishService = service
        let page = try XCTUnwrap(manager.makeRubbishReminderPage() as? RubbishReminderBulletinItem)
        _ = page.makeArrangedSubviews()
        page.setUp()
        defer { page.tearDown() }
        await permission.refresh()
        XCTAssertFalse(page.permissionButton.isHidden)
        XCTAssertEqual(page.permissionButton.currentTitle, String(localized: "Allow notifications"))
        XCTAssertEqual(requests, 0)
        await permission.handleButtonTap()
        XCTAssertEqual(requests, 1)
        XCTAssertEqual(page.permissionButton.currentTitle, String(localized: "Open iOS settings"))
        XCTAssertEqual(permission.settingsTitle(for: service), String(localized: "Reminder: not activated"))
        status = .authorized
        await permission.refresh()
        XCTAssertEqual(requests, 1)
        XCTAssertFalse(service.remindersEnabled)
        XCTAssertEqual(service.reminderHour, 9)
        XCTAssertEqual(service.reminderMinute, 5)
    }
}
