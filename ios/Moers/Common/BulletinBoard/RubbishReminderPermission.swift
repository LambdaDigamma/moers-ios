import Combine
import RubbishFeature
import UIKit
import UserNotifications

/// iOS permission is independent of the saved street, time and reminder switch.
final class RubbishReminderPermission {
    private let readStatus: () async -> UNAuthorizationStatus
    private let request: () async throws -> Void
    private let openSettings: () -> Void
    private let status = CurrentValueSubject<UNAuthorizationStatus?, Never>(nil)
    private var foreground: AnyCancellable?

    init(
        readStatus: @escaping () async -> UNAuthorizationStatus = {
            await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        },
        request: @escaping () async throws -> Void = {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        },
        openSettings: @escaping () -> Void = {
            guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
            UIApplication.shared.open(url)
        }
    ) {
        self.readStatus = readStatus
        self.request = request
        self.openSettings = openSettings
        foreground = NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                Task { await self?.refresh() }
            }
    }

    func observe(_ update: @escaping (UNAuthorizationStatus?) -> Void) -> AnyCancellable {
        Task { [weak self] in await self?.refresh() }
        return status.removeDuplicates().sink(receiveValue: update)
    }

    func refresh() async {
        status.send(await readStatus())
    }

    /// Only the permission button can request authorization or leave the app.
    func handleButtonTap() async {
        switch status.value {
        case .denied:
            openSettings()
        case .notDetermined:
            try? await request()
            await refresh()
        default:
            break
        }
    }

    func settingsTitle(for service: RubbishService) -> String {
        guard service.remindersEnabled else { return String(localized: "Reminder: not activated") }
        let hour = String(format: "%02d", service.reminderHour ?? 20)
        let minute = String(format: "%02d", service.reminderMinute ?? 0)
        switch status.value {
        case .denied:
            return String(localized: "\(hour):\(minute) · Notifications off in iOS")
        case .notDetermined:
            return String(localized: "\(hour):\(minute) · Permission needed")
        default:
            return String(localized: "Reminder: \(hour):\(minute)")
        }
    }

    nonisolated deinit {}
}
