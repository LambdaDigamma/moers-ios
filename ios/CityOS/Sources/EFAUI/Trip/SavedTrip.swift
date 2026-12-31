import EFAAPI

/// The app has one pinned trip. Use its existing cache and notification names.
actor SavedTrip {
    static let shared = SavedTrip()
    private let service = DefaultTripService()

    func read() -> CachedEFATrip? { service.currentTrip }

    func update(_ trip: CachedEFATrip?) throws {
        try service.update(trip)
    }
}
