import AppIntents
import Core
import CoreLocation
import CoreSpotlight
import EFAAPI
import Events
import FactoryKit
import FuelFeature
import GeoToolbox
import MapFeature
import NewsFeature
import UIKit
import XCTest
@testable import Moers

@MainActor
final class CityIntentIntegrationTests: XCTestCase {
    func testUnconfiguredFuelServiceLeavesOtherActionsAvailable() async throws {
        let original = Container.shared.petrolService()
        defer { Container.shared.petrolService.register { original } }
        let service = DefaultPetrolService(apiKey: "")
        Container.shared.petrolService.register { service }
        do {
            _ = try await FindFuelPricesIntent().perform()
            XCTFail("An unconfigured service must not supply a price")
        } catch CityIntentError.fuelUnavailable {}
        let stops = try await TransitStopEntity.defaultQuery.suggestedEntities()
        XCTAssertFalse(stops.isEmpty)
    }

    func testRankingAndSinglePriceRespectTheSavedGradeAndExplicitChoice() async throws {
        let original = Container.shared.petrolService()
        defer { Container.shared.petrolService.register { original } }
        let service = StaticPetrolService(petrolType: .e10)
        service.loadPetrolStations = {
            let first = PetrolStation.stub(withID: "one")
            first.diesel = 1.569
            first.e10 = 1.639
            let second = PetrolStation.stub(withID: "two")
            second.diesel = 1.599
            second.e10 = 1.619
            let closed = PetrolStation.stub(withID: "closed")
            closed.e10 = 1.519
            closed.isOpen = false
            return [first, closed, second]
        }
        Container.shared.petrolService.register { service }
        let find = FindFuelPricesIntent()
        find.limit = 1
        let ranked = try await find.perform()
        XCTAssertEqual(ranked.value?.map(\.id), ["two"])
        let get = GetFuelPriceIntent()
        get.station = try XCTUnwrap(ranked.value?.first)
        let saved = try await get.perform()
        XCTAssertEqual(saved.value, 1.619)
        get.grade = .diesel
        let other = try await get.perform()
        XCTAssertEqual(other.value, 1.599)
        get.grade = .superE5
        do {
            _ = try await get.perform()
            XCTFail("An unavailable grade must not return the default price")
        } catch CityIntentError.noFuelPrice {}
        XCTAssertEqual(service.petrolType, .e10)
    }

    func testEventActionCombinesDateSearchAndFreeAdmission() async throws {
        let now = Date()
        let tomorrow = try XCTUnwrap(Calendar.moers.date(byAdding: .day, value: 1, to: now))
        let free = EventExtras(isFree: true)
        let events = [
            Event(id: 1, name: "Sommermarkt", startDate: now, extras: free),
            Event(id: 2, name: "Abendmarkt", startDate: tomorrow),
            Event(id: 3, name: "Bücherbörse", startDate: tomorrow, extras: free),
            Event(id: 4, name: "Trödelmarkt", startDate: tomorrow, extras: free)
        ]
        CityEventQuery.update(events)
        defer { CityEventQuery.update([]) }
        let action = FindCityEventsIntent()
        action.search = "markt"
        action.period = .tomorrow
        action.freeOnly = true
        let result = try await action.perform()
        XCTAssertEqual(result.value?.map(\.id), [4])
        action.freeOnly = false
        let all = try await action.perform()
        XCTAssertEqual(all.value?.map(\.id), [2, 4])
        action.date = now
        let specificDay = try await action.perform()
        XCTAssertEqual(specificDay.value?.map(\.id), [1])
    }

    func testSpotlightHidesUnpublishedScheduleAndExpiresAtLocalMidnight() async throws {
        guard #available(iOS 18, *) else { throw XCTSkip("Requires indexed entities") }
        let starts = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-03-29T01:00:00Z"))
        let expires = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-03-29T22:00:00Z"))
        let event = Event(id: 43, name: "Vorschau", startDate: starts, extras: EventExtras(scheduleDisplay: .hidden))
        let item = CityEventEntity(event).searchableItem
        XCTAssertEqual(item.attributeSet.title, "Vorschau")
        XCTAssertNil(item.attributeSet.startDate)
        XCTAssertNil(item.attributeSet.endDate)
        XCTAssertEqual(item.expirationDate, expires)
    }

    func testPlaceOnScreenAndInSearchHasTheSameIDAndAddress() async throws {
        guard #available(iOS 18.4, *) else { throw XCTSkip("Requires UIKit App Intents support") }
        let entry = Entry(
            id: 42, name: "Bücherei", street: "Musterstraße", houseNumber: "2",
            postcode: "47441", place: "Moers", lat: 51.45, lng: 6.62
        )
        let place = try XCTUnwrap(CityPlaceEntity(entry))
        let detail = UIViewController()
        CityMapIntents.configureDetail(for: entry, detail: detail, userInitiated: false)
        XCTAssertEqual(detail.view.appEntityIdentifier, EntityIdentifier(for: CityPlaceEntity.self, identifier: place.id))
        XCTAssertEqual(place.searchableItem.attributeSet.contentDescription, "Musterstraße 2, 47441 Moers")
        XCTAssertEqual(place.searchableItem.attributeSet.latitude?.doubleValue, 51.45)
        entry.isValidated = false
        let draft = UIViewController()
        CityMapIntents.configureDetail(for: entry, detail: draft, userInitiated: false)
        XCTAssertNil(draft.view.appEntityIdentifier)
    }

    func testPlaceQueryResolvesTheCurrentRecordAndRejectsOtherSourcesAndDrafts() async throws {
        let entry = Entry(
            id: 8, name: "Leseraum", street: "Markt", houseNumber: "1",
            postcode: "47441", place: "Moers", lat: 51.45, lng: 6.62
        )
        entry.tags = ["Lesen"]
        let original = try XCTUnwrap(CityPlaceQuery.update([entry, entry]).first)
        defer { _ = CityPlaceQuery.update([]) }
        let query = CityPlaceEntity.defaultQuery
        let matches = try await query.entities(matching: "Lesen Markt")
        XCTAssertEqual(matches.map(\.id), ["entry:8"])
        entry.name = "Bibliothek"
        _ = CityPlaceQuery.update([entry])
        let updated = try await query.entities(for: ["location:8", original.id, "entry:77"])
        XCTAssertEqual(updated.map(\.name), ["Bibliothek"])
        entry.isValidated = false
        _ = CityPlaceQuery.update([entry])
        let removed = try await query.entities(for: [original.id])
        XCTAssertTrue(removed.isEmpty)
    }

    func testPanoramaKeepsItsPublishedIDAndRejectsMissingCSVFields() async throws {
        let photo = Camera(name: "  Kastell ", location: CLLocation(latitude: 51.45, longitude: 6.62), panoID: 218)
        let entity = try XCTUnwrap(CityPanoramaEntity(photo))
        XCTAssertEqual(entity.id, 218)
        XCTAssertEqual(entity.name, "Kastell")
        photo.location = CLLocation(latitude: 0, longitude: 6.62)
        XCTAssertNil(CityPanoramaEntity(photo))
        photo.location = CLLocation(latitude: 51.45, longitude: 6.62)
        photo.id = 0
        XCTAssertNil(CityPanoramaEntity(photo))
    }

    func testOpeningHoursUseLocalWeekdayAndKeepMissingDaysSeparateFromClosures() async throws {
        let entry = Entry(
            id: 76, name: "Bibliothek", street: "Markt", houseNumber: "2",
            postcode: "47441", place: "Moers", lat: 51.45, lng: 6.62
        )
        entry.monday = " 09–13 Uhr und nach Vereinbarung "
        entry.tuesday = " "
        entry.sunday = "Geschlossen"
        entry.other = "Sonderregelung"
        let action = GetOpeningHoursIntent()
        action.place = try XCTUnwrap(CityPlaceEntity(entry))
        XCTAssertEqual(action.place.openingHours.count, 3)
        let monday = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-03-29T22:30:00Z"))
        action.date = monday
        let hours = try await action.perform()
        XCTAssertEqual(hours.value, "09–13 Uhr und nach Vereinbarung")
        action.date = monday.addingTimeInterval(-3600)
        let sunday = try await action.perform()
        XCTAssertEqual(sunday.value, "Geschlossen")
        action.date = monday.addingTimeInterval(86_400)
        do {
            _ = try await action.perform()
            XCTFail("No weekday entry must stay unknown")
        } catch CityIntentError.noOpeningHours {}
    }

    func testCityLocationReturnsCoordinatesOrPublishedAddressAndRejectsAnUnknownVenue() async throws {
        guard #available(iOS 26, *) else { throw XCTSkip("Requires GeoToolbox") }
        let locations = GetCityLocationIntent()
        let stops = try await TransitStopEntity.defaultQuery.entities(for: [20_036_308])
        let station = try XCTUnwrap(stops.first)
        XCTAssertEqual(station.latitude, 51.450029)
        locations.source = .stop
        locations.stop = station
        let bahnhof = try await locations.perform()
        XCTAssertEqual(bahnhof.value?.coordinate?.latitude, 51.450029)
        XCTAssertEqual(bahnhof.value?.commonName, "Moers Bahnhof")
        let extras = EventExtras(street: "Markt", houseNumber: "2", place: "Moers")
        locations.source = .event
        locations.event = CityEventEntity(Event(id: 1, name: "Markt", startDate: Date(), extras: extras))
        let market = try await locations.perform()
        XCTAssertEqual(market.value?.address, "Markt 2, Moers")
        locations.event = CityEventEntity(Event(id: 2, name: "Online", startDate: Date()))
        do {
            _ = try await locations.perform()
            XCTFail("An online event without a venue must not route to the city center")
        } catch CityIntentError.noLocation {}
    }

    func testWebLinkFollowsTheChosenSourceAndRejectsAnUnpublishedWebsite() async throws {
        let action = GetCityLinkIntent()
        let place = Entry(
            id: 8, name: "Kulturzentrum", street: "Markt", houseNumber: "1",
            postcode: "47441", place: "Moers", lat: 51.45, lng: 6.62
        )
        place.url = "https://example.org/kultur"
        action.source = .place
        action.place = try XCTUnwrap(CityPlaceEntity(place))
        let site = try await action.perform()
        XCTAssertEqual(site.value?.absoluteString, "https://example.org/kultur")

        action.source = .broadcast
        var show = RadioBroadcast(id: 5, uid: "1", title: "Lokal", startsAt: Date().addingTimeInterval(3600))
        action.broadcast = try XCTUnwrap(RadioBroadcastEntity(show, now: Date()))
        do {
            _ = try await action.perform()
            XCTFail("A broadcast without a website must not reuse the previous place link")
        } catch CityIntentError.noWebLink {}

        show.url = "https://example.org/sendung"
        action.broadcast = try XCTUnwrap(RadioBroadcastEntity(show, now: Date()))
        let link = try await action.perform()
        XCTAssertEqual(link.value?.absoluteString, "https://example.org/sendung")
    }

    func testRadioQueryKeepsCurrentAndUpcomingBroadcastsAndUsesPublishedIDs() async throws {
        let now = Date()
        let current = RadioBroadcast(
            id: 182, uid: "current", title: "Silvestercomedy",
            startsAt: now.addingTimeInterval(-1200), endsAt: now.addingTimeInterval(600), url: "https://moers.de/182"
        )
        let next = RadioBroadcast(
            id: 183, uid: "next", title: "Morgen", startsAt: now.addingTimeInterval(660), url: "file:///test"
        )
        let finished = RadioBroadcast(id: 179, uid: "past", title: "Gestern", startsAt: now.addingTimeInterval(-7200), endsAt: now)
        let shows = RadioBroadcastQuery.upcoming([next, current, finished, current], now: now)
        XCTAssertEqual(shows.map(\.id), [182, 183])
        XCTAssertTrue(RadioBroadcastEntity.defaultQuery.matches(shows[0], text: "comedy"))
        XCTAssertEqual(shows[0].website?.host, "moers.de")
        let page = OpenRadioBroadcastIntent()
        page.target = shows[1]
        do {
            _ = try await page.perform()
            XCTFail("Unpublished pages cannot open in Safari")
        } catch CityIntentError.noBroadcastPage {}
    }

    func testLocalNewsFiltersHeadlinesAndReturnsUsableArticleLinks() async throws {
        let original = Container.shared.newsService()
        defer { Container.shared.newsService.register { original } }
        Container.shared.newsService.register { StaticNewsService() }
        let action = GetLocalNewsIntent()
        action.search = "  kirmessonntag "
        let result = try await action.perform()
        let first = try XCTUnwrap(result.value?.first)
        XCTAssertEqual(first.link.host, "rp-online.de")
        XCTAssertTrue(first.headline.contains("Kirmessonntag"))
        let feed = try await LocalNewsEntity.defaultQuery.allEntities()
        XCTAssertGreaterThan(feed.count, 1)
        XCTAssertEqual(Set(feed.map(\.id)).count, feed.count)
        XCTAssertTrue(feed.contains { $0.id == first.id })
        let articles = try await LocalNewsEntity.defaultQuery.entities(for: [first.id])
        XCTAssertEqual(articles.map(\.headline), [first.headline])
    }

    func testDeparturesReturnTheRequestedStopAndRespectLimit() async throws {
        let original = Container.shared.transitService()
        defer { Container.shared.transitService.register { original } }
        Container.shared.transitService.register { StaticTransitService() }
        let stops = try await TransitStopEntity.defaultQuery.entities(for: [20_016_032])
        let departures = GetDeparturesIntent()
        departures.stop = try XCTUnwrap(stops.first)
        departures.limit = 1
        let result = try await departures.perform()
        XCTAssertEqual(result.value?.count, 1)
        let first = try XCTUnwrap(result.value?.first)
        XCTAssertEqual(first.stop.id, 20_016_032)
        XCTAssertEqual(first.line, "S1")
        XCTAssertEqual(first.direction, "Münster (Westf) Hbf")
        XCTAssertGreaterThan(first.departure, Date())
    }
}
