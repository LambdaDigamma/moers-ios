import Foundation

enum TransitLocationSearchMode {
    case departure
    case arrival
    case departuresBoard

    var title: String {
        switch self {
        case .departure: String(localized: "Choose starting point", bundle: .module)
        case .arrival: String(localized: "Choose destination", bundle: .module)
        case .departuresBoard: String(localized: "Choose stop", bundle: .module)
        }
    }
}
