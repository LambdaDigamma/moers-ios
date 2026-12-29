import BackgroundTasks
import FactoryKit
import OSLog
import RubbishFeature
import UserNotifications

/// Only the city app can submit this request. The widget shares the calendar service.
struct RubbishBackgroundRefresh {
    nonisolated static let identifier = "de.okfn.niederrhein.Moers.rubbish.refresh"
    private let service: RubbishService
    private let authorization: () async -> UNAuthorizationStatus
    private let schedule: (Date?) async -> Void

    init(
        service: RubbishService = Container.shared.rubbishService(),
        authorization: @escaping () async -> UNAuthorizationStatus = {
            await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        },
        schedule: @escaping (Date?) async -> Void = { await Self.updateRequest($0) }
    ) {
        self.service = service
        self.authorization = authorization
        self.schedule = schedule
    }

    static func register() {
        let registered = BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { task in
            let work = Self().start { success in task.setTaskCompleted(success: success) }
            task.expirationHandler = { @Sendable in work.cancel() }
        }
        if !registered { Logger().error("Could not register the waste calendar refresh.") }
    }

    func start(completion: @escaping (Bool) -> Void) -> Task<Void, Never> {
        Task {
            // Schedule the next attempt even if the network is down or this task expires.
            guard await scheduleNext(), !Task.isCancelled else {
                completion(!Task.isCancelled)
                return
            }
            let success = await service.refreshRemindersInBackground()
            completion(success && !Task.isCancelled)
        }
    }

    @discardableResult
    func scheduleNext(now: Date = Date()) async -> Bool {
        guard service.isEnabled, service.remindersEnabled, service.rubbishStreet != nil,
              [.authorized, .provisional, .ephemeral].contains(await authorization()) else {
            await schedule(nil)
            return false
        }
        let calendar = RubbishPickupItem.collectionCalendar
        let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
        await schedule(nextDay)
        return true
    }

    @concurrent
    private static func updateRequest(_ date: Date?) async {
        let scheduler = BGTaskScheduler.shared
        guard let date else {
            scheduler.cancel(taskRequestWithIdentifier: identifier)
            return
        }
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = date
        do {
            if #available(iOS 27, *) {
                try await scheduler.submitTaskRequest(request)
            } else {
                try scheduler.submit(request)
            }
        } catch {
            // The local reminder remains in place when Background App Refresh is unavailable.
            Logger().info("Waste calendar background refresh unavailable: \(error.localizedDescription)")
        }
    }
}
