import MapKit
import UIKit

final class TransitMapViewController: UIViewController {
    private let map = TransitRouteMapView()

    init(content: TransitMapContent) {
        super.init(nibName: nil, bundle: nil)
        map.display(content, interactive: true)
        map.accessibilityIdentifier = "transit.route.map"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "scope"), primaryAction: UIAction { [weak self] _ in
            self?.map.fit(animated: !UIAccessibility.isReduceMotionEnabled)
        })
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "transit.map.fit"
        navigationItem.rightBarButtonItem?.accessibilityLabel = String(localized: "Show entire route", bundle: .module)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func loadView() { view = map }

    nonisolated deinit {}
}

#Preview("Route with a bend") {
    let start = RouteStationAnnotation(name: "Moers Bahnhof", coordinate: .init(latitude: 51.45, longitude: 6.64))
    let end = RouteStationAnnotation(name: "Duisburg Hbf", coordinate: .init(latitude: 51.43, longitude: 6.78))
    let points = [start.coordinate, CLLocationCoordinate2D(latitude: 51.39, longitude: 6.68), end.coordinate]
    let path = MKPolyline(coordinates: points, count: points.count)
    let content = TransitMapContent(paths: [path], stops: [start, end], type: .regionalTrain, selectedStop: nil)
    return UINavigationController(rootViewController: TransitMapViewController(content: content))
}
