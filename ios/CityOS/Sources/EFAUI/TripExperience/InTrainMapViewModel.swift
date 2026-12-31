//
//  InTrainMapViewModel.swift
//  
//
//  Created by Lennart Fischer on 27.12.22.
//

import Observation
import Combine
import CoreLocation
import Core
import FactoryKit
import EFAAPI
import MapKit

@Observable
public class InTrainMapViewModel: StandardViewModel {
    
    public var currentSpeed: String?
    public var currentPlace: String?
    
    public var polyline: DataState<[MKPolyline], Error> = .loading
    public var points: DataState<[RouteStationAnnotation], Error> = .loading
    
    @ObservationIgnored @LazyInjected(\.geocodingService) var geocodingService
    @ObservationIgnored @LazyInjected(\.transitService) var transitService
    
    @ObservationIgnored
    private let locationObject: CoreLocationObject
    @ObservationIgnored
    private var locationTask: Task<Void, Never>?
    
    public init(locationObject: CoreLocationObject = CoreLocationObject()) {
        self.locationObject = locationObject
        super.init()
    }

    nonisolated deinit {
        locationTask?.cancel()
    }
    
    public func load(line: String) async {
        guard !Task.isCancelled else { return }
        do {
            let request = try await transitService.geoObject(lines: [line])

            let items = request.geoObjectRequest.geoObject.geoObjectLineResponse.lineItemList.lineItems
            guard !Task.isCancelled else { return }
            polyline = .success(items.flatMap { $0.toPolyline() })
            points = .success(items.flatMap(\.points).stationVisits.map(RouteStationAnnotation.init(point:)))
        } catch {
            guard !Task.isCancelled else { return }
            self.polyline = .error(error)
            self.points = .error(error)
        }
    }

    func load(departure: DepartureRow, station: Station.ID?) async -> [ITDPoint] {
        let id = departure.id
        if !departure.isCancelled, let station, let tripCode = id.trip, let scheduled = id.scheduled,
           let sequence = try? await transitService.stopSequence(line: id.line, tripCode: tripCode, stop: station, scheduled: scheduled) {
            guard !Task.isCancelled else { return [] }
            let calls = sequence.stops
            if calls.count > 1 {
                let coordinates = sequence.coordinates
                polyline = .success(coordinates.count > 1 ? [MKPolyline(coordinates: coordinates, count: coordinates.count)] : [])
                points = .success(calls.map(RouteStationAnnotation.init(point:)))
                return calls
            }
        }

        // A cancelled or incomplete service can still offer an untimed map of the whole line.
        await load(line: id.line)
        return []
    }

    public func start() {
        guard locationTask == nil else { return }
        
        locationObject
            .locationPublisher()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] (location: CLLocation?) in
                
                if location?.speedAccuracy != nil, let speed = location?.speed, speed > 0 {
                    
                    let measurement = Measurement(value: speed, unit: UnitSpeed.metersPerSecond)
                    self?.currentSpeed = "\(measurement.converted(to: .kilometersPerHour).formatted())"
                    
                }
                
            }
            .store(in: &cancellables)
        
        locationObject.beginUpdates(.authorizedWhenInUse)
        
        locationTask = Task { [weak self] in
            let timerStream = Timer.publish(every: 30, on: .main, in: .common)
                .autoconnect()
                .values

            for await _ in timerStream {
                guard !Task.isCancelled else { return }
                guard let location = self?.locationObject.location,
                      let geocodingService = self?.geocodingService else { continue }
                do {
                    let placemark = try await geocodingService.placemark(from: location)
                    guard !Task.isCancelled else { return }
                    self?.currentPlace = placemark.locality
                } catch {
                    guard !Task.isCancelled else { return }
                }
            }
        }
    }

    public func stop() {
        locationTask?.cancel()
        locationTask = nil
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
        locationObject.endUpdates()
        
    }
    
}
