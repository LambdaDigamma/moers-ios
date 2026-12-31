import EFAAPI
import Foundation

/// EFA renumbers routes on refresh. Scheduled stops and service identify a journey even when it is delayed.
nonisolated struct TripIdentifier: Hashable {
    private let legs: [String]

    @MainActor init(_ route: ITDRoute) {
        legs = route.partialRouteList.partialRoutes.map { leg in
            let start = leg.startPoint
            let end = leg.endPoint
            let time = start?.scheduled?.timeIntervalSince1970 ?? 0
            return "\(leg.meansOfTransport.lineIdentifier)/\(start?.stopID ?? 0)/\(end?.stopID ?? 0)/\(time)"
        }
    }
}
