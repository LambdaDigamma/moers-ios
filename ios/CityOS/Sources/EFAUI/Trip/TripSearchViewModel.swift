import Core
import EFAAPI
import FactoryKit
import Foundation

@MainActor
public final class TripSearchViewModel {
    let service: TransitService
    private(set) lazy var savedBoards = SavedDepartureBoards(service: service)
    var savedStops: [TransitLocation] { savedBoards.boards.map(\.stop) }
    private(set) var result: DataState<TripRequest, Error> = .empty
    var options = TripSearchOptions()
    enum Page { case earlier, later }

    private(set) var routeIDs: [TripIdentifier] = []
    private(set) var routes: [TripIdentifier: ITDRoute] = [:]
    private var updatedAt: [TripIdentifier: Date] = [:]
    private var exhausted: Set<Page> = []
    public var origin: TransitLocation?
    public var destination: TransitLocation?

    public init(transitService: TransitService, origin: TransitLocation? = nil, destination: TransitLocation? = nil) {
        service = transitService
        self.origin = origin
        self.destination = destination
    }

    public convenience init(activity: TripSearchActivityData? = nil) {
        self.init(transitService: Container.shared.transitService())
        if let activity {
            origin = TransitLocation(statelessIdentifier: activity.originID, name: activity.origin, description: "")
            destination = TransitLocation(statelessIdentifier: activity.destinationID, name: activity.destination, description: "")
        }
    }

    public var canSearch: Bool {
        guard let origin, let destination, !origin.routingIdentifier.isEmpty, !destination.routingIdentifier.isEmpty else { return false }
        return origin.transitID != destination.transitID
    }

    public func search(now: Date = Date()) async {
        routeIDs.removeAll()
        routes.removeAll()
        updatedAt.removeAll()
        exhausted.removeAll()
        guard canSearch, let origin, let destination else {
            result = .empty
            return
        }
        result = .loading
        do {
            let response = try await service.sendTripRequest(
                origin: origin.routingIdentifier, destination: destination.routingIdentifier,
                config: options.configuration, tripDate: options.date ?? .departure(now)
            )
            guard !Task.isCancelled else { return }
            merge(response, at: .later)
            result = .success(response.tripRequest)
        } catch {
            guard !Task.isCancelled else { return }
            result = .error(error)
        }
    }

    var initialExtension: Page? {
        // VRR can return only three trips even when a larger page was requested.
        guard !routeIDs.isEmpty, routeIDs.count < 6 else { return nil }
        if case .arrival = options.date { return .earlier }
        return .later
    }

    func nextDate(for page: Page) -> TripDate? {
        guard !exhausted.contains(page) else { return nil }
        // EFA searches in whole minutes and includes delayed departures in later windows.
        switch page {
        case .earlier:
            let earliest = routes.values.compactMap { $0.realtimeEndDate ?? $0.targetEndDate }.min()
            return earliest.map { .arrival($0.addingTimeInterval(-60)) }
        case .later:
            let latest = routes.values.compactMap { $0.realtimeStartDate ?? $0.targetStartDate }.max()
            return latest.map { .departure($0.addingTimeInterval(60)) }
        }
    }

    func loadMore(_ page: Page) async throws {
        guard let origin, let destination, let date = nextDate(for: page) else { return }
        let response = try await service.sendTripRequest(
            origin: origin.routingIdentifier, destination: destination.routingIdentifier,
            config: options.configuration, tripDate: date
        )
        try Task.checkCancellation()
        merge(response, at: page)
    }

    private func merge(_ response: TripResponse, at page: Page) {
        var additions: [TripIdentifier] = []
        for route in response.tripRequest.itinerary.safeRoutes where !route.partialRouteList.partialRoutes.isEmpty {
            let id = TripIdentifier(route)
            if routes.updateValue(route, forKey: id) == nil { additions.append(id) }
            updatedAt[id] = response.now
        }
        if additions.isEmpty {
            exhausted.insert(page)
        } else if page == .earlier {
            routeIDs.insert(contentsOf: additions, at: 0)
        } else {
            routeIDs.append(contentsOf: additions)
        }
    }

    func setEndpoint(_ stop: TransitLocation?, asOrigin: Bool) {
        let other = asOrigin ? destination : origin
        if let stop, other?.transitID == stop.transitID {
            swapOriginDestination()
        } else if asOrigin {
            origin = stop
        } else {
            destination = stop
        }
    }

    public func swapOriginDestination() {
        (origin, destination) = (destination, origin)
    }

    func cachedTrip(for route: ITDRoute) -> CachedEFATrip? {
        guard let origin, let destination, let request = result.value,
              let date = request.tripDateTime.dateTime.parsedDate ?? route.targetStartDate ?? route.realtimeStartDate else { return nil }
        let lines = route.partialRouteList.partialRoutes.compactMap { leg -> CachedPartialLine? in
            guard let start = leg.startPoint, let end = leg.endPoint,
                  let departure = start.scheduled, let arrival = end.scheduled else { return nil }
            return CachedPartialLine(
                id: leg.meansOfTransport.lineIdentifier, origin: start.cached, destination: end.cached,
                plannedDeparture: departure, plannedArrival: arrival
            )
        }
        let query = CachedEfaTripRequest(
            tripDate: request.tripDateTime.depArrType == .arrival ? .arrival(date) : .departure(date),
            origin: .from(transitLocation: origin), destination: .from(transitLocation: destination)
        )
        return CachedEFATrip(request: query, response: .init(lines: lines, route: route, updatedAt: updatedAt[TripIdentifier(route)]))
    }

    nonisolated deinit {}
}

private extension ITDPoint {
    var cached: CachedEFAStation {
        CachedEFAStation(id: String(stopID), name: name, coordinates: coordinate.toPoint())
    }
}
