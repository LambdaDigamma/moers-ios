//
//  RadioService.swift
//  
//
//  Created by Lennart Fischer on 21.09.21.
//

import Foundation
import Combine
import OSLog

#if canImport(UserNotifications)
import UserNotifications
#endif

public protocol RadioServiceProtocol: AnyObject {
    
    func load() -> AnyPublisher<[RadioBroadcast], Error>
    
}

public class StaticRadioService: RadioServiceProtocol {
    
    private let broadcasts: [RadioBroadcast]
    
    public init(broadcasts: [RadioBroadcast]) {
        self.broadcasts = broadcasts
    }
    
    // swiftlint:disable line_length
    public init() {
        self.broadcasts = [
            .init(
                id: 1,
                uid: "2332866A-8109-45B0-BBA5-D936D6B51E17",
                title: "Was ist los im Kreis Wesel",
                description: "Antworten auf diese Frage gibt's im Magazin aus Neukirchen-Vluyn und dazu viel Oldie-Musik."
            ),
            .init(
                id: 2,
                uid: "29BF8CAA-5B1E-406D-A8FE-38EEA7ECBBB7",
                title: "Ossenberger Markt mit besonderem Flair",
                description: "Der Ossenberger Wochenmarkt, eine Besonderheit hier am Niederrhein mit einem ganz besonderem Flair. Er lockt Woche für Woche, Samstag für Samstag die Menschen vom Niederrhein an und zieht sie in seinen Bann, zum Verweilen und zum stressfreien Einkaufen in einer schönen Umgebung."
            )
        ]
    }
    // swiftlint:enable line_length
    
    public func load() -> AnyPublisher<[RadioBroadcast], Error> {
        
        return Just(broadcasts)
            .setFailureType(to: Error.self)
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

@MainActor
public class RadioService: RadioServiceProtocol {
    
    public static let shared: RadioService = RadioService()
    
    public let url: URL
    
    private let logger: Logger = Logger(.coreApi)
    private let notificationThreshold: TimeInterval = 5 * 60 // 5 min
    nonisolated public static let reminderThreadIdentifier = "threadRadio"
    private var notificationCenter: UNUserNotificationCenter { .current() }
    
    public init() {
        self.url = URL(string: "https://stream.lokalradio.nrw/444zcmj")!
    }
    
    public init(url: URL) {
        self.url = url
    }
    
    nonisolated public func load() -> AnyPublisher<[RadioBroadcast], Error> {
        
        let request = URLRequest(url: URL(string: "https://moers.app/api/v1/radio-broadcasts")!)
        let session = URLSession.shared
        return session
            .dataTaskPublisher(for: request)
            .tryMap { response in
                guard let http = response.response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    throw URLError(.badServerResponse)
                }
                return try Self.decodeSchedule(response.data)
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
            
    }
    
    nonisolated static func decodeSchedule(_ data: Data) throws -> [RadioBroadcast] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { value in
            let string = try value.singleValueContainer().decode(String.self)
            if let date = try? Date(string, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)) {
                return date
            }
            return try Date(string, strategy: .iso8601)
        }
        return try decoder.decode(MessageDataResponse<[RadioBroadcast]>.self, from: data).data
    }

    // MARK: - Reminder
    
    #if canImport(UserNotifications) && !os(tvOS)
    
    public func hasReminder(for broadcast: RadioBroadcast) async -> Bool {
        let identifier = reminderIdentifier(for: broadcast.id)
        return await notificationCenter.pendingNotificationRequests().contains { $0.identifier == identifier }
    }

    public func toggleReminder(for broadcast: RadioBroadcast) async throws -> Bool {
        let identifier = reminderIdentifier(for: broadcast.id)
        if await hasReminder(for: broadcast) {
            notificationCenter.removePendingNotificationRequests(withIdentifiers: [identifier])
            return false
        }
        guard try await notificationCenter.requestAuthorization(options: [.alert, .sound]) else {
            throw ReminderError.denied
        }
        guard let trigger = reminderTrigger(for: broadcast, now: .now) else {
            throw ReminderError.tooLate
        }
        let request = UNNotificationRequest(identifier: identifier, content: notificationContent(for: broadcast), trigger: trigger)
        try await notificationCenter.add(request)
        return true
    }

    public enum ReminderError: Error {
        case denied, tooLate
    }

    public func reminderTrigger(for broadcast: RadioBroadcast, now: Date) -> UNCalendarNotificationTrigger? {
        guard let start = broadcast.startsAt else { return nil }
        let fireDate = start.addingTimeInterval(-notificationThreshold)
        guard fireDate > now else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let components = calendar.dateComponents([.timeZone, .year, .month, .day, .hour, .minute, .second], from: fireDate)
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    public func sendTestNotification(for broadcast: RadioBroadcast, in timeInterval: TimeInterval = 10) {
        
        let content = notificationContent(for: broadcast)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: reminderIdentifier(for: broadcast.id),
            content: content,
            trigger: trigger
        )
        
        self.registerNotification(request: request)
        
    }
    
    private func registerNotification(request: UNNotificationRequest) {
        
        UNUserNotificationCenter.current().add(request) { [weak self] (error: Error?) in
            if let error = error {
                self?.logger.error("Adding radio broadcast reminder failed: \(error.localizedDescription)")
            } else {
                self?.logger.info("Adding radio broadcast reminder was successful.")
            }
        }
        
    }
    
    private func notificationContent(for broadcast: RadioBroadcast) -> UNMutableNotificationContent {
        
        let content = UNMutableNotificationContent()
        content.title = broadcast.title
        content.body = AppStrings.Buergerfunk.notificationBody(title: broadcast.title)
        content.sound = .default
        content.threadIdentifier = Self.reminderThreadIdentifier
        
        return content
        
    }
    
    private func reminderIdentifier(for broadcastID: RadioBroadcast.ID) -> String {
        return "Reminder-RadioBroadcast-\(broadcastID)"
    }
    
    #endif

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
