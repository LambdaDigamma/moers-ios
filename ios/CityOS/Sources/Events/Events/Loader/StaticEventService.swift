//
//  StaticEventService.swift
//  
//
//  Created by Lennart Fischer on 13.04.23.
//

import Foundation
import ModernNetworking

public class StaticEventService: EventService {
    
    private let events: Result<[Event], Error>
    
    public init(events: Result<[Event], Error>) {
        self.events = events
    }

    // No actor cleanup is needed; keep ARC release compatible with older runtimes.
    nonisolated deinit {}
    
    public func index(cacheMode: CacheMode, withPages: Bool) async throws -> ResourceCollection<Event> {
        
        switch events {
            case .success(let success):
                return ResourceCollection(data: success, links: .init(), meta: .init())
            case .failure(let failure):
                throw failure
        }
        
    }
    
    /// The event with that ID from the list; fails like the list, or when the list has no
    /// such event.
    public func show(event eventID: Event.ID, cacheMode: CacheMode) async throws -> Resource<Event> {
        
        guard let event = try events.get().first(where: { $0.id == eventID }) else {
            throw URLError(.fileDoesNotExist)
        }
        return Resource(data: event)
        
    }
    
}
