import Foundation

enum LegalPage {
    case privacy
    case terms

    var url: URL {
        switch self {
        case .privacy:
            URL(string: "https://moers.app/legal/privacy")!
        case .terms:
            URL(string: "https://moers.app/legal/tac")!
        }
    }
}
