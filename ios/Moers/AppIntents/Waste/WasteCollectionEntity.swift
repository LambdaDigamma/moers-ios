import AppIntents
import CoreTransferable
import Foundation
import RubbishFeature

/// A result belongs to the current household and schedule. Never persist a street or a pickup UUID.
struct WasteCollectionEntity: TransientAppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Waste Collection"

    @Property(title: "Collection Date", description: "Collection day for the saved street in Moers local time.") var date: Date
    @Property(title: "Waste Types", description: "Types of waste collected on that day that match the filter.") var types: [WasteKind]

    init() {}

    init(date: Date, types: [WasteKind]) {
        self.date = date
        self.types = types
    }

    var name: String {
        types.map { String(localized: $0.localizedStringResource) }.formatted(.list(type: .and))
    }

    var day: String {
        var style = Date.FormatStyle().weekday(.wide).day().month(.wide)
        style.timeZone = RubbishPickupItem.collectionCalendar.timeZone
        return date.formatted(style)
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(day)", image: .init(systemName: "trash"))
    }
}

extension WasteCollectionEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (collection: Self) in "\(collection.day) · \(collection.name)" }
    }
}
