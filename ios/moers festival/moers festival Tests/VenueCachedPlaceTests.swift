import Events
import XCTest
@testable import moers_festival

@MainActor
final class VenueCachedPlaceTests: XCTestCase {
    func testCachedPlaceShowsHeaderAndLocationBeforeRemoteLoad() async {
        let place = Place.stub(withID: 1)
        let model = VenueDetailViewModel(placeID: place.id, initialPlace: place)
        XCTAssertTrue(model.events.isEmpty)
        XCTAssertEqual(model.name, "Festivalhalle")
        XCTAssertEqual(model.subtitle, "Filderstraße 142")
        XCTAssertEqual(model.addressLine1, "Filderstraße 142")
        XCTAssertEqual(model.addressLine2, "47447 Moers")
        XCTAssertEqual(model.point?.latitude, place.lat)
        XCTAssertEqual(model.point?.longitude, place.lng)
    }
}
