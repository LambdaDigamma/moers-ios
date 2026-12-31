//
//  DefaultRubbishService.swift
//  
//
//  Created by Lennart Fischer on 14.12.21.
//

import Foundation
import UserNotifications
import Core
import ModernNetworking

#if canImport(WidgetKit)
import WidgetKit
#endif

@MainActor
public class DefaultRubbishService: RubbishService {
    
    private let client: any HTTPClient
    private let notificationCenter: UNUserNotificationCenterProtocol
    private let now: () -> Date
    private var registerSnapshot: (date: Date, streets: [RubbishCollectionStreet])?
    private var reminderLoad: Task<Void, Never>?
    private var notificationUpdate: Task<Bool, Never>?

    public init(
        client: any HTTPClient,
        notificationCenter: UNUserNotificationCenterProtocol = UNUserNotificationCenter.current(),
        userDefaults: UserDefaults = .standard,
        now: @escaping () -> Date = Date.init
    ) {
        self.client = client
        self.notificationCenter = notificationCenter
        self.now = now
        self.configureUserDefaultsBackedStorage(userDefaults)
    }

    @MainActor
    public convenience init(
        loader: HTTPLoader,
        notificationCenter: UNUserNotificationCenterProtocol = UNUserNotificationCenter.current(),
        userDefaults: UserDefaults = .standard
    ) {
        self.init(
            client: HTTPLoaderClient(loader: loader),
            notificationCenter: notificationCenter,
            userDefaults: userDefaults
        )
    }
    
    public var rubbishStreet: RubbishCollectionStreet? {
        
        guard let id = id else { return nil }
        guard let street = street else { return nil }
        guard let residualWaste = residualWaste else { return nil }
        guard let organicWaste = organicWaste else { return nil }
        guard let paperWaste = paperWaste else { return nil }
        guard let yellowBag = yellowBag else { return nil }
        guard let greenWaste = greenWaste else { return nil }
        guard let year = year else { return nil }
        
        return RubbishCollectionStreet(
            id: id,
            street: street,
            streetAddition: streetAddition,
            residualWaste: residualWaste,
            organicWaste: organicWaste,
            paperWaste: paperWaste,
            yellowBag: yellowBag,
            greenWaste: greenWaste,
            sweeperDay: sweeperDay ?? "",
            year: year
        )
        
    }
    
    // MARK: - Public Methods
    
    public func register(_ street: RubbishCollectionStreet) {
        if let saved = rubbishStreet, saved.currentMatch(in: [street]) == nil {
            invalidateRubbishReminderNotifications()
        }

        self.id = street.id
        self.street = street.street
        self.streetAddition = street.streetAddition
        self.residualWaste = street.residualWaste
        self.organicWaste = street.organicWaste
        self.paperWaste = street.paperWaste
        self.yellowBag = street.yellowBag
        self.greenWaste = street.greenWaste
        self.sweeperDay = street.sweeperDay
        self.year = street.year
        
        #if canImport(WidgetKit)
        // Reload widgets
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        
    }
    
    public func loadRubbishCollectionStreets() async throws -> [RubbishCollectionStreet] {
        // The unfiltered register also contains expired and future house-number ranges.
        var request = HTTPRequest(method: .get, path: "/api/v2/rubbish/streets")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let date = now()
        let year = RubbishPickupItem.collectionCalendar.component(.year, from: date)
        let result = await client.load(request)
        let items = try await result.decoding([RubbishCollectionStreet].self)
        try Task.checkCancellation()
        let streets = items.filter { $0.year == year }.sorted { $0.displayName < $1.displayName }
        guard !streets.isEmpty else { throw RubbishLoadingError.noYearData }
        registerSnapshot = (date, streets)
        return streets
    }

    public func loadRubbishPickupItems(
        for street: RubbishCollectionStreet
    ) async throws -> [RubbishPickupItem] {
        let current = try await verifiedStreet(street)
        return try await fetchPickups(for: current)
    }

    private func verifiedStreet(
        _ street: RubbishCollectionStreet, forceRefresh: Bool = false
    ) async throws -> RubbishCollectionStreet {
        // Widgets can refresh before the host app has migrated its saved street.
        let streets: [RubbishCollectionStreet]
        if !forceRefresh, let snapshot = registerSnapshot,
           RubbishPickupItem.collectionCalendar.isDate(snapshot.date, inSameDayAs: now()) {
            streets = snapshot.streets
        } else {
            streets = try await loadRubbishCollectionStreets()
        }
        guard let current = street.currentMatch(in: streets) else {
            throw RubbishLoadingError.noStreetConfigured
        }
        return current
    }

    private func fetchPickups(for current: RubbishCollectionStreet) async throws -> [RubbishPickupItem] {
        var request = HTTPRequest(method: .get, path: "/api/v2/rubbish/streets/\(current.id)/pickups")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let result = await client.load(request)
            return try await result.decoding([RubbishPickupItem].self)
        } catch {
            let apiError = error as? APIError ?? APIError.networkError(error)
            throw RubbishLoadingError.internalError(apiError)
        }
    }

    // MARK: - Notifications
    
    public func registerNotifications(at hour: Int, minute: Int) {
        reminderHour = hour
        reminderMinute = minute
        remindersEnabled = true
        reminderLoad?.cancel()
        guard let street = rubbishStreet else {
            invalidateRubbishReminderNotifications()
            return
        }
        if restoreCachedReminders() { return }

        reminderLoad = Task { [weak self] in
            _ = await self?.loadReminders(for: street, forceRefresh: false)
        }
    }

    /// The system can suspend the app as soon as the refresh task reports completion.
    public func refreshRemindersInBackground() async -> Bool {
        guard !Task.isCancelled, isEnabled, remindersEnabled, let street = rubbishStreet else { return false }
        return await loadReminders(for: street, forceRefresh: true)
    }

    public func restoreCachedReminders() -> Bool {
        guard remindersEnabled, let reminderSnapshot,
              let snapshot = try? JSONDecoder().decode(RubbishReminderSnapshot.self, from: reminderSnapshot),
              snapshot.street == rubbishStreet,
              RubbishPickupItem.collectionCalendar.isDate(snapshot.verifiedAt, inSameDayAs: now())
        else { return false }
        replaceReminders(with: RubbishReminderSchedule(
            items: snapshot.items, hour: reminderHour ?? 20, minute: reminderMinute ?? 0
        ))
        return true
    }

    public func disableReminder() {
        
        self.invalidateRubbishReminderNotifications()
        self.remindersEnabled = false
        self.reminderHour = 20
        self.reminderMinute = 0
        
    }
    
    public func disableStreet() {
        invalidateRubbishReminderNotifications()
        self.id = nil
        self.year = nil
        self.streetAddition = nil
        self.street = nil
        self.residualWaste = nil
        self.organicWaste = nil
        self.paperWaste = nil
        self.yellowBag = nil
        self.greenWaste = nil
        self.sweeperDay = nil

        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKinds.rubbish.rawValue)
        #endif
    }
    
    public func invalidateRubbishReminderNotifications() {
        reminderLoad?.cancel()
        reminderSnapshot = nil
        replaceReminders(with: nil)
    }

    // MARK: - Testing
    
    private func registerTestNotification() async throws {
        
        let date = Date()
        
        let item = RubbishCollectionItem(date: date.format(format: "dd.MM.yyyy"), type: .paper)
        
        let notificationContent = UNMutableNotificationContent()
        
        notificationContent.badge = 1
        
#if canImport(UserNotifications)
#if !os(tvOS)
        notificationContent.title = String(localized: "Waste schedule", bundle: .module)
        notificationContent.subtitle = String(localized: "Tomorrow’s collection: \(item.type.title)", bundle: .module)
#endif
#endif
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        
        let request = UNNotificationRequest(identifier: "RubbishReminder", content: notificationContent, trigger: trigger)
        
        try await notificationCenter.add(request)
        
    }
    
    public func setupBadSetup() {
        
        self.street = "Muster"
        self.id = nil
        self.streetAddition = nil
        
    }
    
    // MARK: - Saving of Settings

    private func configureUserDefaultsBackedStorage(_ userDefaults: UserDefaults) {
        _reminderSnapshot.storage = userDefaults
        _street.storage = userDefaults
        _streetAddition.storage = userDefaults
        _id.storage = userDefaults
        _residualWaste.storage = userDefaults
        _organicWaste.storage = userDefaults
        _paperWaste.storage = userDefaults
        _yellowBag.storage = userDefaults
        _greenWaste.storage = userDefaults
        _sweeperDay.storage = userDefaults
        _year.storage = userDefaults
        _isEnabled.storage = userDefaults
        _remindersEnabled.storage = userDefaults
        _reminderHour.storage = userDefaults
        _reminderMinute.storage = userDefaults
    }
    
    @UserDefaultsBacked(key: "RubbishStreet")
    public var street: String?
    
    @UserDefaultsBacked(key: "RubbishStreetAddition")
    internal var streetAddition: String?
    
    @UserDefaultsBacked(key: "RubbishStreetID")
    internal var id: Int?
    
    @UserDefaultsBacked(key: "RubbishResidualWaste")
    internal var residualWaste: Int?
    
    @UserDefaultsBacked(key: "RubbishOrganicWaste")
    internal var organicWaste: Int?
    
    @UserDefaultsBacked(key: "RubbishPaperWaste")
    internal var paperWaste: Int?
    
    @UserDefaultsBacked(key: "RubbishYellowBag")
    internal var yellowBag: Int?
    
    @UserDefaultsBacked(key: "RubbishGreenWaste")
    internal var greenWaste: Int?
    
    @UserDefaultsBacked(key: "RubbishSweeperDay")
    internal var sweeperDay: String?
    
    @UserDefaultsBacked(key: "RubbishStreetYear")
    internal var year: Int?
    
    @UserDefaultsBacked(
        key: "RubbishEnabled",
        defaultValue: false
    )
    public var isEnabled: Bool
    
    @UserDefaultsBacked(
        key: "RubbishRemindersEnabled",
        defaultValue: false
    )
    public var remindersEnabled: Bool
    
    @UserDefaultsBacked(key: "RubbishReminderHour")
    public var reminderHour: Int?
    
    @UserDefaultsBacked(key: "RubbishReminderMinute")
    public var reminderMinute: Int?

    @UserDefaultsBacked(key: "RubbishReminderSnapshot")
    private var reminderSnapshot: Data?

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

// MARK: - Reminder updates

private extension DefaultRubbishService {

    func loadReminders(for street: RubbishCollectionStreet, forceRefresh: Bool) async -> Bool {
        let verifiedAt = now()
        do {
            let current = try await verifiedStreet(street, forceRefresh: forceRefresh)
            guard !Task.isCancelled, remindersEnabled, rubbishStreet == street else { return false }
            let items = try await fetchPickups(for: current)
            guard !Task.isCancelled, remindersEnabled, rubbishStreet == street else { return false }
            if current != street { register(current) }
            let snapshot = RubbishReminderSnapshot(verifiedAt: verifiedAt, street: current, items: items)
            reminderSnapshot = try? JSONEncoder().encode(snapshot)
            let schedule = RubbishReminderSchedule(
                items: items, hour: reminderHour ?? 20, minute: reminderMinute ?? 0
            )
            let update = replaceReminders(with: schedule)
            return await withTaskCancellationHandler {
                await update.value
            } onCancel: {
                update.cancel()
            }
        } catch RubbishLoadingError.noStreetConfigured {
            guard !Task.isCancelled, rubbishStreet == street else { return false }
            reminderSnapshot = nil
            return await replaceReminders(with: nil).value
        } catch {
            // A failed refresh must not erase the last complete schedule or the reminder to reopen.
            if !Task.isCancelled { print("Scheduling reminders failed: \(error.localizedDescription)") }
            return false
        }
    }

    @discardableResult
    func replaceReminders(with schedule: RubbishReminderSchedule?) -> Task<Bool, Never> {
        // An add already submitted to the notification center can finish after cancellation.
        // Wait for that write before taking the next snapshot, even when disabling reminders.
        let previous = notificationUpdate
        previous?.cancel()
        let update = Task { [notificationCenter, now] in
            _ = await previous?.value
            guard !Task.isCancelled else { return false }
            let pending = await notificationCenter.pendingNotificationRequests()
            guard !Task.isCancelled else { return false }

            let owned = pending.filter { $0.identifier.hasPrefix(RubbishReminderSchedule.identifierPrefix) }
            let requests = schedule?.requests(now: now(), otherPending: pending.count - owned.count) ?? []
            return await Self.apply(requests, replacing: owned, on: notificationCenter)
        }
        notificationUpdate = update
        return update
    }

    static func apply(
        _ requests: [UNNotificationRequest],
        replacing owned: [UNNotificationRequest],
        on center: UNUserNotificationCenterProtocol
    ) async -> Bool {
        guard !requests.isEmpty else {
            center.removePendingNotificationRequests(withIdentifiers: owned.map(\.identifier))
            return true
        }
        let desired = Set(requests.map(\.identifier))
        let refill = RubbishReminderSchedule.refillIdentifier
        let stale = owned.map(\.identifier).filter { !desired.contains($0) && $0 != refill }
        if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }

        let existing = Dictionary(uniqueKeysWithValues: owned.map { ($0.identifier, $0) })
        var success = true
        for request in requests {
            guard !Task.isCancelled else { return false }
            // Keep the earlier warning if a collection could not be added.
            if request.identifier == refill, !success, existing[refill] != nil { continue }
            if let old = existing[request.identifier],
               old.content.title == request.content.title, old.content.body == request.content.body,
               let oldTrigger = old.trigger as? UNCalendarNotificationTrigger,
               let newTrigger = request.trigger as? UNCalendarNotificationTrigger,
               oldTrigger.dateComponents == newTrigger.dateComponents { continue }
            do {
                try await center.add(request)
            } catch {
                success = false
                print("Scheduling reminder failed: \(error.localizedDescription)")
            }
        }
        guard success, !Task.isCancelled else { return false }
        if existing[refill] != nil, !desired.contains(refill) {
            center.removePendingNotificationRequests(withIdentifiers: [refill])
        }
        return true
    }
}
