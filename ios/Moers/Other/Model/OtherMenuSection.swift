import Foundation

nonisolated enum OtherMenuSection: CaseIterable, Hashable {
    case services
    case preferences
    case information
    case legal
    #if DEBUG
    case debug
    #endif

    var title: String? {
        switch self {
        case .services, .preferences: nil
        case .information: String(localized: "Info")
        case .legal: String(localized: "Legal")
        #if DEBUG
        case .debug: "Debug"
        #endif
        }
    }

    @MainActor var items: [OtherMenuItem] {
        switch self {
        case .services:
            FeatureFlags.radioBuergerfunkEnabled ? [.radio, .trip, .addEntry] : [.trip, .addEntry]
        case .preferences: [.settings, .shortcuts]
        case .information: [.about, .feedback]
        case .legal: [.terms, .privacy, .licences]
        #if DEBUG
        case .debug: [.notifications]
        #endif
        }
    }
}
