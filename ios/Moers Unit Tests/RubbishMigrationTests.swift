import AppScaffold
import BLTNBoard
import Core
import RubbishFeature
import UIKit
import XCTest
@testable import Moers

@MainActor
final class RubbishMigrationTests: XCTestCase {
    func testSharedReminderPickerOpensAtTheSavedTimeAndDefaultsMissingValues() async throws {
        for (hour, minute, expectedHour, expectedMinute) in [
            (Int?(18), Int?(2), 18, 2),
            (Int?(9), nil, 9, 0),
            (nil, nil, 20, 0)
        ] {
            let manager = OnboardingManager()
            manager.rubbishService = StaticRubbishService(
                remindersEnabled: true, reminderHour: hour, reminderMinute: minute
            )
            let page = try XCTUnwrap(manager.makeRubbishReminderPage() as? RubbishReminderBulletinItem)
            XCTAssertEqual(Calendar.current.component(.hour, from: page.picker.date), expectedHour)
            XCTAssertEqual(Calendar.current.component(.minute, from: page.picker.date), expectedMinute)
        }
    }

    func testUnavailableStreetsAllowRetryWithoutAcceptingAnInvalidSelection() async throws {
        let service = RubbishPickerService()
        var old = street(id: 1057, range: "Jan 56")
        old.street = "Asberger Straße"
        service.rubbishStreet = old
        let (page, picker) = try makePicker(service)
        let button = try XCTUnwrap(page.actionButton)
        defer { page.tearDown() }
        var selections: [Int] = []
        page.actionHandler = { item in
            if let street = (item as? RubbishStreetPickerItem)?.selectedStreet { selections.append(street.id) }
        }

        service.loaded = expectation(description: "Empty register")
        page.setUp()
        XCTAssertFalse(button.isEnabled)
        XCTAssertNil(page.selectedStreet)
        page.actionButtonTapped(sender: button)
        await fulfillment(of: [service.loaded!], timeout: 2)
        XCTAssertTrue(button.isEnabled)
        XCTAssertNil(page.selectedStreet)

        service.loaded = expectation(description: "Offline retry")
        service.result = .failure(URLError(.notConnectedToInternet))
        button.sendActions(for: .touchUpInside)
        await fulfillment(of: [service.loaded!], timeout: 2)
        XCTAssertTrue(button.isEnabled)
        XCTAssertNil(page.selectedStreet)
        XCTAssertEqual(service.rubbishStreet, old)

        var corrected = old
        corrected.streetAddition = "1-56"
        service.loaded = expectation(description: "Current register")
        service.result = .success([corrected])
        button.sendActions(for: .touchUpInside)
        await fulfillment(of: [service.loaded!], timeout: 2)
        XCTAssertFalse(button.isEnabled)
        XCTAssertNil(page.selectedStreet)
        XCTAssertTrue(selections.isEmpty)
        picker.selectRow(1, animated: false)
        XCTAssertEqual(page.selectedStreet, corrected)
        XCTAssertTrue(button.isEnabled)
        button.sendActions(for: .touchUpInside)
        XCTAssertEqual(selections, [1057])
    }

    func testRheinbergerStrasseRequiresExplicitChoiceOfTheNewRange() async throws {
        let service = RubbishPickerService()
        service.rubbishStreet = street(id: 763, range: "103-367,104-310")
        let adjacent = street(id: 762, range: "1-101,2-104")
        let changed = street(id: 1054, range: "103-367,106-310")
        service.result = .success([adjacent, changed])
        service.loaded = expectation(description: "Both current ranges")
        let (page, picker) = try makePicker(service)
        let button = try XCTUnwrap(page.actionButton)
        defer { page.tearDown() }
        page.setUp()
        await fulfillment(of: [service.loaded!], timeout: 2)
        XCTAssertNil(page.selectedStreet)
        XCTAssertFalse(button.isEnabled)
        XCTAssertTrue(page.pickerView(picker, titleForRow: 1, index: 1).contains("2-104"))
        picker.selectRow(1, animated: false)
        XCTAssertEqual(page.selectedStreet?.id, 762)
        picker.selectRow(2, animated: false)
        XCTAssertEqual(page.selectedStreet?.id, 1054)
        picker.selectRow(0, animated: false)
        XCTAssertNil(page.selectedStreet)
        XCTAssertFalse(button.isEnabled)
    }

    private func street(id: Int, range: String) -> RubbishCollectionStreet {
        RubbishCollectionStreet(
            id: id, street: "Rheinberger Straße", streetAddition: range, residualWaste: 8,
            organicWaste: 4, paperWaste: 12, yellowBag: 6, greenWaste: 4, sweeperDay: "", year: 2027
        )
    }

    private func makePicker(_ service: RubbishPickerService) throws -> (RubbishStreetPickerItem, PickerView) {
        let page = RubbishStreetPickerItem(
            title: "Pick-up Schedule", rubbishService: service,
            locationService: StaticLocationService(authorizationStatus: .denied),
            geocodingService: StaticGeocodingService()
        )
        page.descriptionText = "Select your street again to see the current waste collection dates."
        page.actionButtonTitle = "Continue"
        let picker = try XCTUnwrap(page.makeArrangedSubviews().compactMap { $0 as? PickerView }.first)
        return (page, picker)
    }

    func testMigrationRetainsTheReminderMinuteAndUsesDefaults() async throws {
        for (hour, minute, expectedHour, expectedMinute) in [
            (Int?(18), Int?(37), 18, 37),
            (Int?(18), nil, 18, 0),
            (nil, nil, 20, 0)
        ] {
            let service = StaticRubbishService(isEnabled: false, remindersEnabled: true, reminderHour: hour, reminderMinute: minute)
            let controller = AppTabBarController(firstLaunch: FirstLaunch(getWasLaunchedBefore: { true }, setWasLaunchedBefore: { _ in }))
            controller.rubbishService = service
            let streets = try await service.loadRubbishCollectionStreets()
            let street = try XCTUnwrap(streets.first)
            controller.registerRubbishMigrationStreet(street)
            XCTAssertEqual(service.rubbishStreet, street)
            XCTAssertTrue(service.isEnabled)
            XCTAssertEqual(service.reminderHour, expectedHour)
            XCTAssertEqual(service.reminderMinute, expectedMinute)
        }
    }

    func testMigrationDoesNotEnableDisabledReminders() async throws {
        let service = StaticRubbishService(isEnabled: false, remindersEnabled: false)
        let controller = AppTabBarController(firstLaunch: FirstLaunch(getWasLaunchedBefore: { true }, setWasLaunchedBefore: { _ in }))
        controller.rubbishService = service
        let streets = try await service.loadRubbishCollectionStreets()
        let street = try XCTUnwrap(streets.first)
        controller.registerRubbishMigrationStreet(street)
        XCTAssertFalse(service.remindersEnabled)
        XCTAssertNil(service.reminderHour)
        XCTAssertNil(service.reminderMinute)
    }
}
