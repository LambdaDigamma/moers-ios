import Core
import CoreLocation
import Foundation
import ModernNetworking
import XMLCoder

public class DefaultTransitService: TransitService {
    private let languageCode: String
    private let client: any HTTPClient

    public init(client: any HTTPClient, languageCode: String = "de") {
        self.client = client
        self.languageCode = languageCode
    }

    public convenience init(loader: HTTPLoader, languageCode: String = "de") {
        self.init(client: HTTPLoaderClient(loader: loader), languageCode: languageCode)
    }

    // MARK: - Stop finder

    public func sendRawStopFinderRequest(
        searchText: String,
        objectFilter: ObjectFilter = .noFilter,
        maxNumberOfResults: Int = 50
    ) async throws -> StopFinderResponse {
        try await load(.stopFinder, query: [
            URLQueryItem(name: "name_sf", value: searchText),
            URLQueryItem(name: "anyObjFilter_sf", value: String(objectFilter.rawValue)),
            URLQueryItem(name: "type_sf", value: "any"),
            URLQueryItem(name: "anyMaxSizeHitList", value: String(maxNumberOfResults))
        ])
    }

    public func findTransitLocation(
        for searchTerm: String,
        filtering objectFilter: ObjectFilter
    ) async throws -> [TransitLocation] {
        let response = try await sendRawStopFinderRequest(searchText: searchTerm, objectFilter: objectFilter)
        return (response.stopFinderRequest.odv.name?.elements ?? [])
            .sorted { $0.matchQuality > $1.matchQuality }
            .map(TransitLocation.init(odvNameElement:))
    }

    public func findTransitLocation(
        for coordinate: CLLocationCoordinate2D,
        filtering objectFilter: ObjectFilter,
        maxNumberOfResults: Int = 20
    ) async throws -> [TransitLocation] {
        guard maxNumberOfResults > 0 else { return [] }
        let location = "\(coordinate.longitude):\(coordinate.latitude):\(CoordinateOutputFormat.wgs84.rawValue)"
        let response: StopFinderResponse = try await load(.stopFinder, query: [
            URLQueryItem(name: "name_sf", value: location),
            URLQueryItem(name: "anyObjFilter_sf", value: String(objectFilter.rawValue)),
            URLQueryItem(name: "type_sf", value: "coord"),
            URLQueryItem(name: "anyMaxSizeHitList", value: String(maxNumberOfResults))
        ])

        return (response.stopFinderRequest.odv.assignedStops?.stops ?? [])
            .sorted { $0.distanceTime < $1.distanceTime }
            .prefix(maxNumberOfResults)
            .map { stop in
                // The assigned stop's value includes a display name. Only its numeric ID is routable.
                TransitLocation(
                    stationID: stop.stopID,
                    statelessIdentifier: String(stop.stopID),
                    locationType: .stop,
                    name: TransitName.display(stop.nameWithPlace),
                    description: stop.place,
                    coordinates: stop.coordinates
                )
            }
    }

    // MARK: - Departure monitor

    public func sendRawDepartureMonitorRequest(id: Station.ID, lines: [String] = []) async throws -> DepartureMonitorResponse {
        try await load(.departureMonitor, query: [
            URLQueryItem(name: "name_dm", value: String(id)),
            URLQueryItem(name: "useRealtime", value: "1"),
            URLQueryItem(name: "type_dm", value: "stop"),
            URLQueryItem(name: "itdDateTimeDepArr", value: "dep"),
            URLQueryItem(name: "mode", value: "direct"),
            URLQueryItem(name: "lsShowTrainsExplicit", value: "1")
        ] + lines.map { URLQueryItem(name: "line", value: $0) })
    }

    public func departureMonitor(id: Station.ID, lines: [String]) async throws -> DepartureMonitorData {
        let response = try await sendRawDepartureMonitorRequest(id: id, lines: lines)
        let board = response.departureMonitorRequest
        let departures = board.departures.departures
            .map(DepartureViewModel.init(departure:))
            .sorted {
                ($0.actual ?? $0.time ?? .distantFuture) < ($1.actual ?? $1.time ?? .distantFuture)
            }
        let stop = board.odv.name?.elements?.first.map(TransitLocation.init(odvNameElement:))
        let name = board.departures.departures.first?.stopName ?? stop?.name ?? ""
        return DepartureMonitorData(
            date: response.now, name: name, departures: departures,
            servingLines: board.servingLines.lines + board.departures.departures.map(\.servingLine),
            stop: stop
        )
    }

    // MARK: - Journey planning

    public func sendTripRequest(
        origin: Stop.ID,
        destination: Stop.ID,
        tripDate: TripDate
    ) async throws -> TripResponse {
        try await sendTripRequest(origin: String(origin), destination: String(destination), tripDate: tripDate)
    }

    public func sendTripRequest(
        origin: String,
        destination: String,
        config: TripRequest.Configuration = .init(),
        tripDate: TripDate
    ) async throws -> TripResponse {
        let response: TripResponse = try await load(.trip, query: [
            URLQueryItem(name: "name_origin", value: origin),
            URLQueryItem(name: "name_destination", value: destination),
            URLQueryItem(name: "type_origin", value: "any"),
            URLQueryItem(name: "type_destination", value: "any"),
            URLQueryItem(name: "itdDateDayMonthYear", value: Self.tripDateFormat.string(from: tripDate.date)),
            URLQueryItem(name: "itdTime", value: Self.timeFormat.string(from: tripDate.date)),
            URLQueryItem(name: "itdTripDateTimeDepArr", value: tripDate.toRaw().rawValue),
            URLQueryItem(name: "mode", value: "direct"),
            URLQueryItem(name: "genMaps", value: "0"),
            URLQueryItem(name: "genC", value: "1"),
            URLQueryItem(name: "showItdPathCoordinates", value: "1"),
            URLQueryItem(name: "coordListOutputFormat", value: "STRING")
        ] + config.queryItems)
        let dateTime = response.tripRequest.tripDateTime.dateTime
        if let code = dateTime.date?.message?.code, let error = DateError(rawValue: code) { throw error }
        if let code = dateTime.time?.message?.code, let error = HourError(rawValue: code) { throw error }
        return response
    }

    public func stopSequence(line: String, tripCode: Int, stop: Stop.ID, scheduled: Date) async throws -> TransitStopSequence {
        let query = stopQuery(line: line, tripCode: tripCode, stop: stop, scheduled: scheduled)
        let response: StopSequenceResponse = try await load(.stopSeqCoord, query: query + [
            URLQueryItem(name: "coordListOutputFormat", value: "STRING"),
            URLQueryItem(name: "showItdPathCoordinates", value: "1")
        ])
        guard response.sequence.stops.first?.stopID == stop else { throw URLError(.cannotParseResponse) }
        return response.sequence
    }

    private func stopQuery(line: String, tripCode: Int, stop: Stop.ID, scheduled: Date) -> [URLQueryItem] {
        [
            URLQueryItem(name: "line", value: line),
            URLQueryItem(name: "tripCode", value: String(tripCode)),
            URLQueryItem(name: "stopID", value: String(stop)),
            URLQueryItem(name: "date", value: Self.stopDateFormat.string(from: scheduled)),
            URLQueryItem(name: "time", value: Self.timeFormat.string(from: scheduled)),
            URLQueryItem(name: "tStOTType", value: "NEXT"),
            URLQueryItem(name: "useRealtime", value: "1")
        ]
    }

    public func stopTimes(line: String, tripCode: Int, stop: Stop.ID, scheduled: Date) async throws -> [ITDPoint] {
        let query = stopQuery(line: line, tripCode: tripCode, stop: stop, scheduled: scheduled)
        let response: TripStopTimesResponse = try await load(.tripStopTimes, query: query)
        let points = response.request.points.stationVisits.drop(while: { $0.stopID != stop })
        guard !points.isEmpty else { throw URLError(.cannotParseResponse) }
        return Array(points)
    }

    public func geoObject(lines: [LineIdentifiable]) async throws -> GeoITDRequest {
        try await load(.geoObject, query: [
            URLQueryItem(name: "useRealtime", value: "1"),
            URLQueryItem(name: "ptOptionsActive", value: "1")
        ] + lines.map { URLQueryItem(name: "line", value: $0.lineIdentifier) })
    }

    // MARK: - Transport

    private func load<Response: Model & Sendable>(
        _ endpoint: QueryEndpoints,
        query: [URLQueryItem]
    ) async throws -> Response {
        var request = HTTPRequest(method: .get, path: endpoint.rawValue)
        request.queryItems = [
            URLQueryItem(name: "UTFMacro", value: "1"),
            URLQueryItem(name: "language", value: languageCode),
            URLQueryItem(name: "locationServerActive", value: "1"),
            URLQueryItem(name: "coordOutputFormat", value: CoordinateOutputFormat.wgs84.rawValue)
        ] + query
        let result = await client.load(request)
        return try await result.decodingXML(Response.self, request: request)
    }

    private static let tripDateFormat = formatter("ddMMyyyy")
    private static let stopDateFormat = formatter("yyyyMMdd")
    private static let timeFormat = formatter("HHmm")

    private nonisolated static func formatter(_ pattern: String) -> DateFormatter {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = ITDDateTime.calendar
        format.timeZone = ITDDateTime.timeZone
        format.dateFormat = pattern
        return format
    }

    public nonisolated static func defaultDecoder() -> XMLDecoder {
        let decoder = XMLDecoder()
        decoder.dateDecodingStrategy = .formatted(formatter("yyyy-MM-dd'T'HH:mm:ss"))
        return decoder
    }

    public static func defaultLoader() -> HTTPLoader {
        let environment = ServerEnvironment(scheme: "https", host: "openservice.vrr.de", pathPrefix: "/vrr")
        let resetGuard = ResetGuardLoader()
        let applyEnvironment = ApplyEnvironmentLoader(environment: environment)
        let sessionLoader = URLSessionLoader(URLSession(configuration: .default))
        return (resetGuard --> applyEnvironment --> sessionLoader)!
    }

    nonisolated deinit {}
}
