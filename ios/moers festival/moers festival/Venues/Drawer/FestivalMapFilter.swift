import Foundation

nonisolated enum FestivalMapFilter: String, CaseIterable {
    case all, venues, booths, food

    var title: String {
        switch self {
        case .all: String(localized: "All")
        case .venues: String(localized: "Venues")
        case .booths: String(localized: "Booths")
        case .food: String(localized: "Food")
        }
    }

    var symbol: String {
        switch self {
        case .all: "map"
        case .venues: "music.mic"
        case .booths: "bag"
        case .food: "fork.knife"
        }
    }
}
