//
//  MapViewController.swift
//  Moers
//
//  Created by Lennart Fischer on 17.04.18.
//  Copyright © 2018 Lennart Fischer. All rights reserved.
//

import Core
import UIKit
import SwiftUI
import MapKit

public class MapViewController: UIViewController, MKMapViewDelegate {

    lazy var map = { return CoreViewFactory.map() }()
    
    weak var container: MapContainerViewController?

    private var locations: [Location] = []
    private var isSelectingLocation = false
    
    public init() {
        super.init(nibName: nil, bundle: nil)
    }
    
    public required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - UIViewController Lifecycle -
    
    public override func viewDidLoad() {
        super.viewDidLoad()

        self.setupUI()
        self.setupConstraints()
        self.setupMap()
        
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // A collapsed split view finishes attaching the map after its own layout pass.
        container?.updatePanelPresentation()
    }
    
    // MARK: - UI
    
    private func setupUI() {
        
        self.view.backgroundColor = UIColor.systemBackground
        self.view.addSubview(map)
        
    }
    
    private func setupConstraints() {
        
        let constraints: [NSLayoutConstraint] = [
            map.topAnchor.constraint(equalTo: self.view.topAnchor),
            map.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            map.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            map.bottomAnchor.constraint(equalTo: self.view.bottomAnchor)
        ]
        
        NSLayoutConstraint.activate(constraints)
        
    }
    
    // MARK: - Map View -
    
    private func setupMap() {
        
        self.map.delegate = self
        self.map.mapType = .mutedStandard
        self.map.showsUserLocation = true
        self.map.showsBuildings = false
        self.map.pointOfInterestFilter = .none
        
        let region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 51.451667, longitude: 6.626389),
            span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
        )
        
        self.map.setRegion(region, animated: true)
        
    }
    
    // MARK: - MKMapViewDelegate
    
    public func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        
        let marker: MKAnnotationView
        switch annotation {
        case is MKClusterAnnotation:
            marker = mapView.dequeueReusableAnnotationView(withIdentifier: AnnotationIdentifier.cluster)
                ?? ClusterAnnotationView(annotation: nil, reuseIdentifier: AnnotationIdentifier.cluster)
            marker.collisionMode = .circle
        case is Entry:
            marker = mapView.dequeueReusableAnnotationView(withIdentifier: AnnotationIdentifier.entry)
                ?? EntryAnnotationView(annotation: nil, reuseIdentifier: AnnotationIdentifier.entry)
        case is Camera:
            marker = mapView.dequeueReusableAnnotationView(withIdentifier: AnnotationIdentifier.camera)
                ?? CameraAnnotationView(annotation: nil, reuseIdentifier: AnnotationIdentifier.camera)
        case is PetrolStationViewModel:
            marker = mapView.dequeueReusableAnnotationView(withIdentifier: AnnotationIdentifier.petrolStation)
                ?? PetrolStationAnnotationView(annotation: nil, reuseIdentifier: AnnotationIdentifier.petrolStation)
        default:
            return nil
        }
        marker.annotation = annotation
        if let location = annotation as? Location {
            configure(marker, for: location, selected: location === container?.selectedLocation)
        }
        return marker
    }

    public func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        
        guard !isSelectingLocation, let annotation = view.annotation,
              mapView.selectedAnnotations.contains(where: { $0 === annotation }) else { return }
        if let location = view.annotation as? Location {
            if container?.selectedLocation === location { return }
            container?.showLocation(location)
        } else if let cluster = view.annotation as? MKClusterAnnotation,
                  let locations = cluster.memberAnnotations as? [Location] {
            container?.showCluster(locations, at: cluster.coordinate)
        }
    }

    private func configure(_ marker: MKAnnotationView, for location: Location, selected: Bool) {
        marker.clusteringIdentifier = selected ? nil : AnnotationIdentifier.cluster
        marker.displayPriority = selected ? .required : (location is Camera ? .defaultLow : .defaultHigh)
        marker.zPriority = selected ? .max : .defaultUnselected
    }

    public func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) {
        // A result outside the viewport only gets a marker once the map has moved to it.
        guard let location = container?.selectedLocation,
              views.contains(where: { $0.annotation === location }),
              !mapView.selectedAnnotations.contains(where: { $0 === location }) else { return }
        mapView.selectAnnotation(location, animated: false)
    }

    func selectLocation(_ location: Location, animated: Bool) {
        isSelectingLocation = true
        defer { isSelectingLocation = false }
        if let marker = map.view(for: location), marker.isSelected {
            configure(marker, for: location, selected: true)
        } else {
            // MapKit decides which markers to cluster as it adds them. Reinsert a search or group result
            // with clustering disabled, even when two places have exactly the same coordinates.
            map.removeAnnotation(location)
            map.addAnnotation(location)
            map.selectAnnotation(location, animated: animated)
        }
    }

    func restoreClustering(for location: Location) {
        if let marker = map.view(for: location) { configure(marker, for: location, selected: false) }
    }

    func center(_ coordinate: CLLocationCoordinate2D, above panel: UIView, animated: Bool) {
        var viewport = map.safeAreaLayoutGuide.layoutFrame
        let frame = panel.convert(panel.bounds, to: map)
        // A 400-point side sheet can extend past the midpoint of a landscape phone.
        // The space beside it is still wide enough for the pin and its label.
        if frame.width > viewport.width * 0.75 {
            viewport.size.height = max(0, frame.minY - viewport.minY)
        } else if frame.midX < viewport.midX {
            viewport.origin.x = frame.maxX
            viewport.size.width = map.safeAreaLayoutGuide.layoutFrame.maxX - frame.maxX
        } else {
            viewport.size.width = frame.minX - viewport.minX
        }
        guard viewport.height > 64, viewport.width > 64 else {
            map.setCenter(coordinate, animated: animated)
            return
        }
        // Move the camera by the sheet's screen-space offset, keeping zoom and heading.
        let center = map.convert(map.centerCoordinate, toPointTo: map)
        let point = map.convert(coordinate, toPointTo: map)
        let target = CGPoint(x: point.x + center.x - viewport.midX, y: point.y + center.y - viewport.midY)
        map.setCenter(map.convert(target, toCoordinateFrom: map), animated: animated)
    }

    // MARK: - Public Methods
    
    public func addLocation(_ location: Location) {
        
        self.locations.append(location)
        
        DispatchQueue.main.async {
            self.map.addAnnotation(location)
        }
        
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}

extension MapViewController: EntryDatasource, CameraDatasource, PetrolDatasource {
    
    func didReceiveEntries(_ entries: [Entry]) {
        
        DispatchQueue.main.async {
            self.map.removeAnnotations(self.locations.filter { $0 is Entry })
            self.locations = self.locations.filter { !($0 is Entry) }
            self.locations.append(contentsOf: entries as [Entry])
            self.map.addAnnotations(entries)
        }
        
    }
    
    func didReceiveCameras(_ cameras: [Camera]) {
        
        DispatchQueue.main.async {
            self.map.removeAnnotations(self.locations.filter { $0 is Camera })
            self.locations = self.locations.filter { !($0 is Camera) }
            self.locations.append(contentsOf: cameras as [Camera])
            self.map.addAnnotations(cameras)
        }
        
    }
    
    func didReceivePetrolStations(_ petrolStations: [PetrolStationViewModel]) {
        
        DispatchQueue.main.async {
            self.map.removeAnnotations(self.locations.filter { $0 is PetrolStationViewModel })
            self.locations = self.locations.filter { !($0 is PetrolStationViewModel) }
            self.locations.append(contentsOf: petrolStations as [PetrolStationViewModel])
            self.map.addAnnotations(petrolStations)
        }
        
    }
    
}

#Preview {
    MapViewController()
}
