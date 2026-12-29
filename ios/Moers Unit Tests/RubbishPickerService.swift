import RubbishFeature
import XCTest

@MainActor
final class RubbishPickerService: RubbishService {
    var rubbishStreet: RubbishCollectionStreet?
    var isEnabled = true
    var remindersEnabled = true
    var reminderHour: Int? = 18
    var reminderMinute: Int? = 37
    var result: Result<[RubbishCollectionStreet], Error> = .success([])
    var loaded: XCTestExpectation?
    var backgroundRefresh: () async -> Bool = { false }

    func loadRubbishCollectionStreets() async throws -> [RubbishCollectionStreet] {
        defer { loaded?.fulfill() }
        return try result.get()
    }

    func register(_ street: RubbishCollectionStreet) { rubbishStreet = street }
    func loadRubbishPickupItems(for street: RubbishCollectionStreet) async throws -> [RubbishPickupItem] { [] }
    func registerNotifications(at hour: Int, minute: Int) {}
    func refreshRemindersInBackground() async -> Bool { await backgroundRefresh() }
    func invalidateRubbishReminderNotifications() {}
    func disableReminder() {}
    func disableStreet() {}
}
