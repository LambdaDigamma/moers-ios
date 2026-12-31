import MapKit
import XCTest
@testable import EFAUI

@MainActor
final class TransitMapLayoutTests: XCTestCase {
    private func checkStretchingAnEastWestLine(in view: TransitRouteMapView) throws {
        let start = RouteStationAnnotation(name: "Aachen", coordinate: .init(latitude: 50.772, longitude: 6.080))
        let end = RouteStationAnnotation(name: "Vaals", coordinate: .init(latitude: 50.770, longitude: 6.019))
        let points = [start.coordinate, end.coordinate]
        let path = MKPolyline(coordinates: points, count: points.count)
        let content = TransitMapContent(paths: [path], stops: [start, end], type: .cityBus, selectedStop: nil)
        view.display(content, interactive: false)
        view.setPreviewFrame(height: 200, coveredTop: 24)
        let map = try XCTUnwrap(view.subviews.compactMap { $0 as? MKMapView }.first)
        var resting: [CGPoint]?
        for height: CGFloat in [200, 201, 230, 290, 252, 205, 200] {
            view.frame.size = CGSize(width: 466, height: height)
            view.layoutIfNeeded()
            let positions = points.map { map.convert($0, toPointTo: view) }
            XCTAssertGreaterThan(positions[1].x, 24)
            XCTAssertLessThan(positions[0].x, 410)
            XCTAssertGreaterThan(positions[0].x - positions[1].x, 330)
            if let resting {
                for (point, original) in zip(positions, resting) {
                    XCTAssertEqual(point.x, original.x, accuracy: 1.5)
                    XCTAssertEqual(point.y, original.y + (height - 200) / 2, accuracy: 1.5)
                }
            } else {
                resting = positions
            }
        }
    }

    func testLetterPinsFollowTheRouteAndKeepIntermediateStopsAsDots() async {
        let stops = (0...3).map { RouteStationAnnotation(name: "Stop \($0)", coordinate: .init(latitude: 51, longitude: Double($0)), stopID: $0) }
        let line = TransitMapContent(paths: [], stops: stops, type: .cityBus, selectedStop: 2)
        XCTAssertEqual(stops.map { line.markerLetter(for: $0) }, ["A", nil, "B", "C"])
        let trip = TransitMapContent(paths: [], stops: stops, type: .cityBus, selectedStop: 0)
        XCTAssertEqual(stops.map { trip.markerLetter(for: $0) }, ["A", nil, nil, "B"])
    }

    func testPreviewKeepsTheTrackVisibleAfterUnfoldingRotatingAndStretching() async throws {
        // The southern bend is outside the rectangle of just the two stations.
        let route = [
            CLLocationCoordinate2D(latitude: 51.45, longitude: 6.63),
            CLLocationCoordinate2D(latitude: 51.39, longitude: 6.68),
            CLLocationCoordinate2D(latitude: 51.43, longitude: 6.78)
        ]
        let track = MKPolyline(coordinates: route, count: route.count)
        let content = TransitMapContent(paths: [track], stops: [], type: .regionalTrain, selectedStop: nil)
        let view = TransitRouteMapView()
        view.display(content, interactive: false)
        let map = try XCTUnwrap(view.subviews.compactMap { $0 as? MKMapView }.first)
        for (size, top) in [(CGSize(width: 466, height: 200), CGFloat(24)),
                            (CGSize(width: 951, height: 199), 24),
                            (CGSize(width: 669, height: 329), 82),
                            (CGSize(width: 669, height: 329), 102)] {
            view.frame.size = size
            view.setPreviewFrame(height: size.height, coveredTop: top)
            view.layoutIfNeeded()
            let points = route.map { map.convert($0, toPointTo: view) }
            for point in points {
                XCTAssertGreaterThanOrEqual(point.y, top + 14, "\(size)")
                XCTAssertLessThanOrEqual(point.y, size.height - 28, "\(size)")
                XCTAssertGreaterThanOrEqual(point.x, 20)
                XCTAssertLessThanOrEqual(point.x, size.width - 44)
            }
            let routeHeight = points[1].y - points[0].y
            XCTAssertGreaterThan(routeHeight, (size.height - top) * 0.53, "The fit must retain useful detail.")
        }
        try checkStretchingAnEastWestLine(in: view)
    }
}
