//
//  VenueDetailViewModel.swift
//  moers festival
//
//  Created by Lennart Fischer on 07.05.22.
//  Copyright © 2022 Code for Niederrhein. All rights reserved.
//

import Core
import Foundation
import Events
import FactoryKit
import Combine
import MapKit
import CoreLocation
import Observation

@Observable
public class VenueDetailViewModel: StandardViewModel {
    
    @ObservationIgnored var onChange: (() -> Void)?
    private let placeID: Place.ID
    
    var name: String
    var subtitle: String
    
    var addressLine1: String?
    var addressLine2: String?
    
    var point: Point?
    
    
    var phone: String?
    var website: URL?
    
    var mapItem: MKMapItem?
    
    var events: [EventListItemViewModel] = []

    /// The venue's picture, when the festival has one.
    var picture: ContentImage?
    
    private let eventRepository: EventRepository
    @ObservationIgnored private let venuePictures: VenuePictureStore
    @ObservationIgnored private var enrichmentTask: Task<Void, Never>?
    private var enrichmentSignature: String?
    
    public init(placeID: Place.ID, initialPlace: Place? = nil) {
        self.placeID = placeID
        self.name = ""
        self.subtitle = ""
        self.eventRepository = Container.shared.eventRepository()
        self.venuePictures = Container.shared.venuePictureStore()
        super.init()
        self.setupListener()
        if let initialPlace { updatePlace(initialPlace) }
    }

    func updatePlace(_ place: Place) {
        name = place.name
        subtitle = [place.streetName, place.streetNumber].compactMap { $0 }.joined(separator: " ")
        addressLine1 = place.streetName.map { _ in subtitle }
        addressLine2 = place.postalTown.map { town in
            [place.postalCode, town].compactMap { $0 }.joined(separator: " ")
        }
        point = Point(latitude: place.lat, longitude: place.lng)
        phone = place.phone.nilIfEmpty
        website = place.url.flatMap { URL(string: $0) }.flatMap { ($0.scheme == "http" || $0.scheme == "https") ? $0 : nil }
        refreshMapKitEnrichment()
        onChange?()
        loadPicture()
    }

    /// Reads the picture stored with the venue; program refreshes and venue loads store it.
    private func loadPicture() {
        Task { [weak self, venuePictures, placeID] in
            let picture = await venuePictures.content(of: placeID)
            guard let self, picture != self.picture else { return }
            self.picture = picture
            self.onChange?()
        }
    }
    
    nonisolated deinit {
        enrichmentTask?.cancel()
    }
    
    public func setupListener() {
        
        eventRepository.store
            .observeEvents(for: self.placeID)
            .receive(on: DispatchQueue.main)
            .sink { (completion: Subscribers.Completion<Error>) in
                
            } receiveValue: { [weak self] (events: [EventRecord]) in
                guard let self else { return }
                
                self.events = events
                    .map { $0.toBase() }
                    .map({ (event: Event) in
                        return EventListItemViewModel(
                            eventID: event.id,
                        title: event.name,
                        startDate: event.startDate,
                        endDate: event.endDate,
                        location: event.place?.name,
                        media: event.mediaCollections.getFirstMedia(for: "header"),
                        isOpenEnd: event.extras?.openEnd ?? false,
                        scheduleDisplayMode: event.scheduleDisplayMode
                    )
                })
                
                self.onChange?()
            }
            .store(in: &cancellables)
        
    }
    
    func refreshMapKitEnrichment() {
        
        guard VenueLookAroundConfiguration.isEnabled else {
            mapItem = nil
            enrichmentSignature = nil
            enrichmentTask?.cancel()
            return
        }
        
        guard let point, point.latitude != 0, point.longitude != 0 else {
            mapItem = nil
            enrichmentSignature = nil
            enrichmentTask?.cancel()
            return
        }
        
        let venueName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let addressLine1 = addressLine1?.trimmingCharacters(in: .whitespacesAndNewlines)
        let addressLine2 = addressLine2?.trimmingCharacters(in: .whitespacesAndNewlines)
        let signature = [
            venueName,
            addressLine1 ?? "",
            addressLine2 ?? "",
            "\(point.latitude)",
            "\(point.longitude)"
        ].joined(separator: "|")
        
        guard signature != enrichmentSignature else { return }
        
        enrichmentSignature = signature
        enrichmentTask?.cancel()
        
        let coordinate = point.toCoordinate()
        
        enrichmentTask = Task { [weak self] in
            let mapItem = await Self.resolveMapItem(
                venueName: venueName,
                addressLine1: addressLine1,
                addressLine2: addressLine2,
                coordinate: coordinate
            )
            
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
                guard let self else { return }
                self.mapItem = mapItem
            }
        }
        
    }
    
    private static func resolveMapItem(
        venueName: String,
        addressLine1: String?,
        addressLine2: String?,
        coordinate: CLLocationCoordinate2D
    ) async -> MKMapItem? {
        
        let query = [
            venueName,
            addressLine1,
            addressLine2
        ]
        .compactMap { $0?.nilIfEmpty }
        .joined(separator: ", ")
        
        guard !query.isEmpty else { return nil }
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 600,
            longitudinalMeters: 600
        )
        
        do {
            let response = try await MKLocalSearch(request: request).start()
            return response.mapItems.max { lhs, rhs in
                score(for: lhs, venueName: venueName, coordinate: coordinate) <
                score(for: rhs, venueName: venueName, coordinate: coordinate)
            }
        } catch {
            return nil
        }
        
    }
    
    private static func score(
        for mapItem: MKMapItem,
        venueName: String,
        coordinate: CLLocationCoordinate2D
    ) -> Double {
        
        let normalizedVenueName = venueName.normalizedForVenueLookup
        let normalizedCandidateName = (mapItem.name ?? "").normalizedForVenueLookup
        
        var score: Double = 0
        
        if normalizedCandidateName == normalizedVenueName {
            score += 200
        } else if normalizedCandidateName.contains(normalizedVenueName) || normalizedVenueName.contains(normalizedCandidateName) {
            score += 120
        }
        
        let venueLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let candidateLocation = CLLocation(
            latitude: mapItem.placemark.coordinate.latitude,
            longitude: mapItem.placemark.coordinate.longitude
        )
        
        let distancePenalty = venueLocation.distance(from: candidateLocation) / 10
        
        return score - distancePenalty
    }
    
}

private extension Optional where Wrapped == String {
    var nilIfEmpty: String? {
        guard let value = self?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        
        return value
    }
}

private extension String {
    var normalizedForVenueLookup: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .replacingOccurrences(of: "[^a-z0-9]+", with: "", options: .regularExpression)
    }
}
