import AppIntents
import CoreTransferable
import EFAAPI
import Foundation

struct TransitConnectionEntity: TransientAppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Transit Connection"

    @Property(title: "From", description: "First stop of the trip.") var origin: TransitStopEntity
    @Property(title: "To", description: "Last stop of the trip.") var destination: TransitStopEntity
    @Property(title: "Departure Time", description: "Expected start of the trip, including real-time updates when available.")
    var departure: Date
    @Property(title: "Arrival Time", description: "Expected arrival at the destination.") var arrival: Date
    @Property(title: "Transfers", description: "Number of changes between vehicles.") var transfers: Int
    @Property(title: "Lines", description: "Bus and train lines in the order of travel.") var lines: [String]

    init() {}

    @MainActor
    init?(_ route: ITDRoute, from origin: TransitStopEntity, to destination: TransitStopEntity) {
        guard !route.isCancelled, let start = route.realtimeStartDate ?? route.targetStartDate,
              let end = route.realtimeEndDate ?? route.targetEndDate, start <= end else { return nil }
        self.origin = origin
        self.destination = destination
        self.departure = start
        self.arrival = end
        self.transfers = route.numberOfChanges
        self.lines = route.partialRouteList.partialRoutes.filter { $0.type == "PT" }.map { leg in
            let transport = leg.meansOfTransport
            return transport.symbol.isEmpty ? transport.shortName : transport.symbol
        }.filter { !$0.isEmpty }
    }

    var displayRepresentation: DisplayRepresentation {
        let times = (departure..<arrival).formatted(.interval.day().month().hour().minute())
        let service = lines.joined(separator: " → ")
        return DisplayRepresentation(title: "\(times)", subtitle: "\(service)", image: .init(systemName: "tram"))
    }
}

extension TransitConnectionEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (trip: Self) in
            let times = (trip.departure..<trip.arrival).formatted(.interval.day().month().hour().minute())
            let stations = "\(trip.origin.name) → \(trip.destination.name)"
            return [stations, times, trip.lines.joined(separator: " → ")].filter { !$0.isEmpty }.joined(separator: "\n")
        }
    }
}
