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
        let calendar = RubbishPickupItem.collectionCalendar
        let today = calendar.startOfDay(for: now)
        let requested = day.map { calendar.startOfDay(for: $0) }
        var dates: [Date: Set<WasteKind>] = [:]
        for item in items {
            let date = calendar.startOfDay(for: item.date)
            let kind = WasteKind(item.type)
            guard date >= today, requested == nil || date == requested, type == nil || kind == type else { continue }
            dates[date, default: []].insert(kind)
        }
        return dates.keys.sorted().map { date in
            WasteCollectionEntity(date: date, types: WasteKind.allCases.filter { dates[date]?.contains($0) == true })
        }
    }
}
