import MapKit
import UIKit

final class TransitRouteMapView: UIView, MKMapViewDelegate {
    private let map = MKMapView()
    private var content: TransitMapContent?
    private var routeBounds = MKMapRect.null
    private var lastSize: CGSize = .zero
    private var interactive = false
    private var previewHeight: CGFloat = 0
    private var coveredTop: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        map.delegate = self
        let config = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        config.pointOfInterestFilter = .excludingAll
        map.preferredConfiguration = config
        map.isPitchEnabled = false
        map.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "endpoint")
        map.register(RouteStationAnnotationView.self, forAnnotationViewWithReuseIdentifier: "stop")
        map.translatesAutoresizingMaskIntoConstraints = false
        addSubview(map)
        NSLayoutConstraint.activate([
            map.leadingAnchor.constraint(equalTo: leadingAnchor),
            map.trailingAnchor.constraint(equalTo: trailingAnchor),
            map.topAnchor.constraint(equalTo: topAnchor),
            map.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func display(_ content: TransitMapContent, interactive: Bool) {
        self.content = content
        routeBounds = content.bounds
        self.interactive = interactive
        map.isScrollEnabled = interactive
        map.isZoomEnabled = interactive
        map.isRotateEnabled = interactive
        map.showsCompass = interactive
        map.removeOverlays(map.overlays)
        map.removeAnnotations(map.annotations)
        map.addOverlays(content.tracks.map(\.path), level: .aboveRoads)
        map.addAnnotations(content.stops)
        lastSize = .zero
        setNeedsLayout()
    }

    func setPreviewFrame(height: CGFloat, coveredTop: CGFloat) {
        guard previewHeight != height || self.coveredTop != coveredTop else { return }
        previewHeight = height
        self.coveredTop = coveredTop
        lastSize = .zero
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard interactive || previewHeight > 0 else { return }
        guard bounds.size != lastSize, bounds.width > 0, bounds.height > 0 else { return }
        lastSize = bounds.size
        fit()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        lastSize = .zero
        setNeedsLayout()
    }

    func fit(animated: Bool = false) {
        guard !routeBounds.isNull else { return }
        // Keep the usable route rectangle the same size during a pull. MapKit changes
        // the zoom as its view grows, even if its camera is never explicitly changed.
        let padding: UIEdgeInsets
        if interactive {
            padding = .init(top: 62, left: 40, bottom: 42, right: 40)
        } else {
            let extra = max(0, bounds.height - previewHeight) / 2
            let bar = max(0, coveredTop - map.safeAreaInsets.top)
            padding = .init(top: bar + 22 + extra, left: 32, bottom: 36 + extra, right: 64)
        }
        map.setVisibleMapRect(routeBounds, edgePadding: padding, animated: animated)
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        guard let line = overlay as? MKPolyline else { return MKOverlayRenderer(overlay: overlay) }
        let type = content?.tracks.first { $0.path === line }?.type
        let renderer = MKPolylineRenderer(polyline: line)
        renderer.strokeColor = type?.routeColor ?? .systemBlue
        renderer.lineWidth = type == nil ? 4 : 5
        if type == nil { renderer.lineDashPattern = [1, 7] }
        renderer.lineCap = .round
        renderer.lineJoin = .round
        return renderer
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard let stop = annotation as? RouteStationAnnotation, let content else { return nil }
        let first = content.stops.first === stop
        let last = content.stops.last === stop
        let focus = content.focus === stop
        guard interactive, let letter = content.markerLetter(for: stop) else {
            let dot = mapView.dequeueReusableAnnotationView(withIdentifier: "stop", for: stop)
            let index = content.stops.firstIndex { $0 === stop } ?? 0
            let track = content.tracks.indices.contains(index) ? content.tracks[index] : content.tracks.last
            dot.layer.borderColor = (track?.type?.routeColor ?? .systemBlue).cgColor
            dot.displayPriority = first || last || focus ? .required : .defaultLow
            dot.transform = first || last || focus ? CGAffineTransform(scaleX: 1.4, y: 1.4) : .identity
            return dot
        }
        let view = mapView.dequeueReusableAnnotationView(withIdentifier: "endpoint", for: stop)
        if let marker = view as? MKMarkerAnnotationView {
            marker.markerTintColor = first ? .systemBlue : (last ? .systemRed : .systemIndigo)
            marker.glyphImage = nil
            marker.glyphText = letter
            marker.accessibilityLabel = [letter, stop.title].compactMap { $0 }.joined(separator: ", ")
            marker.displayPriority = .required
            marker.canShowCallout = true
            marker.titleVisibility = .adaptive
        }
        return view
    }

    nonisolated deinit {}
}
