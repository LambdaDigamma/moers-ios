//
//  ParkingTimerViewModel.swift
//  
//
//  Created by Lennart Fischer on 02.04.22.
//

import SwiftUI
import Core
import CoreLocation
import FactoryKit

@Observable
public class ParkingTimerViewModel: StandardViewModel {
    
    @ObservationIgnored @LazyInjected(\.locationService) var locationService
    
    var endDate: Date = Date()
    var timerStarted: Bool = false
    
    var time: TimeInterval = 30 * 60 {
        didSet {
            guard !timerStarted else { return }
            endDate = Date(timeIntervalSinceNow: time)
        }
    }
    var enableNotifications: Bool = true
    var saveParkingLocation: Bool = true
    var carPosition: CLLocationCoordinate2D?
    
    /// Configuration previews have an end date before a timer has been started.
    public var activeEndDate: Date? {
        timerStarted && endDate > Date() ? endDate : nil
    }

    /// The saved pin remains useful after the timer expires, until the user clears it.
    public var savedParkingLocation: CLLocationCoordinate2D? {
        guard timerStarted, saveParkingLocation, let carPosition, CLLocationCoordinate2DIsValid(carPosition) else { return nil }
        return carPosition
    }

    public var currentEstimatedEndDate: Date {
        return Date(timeIntervalSinceNow: time)
    }
    
    public override init() {
        super.init()
    }
    
    public init(
        data: ParkingTimerData
    ) {
        super.init()
        self.timerStarted = true
        self.endDate = data.endDate
        self.enableNotifications = data.shouldSendNotifications
        self.saveParkingLocation = data.carPosition != nil
        self.carPosition = data.carPosition?.toCoordinate()
    }
    
    @discardableResult
    public func decrementTime() -> Bool {
        
        if time >= 10 * 60 {
            time -= 5 * 60
            return true
        } else {
            return false
        }
        
    }
    
    @discardableResult
    public func incrementTime() -> Bool {
        
        if time <= 12 * 61 * 60 {
            time += 5 * 60
            return true
        } else {
            return false
        }
        
    }
    
    public var decrementDisabled: Bool {
        return time == 5 * 60
    }
    
    public var incrementDisabled: Bool {
        return time == 12 * 60 * 60
    }
    
    /// Observe while the configuration screen is visible. The view owns cancellation.
    func observeLocation() async {
        guard saveParkingLocation, !timerStarted, !Task.isCancelled else { return }

        let locations = locationService.locations
        locationService.requestCurrentLocation()

        do {
            for try await location in locations {
                guard saveParkingLocation, !timerStarted, !Task.isCancelled else { return }
                carPosition = location.coordinate
            }
        } catch {
            // Location saving is optional; the timer can run without a position.
        }
    }
    
    public func loadCurrentLocation() async {
        guard saveParkingLocation, !timerStarted, !Task.isCancelled else { return }
        let locations = locationService.locations
        locationService.requestCurrentLocation()
        
        do {
            for try await location in locations {
                guard saveParkingLocation, !timerStarted, !Task.isCancelled else { return }
                carPosition = location.coordinate
                break
            }
        } catch {
            
        }
        
    }
    
    public func startTimer() {
        
        self.endDate = Date(timeIntervalSinceNow: time)
        self.carPosition = saveParkingLocation ? carPosition : nil
        
        withAnimation {
            self.timerStarted = true
            self.persistTimer()
        }
    }
    
    public static func loadCurrentOrNew() -> ParkingTimerViewModel {
        
        if let url = Self.buildURL() {
            
            if FileManager.default.fileExists(atPath: url.path) {
                
                do {
                    
                    let data = try Data(contentsOf: url)
                    let encoded = try Self.decode(data: data)
                    
                    return ParkingTimerViewModel(data: encoded)
                    
                } catch {
                    print(error)
                }
                
            }
            
        }
        
        return ParkingTimerViewModel()
        
    }
    
    // MARK: - Persisting -
    
    public struct ParkingTimerData: Codable {
        
        public let endDate: Date
        public let shouldSendNotifications: Bool
        public let carPosition: Point?
        
        public init(
            endDate: Date,
            shouldSendNotifications: Bool,
            carPosition: Point? = nil
        ) {
            self.endDate = endDate
            self.shouldSendNotifications = shouldSendNotifications
            self.carPosition = carPosition
        }
        
        public enum CodingKeys: String, CodingKey {
            case endDate = "end_date"
            case shouldSendNotifications = "should_send_notifications"
            case carPosition = "car_position"
        }
        
    }
    
    public func persistTimer() {
        
        let data = ParkingTimerData(
            endDate: self.endDate,
            shouldSendNotifications: self.enableNotifications,
            carPosition: self.carPosition?.toPoint()
        )
        
        guard let encodedData = try? Self.encode(data: data) else { return }
        guard let url = Self.buildURL() else { return }
        
        do {
            try encodedData.write(to: url)
        } catch {
            print(error)
        }
        
    }
    
    public static func resetCurrent() {
        
        guard let url = Self.buildURL() else { return }
        
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            print(error)
        }
        
    }
    
    private static func buildURL() -> URL? {
        
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        
        return documentsPath.appendingPathComponent("current_parking_timer").appendingPathExtension("json")
        
    }
    
    public static func encode(data: ParkingTimerData, prettyPrinted: Bool = false) throws -> Data {
        
        let encoder = JSONEncoder()
        
        encoder.dateEncodingStrategy = .formatted(Self.dateFormatter)
        encoder.outputFormatting = prettyPrinted ? [.prettyPrinted, .withoutEscapingSlashes, .sortedKeys] : []
        
        return try encoder.encode(data)
        
    }
    
    public static func decode(data: Data) throws -> ParkingTimerData {
        
        let decoder = JSONDecoder()
        
        decoder.dateDecodingStrategy = .formatted(dateFormatter)
        
        return try decoder.decode(ParkingTimerData.self, from: data)
        
    }
    
    public static let dateFormatter: DateFormatter = {
        let decoder = JSONDecoder()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z"
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        return formatter
    }()
    
    // MARK: - Notifications -
    
    public func registerTestNotification() {
        
        let notificationCenter = UNUserNotificationCenter.current()
        let identifier = "parking-timer-notification-10min"
        let content = UNMutableNotificationContent()
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        
        content.title = String(localized: "Your parking timer is about to expire!", bundle: .module)
        content.body = String(localized: "Your parking time will end in 10 minutes.", bundle: .module)
        
        content.interruptionLevel = .timeSensitive
        
        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )
        
        notificationCenter.add(request)
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
