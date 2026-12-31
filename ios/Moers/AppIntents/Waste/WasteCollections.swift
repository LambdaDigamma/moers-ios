import FactoryKit
import Foundation
import RubbishFeature

enum WasteCollections {
    static func load(type: WasteKind?, on day: Date? = nil) async throws -> [WasteCollectionEntity] {
        let service = Container.shared.rubbishService()
        guard service.isEnabled, let street = service.rubbishStreet else { throw CityIntentError.setupWaste }
        let items = try await CityIntentError.loading {
            do {
                return try await service.loadRubbishPickupItems(for: street)
            } catch RubbishLoadingError.noStreetConfigured {
                throw CityIntentError.setupWaste
            } catch RubbishLoadingError.noYearData {
                throw CityIntentError.noSchedule
            }
        }
        return group(items, type: type, day: day, now: Date())
    }

    nonisolated static func group(
        _ items: [RubbishPickupItem], type: WasteKind?, day: Date?, now: Date
    ) -> [WasteCollectionEntity] {
        let requested = day.map { RubbishPickupItem.collectionCalendar.startOfDay(for: $0) }
        return RubbishCollectionDay.upcoming(in: items, from: now).compactMap { collection in
            guard requested == nil || requested == collection.date else { return nil }
            let kinds = collection.types.map(WasteKind.init).filter { type == nil || type == $0 }
            guard !kinds.isEmpty else { return nil }
            return WasteCollectionEntity(date: collection.date, types: kinds)
        }
    }
}
