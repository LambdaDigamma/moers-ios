import Foundation

/// A collection day in Moers, shared by Shortcuts and the Lock Screen.
nonisolated public struct RubbishCollectionDay: Sendable {
    public let date: Date
    public let types: [RubbishWasteType]

    public static func upcoming(in items: [RubbishPickupItem], from now: Date) -> [Self] {
        let calendar = RubbishPickupItem.collectionCalendar
        let today = calendar.startOfDay(for: now)
        var dates: [Date: Set<RubbishWasteType>] = [:]
        for item in items where item.date >= today {
            dates[calendar.startOfDay(for: item.date), default: []].insert(item.type)
        }
        return dates.sorted { $0.key < $1.key }.map { day, types in
            Self(date: day, types: RubbishWasteType.allCases.filter(types.contains))
        }
    }
}
