import Events
import SwiftUI
import UIKit

#Preview("City events") {
    let events = [
        Event(id: 1, name: "Museum tour: art and local history", startDate: Date(), category: "Exhibition"),
        Event(id: 2, name: "Open stage", startDate: Date().addingTimeInterval(86_400), category: "Music")
    ]
    let service = StaticEventService(events: .success(events))
    let navigation = UINavigationController(rootViewController: EventsViewController(eventService: service))
    navigation.navigationBar.prefersLargeTitles = true
    return navigation
}
