import EFAAPI
import MapKit

struct TransitMapContent {
    let tracks: [(path: MKPolyline, type: TransportType?)]
    let stops: [RouteStationAnnotation]
    let focus: RouteStationAnnotation?

    init(route: ITDRoute) {
        let legs = route.partialRouteList.partialRoutes
        tracks = legs.compactMap { leg in
            let points = leg.pathCoordinates
            guard points.count > 1 else { return nil }
            return (MKPolyline(coordinates: points, count: points.count), leg.meansOfTransport.motType)
        }
        let points = [legs.first?.startPoint].compactMap { $0 } + legs.compactMap(\.endPoint)
        stops = points.stationVisits.compactMap { point in
            guard CLLocationCoordinate2DIsValid(point.coordinate), point.x != 0 || point.y != 0 else { return nil }
            return RouteStationAnnotation(point: point)
        }
        focus = nil
    }

    init(paths: [MKPolyline], stops: [RouteStationAnnotation], type: TransportType, selectedStop: Int?) {
        self.tracks = paths.map { ($0, type) }
        self.stops = stops
        self.focus = selectedStop.flatMap { id in stops.first { $0.stopID == id } }
    }

    var bounds: MKMapRect {
        var rect = tracks.reduce(MKMapRect.null) { $0.union($1.path.boundingMapRect) }
        for stop in stops {
            let point = MKMapPoint(stop.coordinate)
            rect = rect.union(MKMapRect(x: point.x - 100, y: point.y - 100, width: 200, height: 200))
        }
        return rect
    }

    /// The line view can also mark the boarding stop between the two termini.
    func markerLetter(for stop: RouteStationAnnotation) -> String? {
        if stop === stops.first { return "A" }
        if stop === stops.last {
            return focus != nil && focus !== stops.first && focus !== stops.last ? "C" : "B"
        }
        return stop === focus ? "B" : nil
    }

    var hasContent: Bool { !tracks.isEmpty || !stops.isEmpty }
}
