import Foundation
import UserNotifications

struct RubbishReminderSchedule {
    static let identifierPrefix = "RubbishReminder-"
    static let refillIdentifier = identifierPrefix + "refill"

    let items: [RubbishPickupItem]
    let hour: Int
    let minute: Int

    func requests(now: Date, otherPending: Int) -> [UNNotificationRequest] {
        // Leave room for new parking and radio reminders. Never displace existing ones.
        let capacity = min(60, 64 - otherPending)
        guard capacity > 0 else { return [] }

        let calendar = RubbishPickupItem.collectionCalendar
        let groups = Dictionary(grouping: items) { calendar.startOfDay(for: $0.date) }
        let dates = groups.keys.sorted().compactMap { day -> (day: Date, fire: Date)? in
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day),
                  let fireDate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: previous),
                  fireDate > now else { return nil }
            return (day, fireDate)
        }

        // Other platforms do not use the city app's iOS refresh flow.
#if os(iOS)
        // With only one slot left, keep the next collection.
        let needsRefill = dates.count > capacity && capacity > 1
#else
        let needsRefill = false
#endif
        let count = needsRefill ? capacity - 1 : capacity
        var requests = dates.prefix(count).map { day, fireDate in
            let content = UNMutableNotificationContent()
            content.badge = 1
#if os(iOS)
            let types = Set(groups[day, default: []].map(\.type))
            let names = RubbishWasteType.allCases.filter { types.contains($0) }.map(\.title)
            content.title = PackageStrings.Notification.title
            content.body = PackageStrings.Notification.body + ListFormatter.localizedString(byJoining: names)
#endif
            let identifier = Self.identifierPrefix + String(Int(day.timeIntervalSince1970))
            return request(identifier: identifier, content: content, date: fireDate)
        }
        if needsRefill, let dayBefore = calendar.date(byAdding: .day, value: -1, to: dates[count].fire) {
            // Consecutive collection days would otherwise produce two alerts at the same time.
            let last = dates[count - 1].fire
            let warning = dayBefore <= last ? last.addingTimeInterval(3600) : dayBefore
            let content = UNMutableNotificationContent()
#if os(iOS)
            content.title = PackageStrings.Notification.title
            content.body = PackageStrings.Notification.refill
#endif
            requests.append(request(identifier: Self.refillIdentifier, content: content, date: warning))
        }
        return requests
    }

    private func request(identifier: String, content: UNNotificationContent, date: Date) -> UNNotificationRequest {
        let calendar = RubbishPickupItem.collectionCalendar
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        components.timeZone = calendar.timeZone
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }
}
