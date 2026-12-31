//
//  DefaultTripService.swift
//  
//
//  Created by Lennart Fischer on 15.12.22.
//

import Foundation

nonisolated public struct Session: Codable, Equatable, Hashable, Sendable {
    
    public let sessionID: String
    public let requestID: String
    
    public init(sessionID: String, requestID: String) {
        self.sessionID = sessionID
        self.requestID = requestID
    }
    
    public static let new = Session(sessionID: "0", requestID: "1")
    
}

nonisolated public struct Trip: Codable {
    
    public let session: Session
    
    public init(session: Session) {
        self.session = session
    }
    
}

nonisolated public class DefaultTripService {
    
    private let storage: CodableStorage
    private let notificationCenter: NotificationCenter
    
    private let tripKey = "currentTrip"

    public init(notificationCenter: NotificationCenter = .default, directory: URL = .documentsDirectory) {
        self.storage = CodableStorage(storage: DiskStorage(path: directory))
        self.notificationCenter = notificationCenter
    }

    public func update(_ trip: CachedEFATrip?) throws {
        try storage.save(trip, for: tripKey)
        notificationCenter.post(name: trip == nil ? .deactivatedTrip : .activatedTrip, object: nil)
    }
    
    public func activate(trip: CachedEFATrip) {
        try? update(trip)
    }
    
    public func resetTrip() {
        try? update(nil)
    }
    
    // MARK: - Storing -
    
    public var currentTrip: CachedEFATrip? {
        get { try? storage.fetch(for: tripKey) }
        set { try? storage.save(newValue, for: tripKey) }
    }
    
}
