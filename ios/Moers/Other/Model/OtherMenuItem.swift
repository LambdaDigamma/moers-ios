import AppScaffold
import UIKit

nonisolated enum OtherMenuItem: String {
    case radio, trip, addEntry
    case settings, shortcuts
    case about, feedback
    case terms, privacy, licences
    #if DEBUG
    case notifications
    #endif
}

@MainActor
extension OtherMenuItem {
    var content: SettingsRowContentConfiguration {
        switch self {
        case .radio: row(String(localized: "Community radio"), "radio.fill", .systemPink)
        case .trip: row(String(localized: "Public Transport"), "bus.fill", .systemBlue)
        case .addEntry: row(String(localized: "Add entry"), "plus.circle.fill", .systemGreen)
        case .settings: row(String(localized: "Settings"), "gearshape.fill", .systemGray)
        case .shortcuts: row(String(localized: "Siri & Shortcuts"), "square.stack.3d.up.fill", .systemIndigo)
        case .about: row(String(localized: "About"), "info.circle.fill", .systemBlue)
        case .feedback: row(String(localized: "Feedback"), "bubble.left.and.bubble.right.fill", .systemTeal)
        case .terms: row(String(localized: "Terms and Conditions"), "doc.text.fill", .systemGray)
        case .privacy: row(String(localized: "Privacy Policy"), "hand.raised.fill", .systemBlue)
        case .licences: row(String(localized: "Licences"), "curlybraces.square.fill", .systemGray)
        #if DEBUG
        case .notifications: row("Notifications", "bell.badge.fill", .systemRed)
        #endif
        }
    }

    private func row(_ title: String, _ symbol: String, _ color: UIColor) -> SettingsRowContentConfiguration {
        .init(title: title, icon: .init(symbolName: symbol, backgroundColor: color))
    }

    var action: @MainActor (OtherCoordinator) -> Void {
        switch self {
        case .radio: { $0.showBuergerfunk() }
        case .trip: { $0.showTransportationOverview(animated: true) }
        case .addEntry: { $0.showAddEntry() }
        case .settings: { $0.showSettings() }
        case .shortcuts: { $0.showSiriShortcuts() }
        case .about: { $0.showAbout() }
        case .feedback: { $0.showFeedback() }
        case .terms: { $0.showTaC() }
        case .privacy: { $0.showPrivacy() }
        case .licences: { $0.showLicences() }
        #if DEBUG
        case .notifications: { $0.showDebugNotifications() }
        #endif
        }
    }
}
