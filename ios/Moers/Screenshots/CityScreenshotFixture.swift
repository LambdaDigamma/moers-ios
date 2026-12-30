#if DEBUG && targetEnvironment(simulator)
import Contacts
import Core
import Events
import FactoryKit
import Foundation
import FuelFeature
import MapKit
import NewsFeature
import ParkingFeature
import RubbishFeature

/// The capture tool installs the same data and photos on every simulator.
@MainActor
struct CityScreenshotFixture: Decodable {
    let city: String
    let now: Date
    let events: [ScreenshotEvent]
    let news: [ScreenshotArticle]
    let stations: [ScreenshotStation]
    let parking: [ScreenshotParkingArea]
    let pickups: [RubbishPickupItem]

    private static let directory: URL = {
        guard let path = ProcessInfo.processInfo.environment["CITY_SCREENSHOT_DIRECTORY"] else {
            fatalError("Missing city screenshot directory")
        }
        return URL(fileURLWithPath: path, isDirectory: true)
    }()

    static let current: CityScreenshotFixture? = {
        guard LaunchArgumentsHandler.isSnapshotting(),
              UserDefaults.standard.string(forKey: "CityCapture") != nil else { return nil }

        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let data = try Data(contentsOf: directory.appending(path: "de-DE.json"))
            return try decoder.decode(Self.self, from: data)
        } catch {
            fatalError("Invalid city screenshot data: \(error)")
        }
    }()

    func registerServices() {
        let address = CNMutablePostalAddress()
        address.city = city
        let place = MKPlacemark(coordinate: CoreSettings.regionCenter, postalAddress: address)
        let geocoder = StaticGeocodingService(defaultPlacemark: place)
        Container.shared.geocodingService.register { geocoder }

        registerFuel()
        registerParking()
        registerRubbish()
        registerEvents()
        registerNews()
    }

    private func registerFuel() {
        let fuel = StaticPetrolService(petrolType: .diesel)
        fuel.loadPetrolStations = {
            stations.enumerated().map { index, sample in
                let station = PetrolStation.stub(withID: String(index))
                station.name = "\(sample.brand) \(city)"
                station.brand = sample.brand
                station.street = sample.street
                station.place = city
                station.price = sample.price
                station.diesel = sample.price
                return station
            }
        }
        Container.shared.petrolService.register { fuel }
    }

    private func registerParking() {
        let garages = StaticParkingService()
        garages.retrieveParkingAreas = {
            parking.enumerated().compactMap { index, area in
                guard let latitude = area.latitude, let longitude = area.longitude else { return nil }
                return ParkingArea(
                    id: index + 1,
                    name: area.name,
                    location: Point(latitude: latitude, longitude: longitude),
                    capacity: area.capacity,
                    occupiedSites: area.capacity - area.free,
                    updatedAt: Date(timeIntervalSinceNow: -area.secondsAgo)
                )
            }
        }
        Container.shared.parkingService.register { garages }
    }

    private func registerRubbish() {
        let street = RubbishCollectionStreet(
            id: 1, street: city, residualWaste: 1, organicWaste: 1,
            paperWaste: 1, yellowBag: 1, greenWaste: 1, sweeperDay: ""
        )
        let rubbish = StaticRubbishService(
            rubbishStreet: street, remindersEnabled: true, reminderHour: 20, reminderMinute: 0
        )
        rubbish.pickupItems = pickups
        Container.shared.rubbishService.register { rubbish }
    }

    private func registerEvents() {
        let calendar = StaticEventService(events: .success(events.enumerated().map { index, event in
            Event(
                id: index + 1, name: event.name, startDate: event.start, endDate: event.end,
                category: event.category,
                image: event.photo.map { Self.directory.appending(path: "photos/\($0).jpg") },
                extras: EventExtras(location: event.venue, place: city)
            )
        }))
        Container.shared.eventService.register { calendar }
    }

    private func registerNews() {
        let items = news.enumerated().map { index, article in
            article.rssItem(id: index, directory: Self.directory)
        }.joined()
        let feed = StaticNewsService(rss: """
            <rss version="2.0"><channel><title>Mein Moers</title>
            <link>https://mein-moers.example/</link><description>Neues aus Moers</description>
            \(items)
            </channel></rss>
            """)
        Container.shared.newsService.register { feed }
    }
}
#endif
