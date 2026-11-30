#if DEBUG
import SwiftUI
import UIKit
import Events
import MapKit

#Preview("Map search • UIKit") {
    let drawer = NewMapDrawerViewController()
    drawer.loadViewIfNeeded()
    drawer.updatePlaces([Place.stub(withID: 1)])
    return UINavigationController(rootViewController: drawer)
}

#Preview("Venue • UIKit") {
    UINavigationController(rootViewController: VenueDetailController(
        placeID: 1,
        initialPlace: Place.stub(withID: 1),
        loadRemoteData: false
    ))
}

#Preview("Map booth rows • UIKit") {
    let drawer = NewMapDrawerViewController()
    drawer.loadViewIfNeeded()
    let data = Data("""
    {"type":"FeatureCollection","features":[
      {"type":"Feature","id":"00000000-0000-0000-0000-000000000001",
       "properties":{"name":"Festival Café","desc":"Coffee and fresh waffles","food":1},
       "geometry":{"type":"Point","coordinates":[6.625,51.45]}},
      {"type":"Feature","id":"00000000-0000-0000-0000-000000000002",
       "properties":{"name":"Record shop","desc":"Records and festival souvenirs","food":0},
       "geometry":{"type":"Point","coordinates":[6.625,51.45]}}
    ]}
    """.utf8)
    let features = (try? MKGeoJSONDecoder().decode(data)) ?? []
    drawer.updateBooths(features.compactMap { feature in
        guard let feature = feature as? MKGeoJSONFeature else { return nil }
        return try? DorfFeature(feature: feature)
    })
    drawer.selectFilter(.booths)
    return UINavigationController(rootViewController: drawer)
}
#endif
