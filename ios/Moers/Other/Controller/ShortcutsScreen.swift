import AppIntents
import FactoryKit
import RubbishFeature
import SwiftUI

struct ShortcutsScreen: View {
    let showSettings: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var showShortcutsUnavailable = false
    @State private var isCitizen = true
    @State private var needsWasteSetup = false

    var body: some View {
        List {
            SwiftUI.Section {
                if #available(iOS 27.3, *) {
                    // ShortcutsLink omits the app name and lands in the library on 27.3.
                    Button("Create Shortcut", systemImage: "plus.circle.fill", action: createShortcut)
                        .accessibilityIdentifier("Shortcuts.open")
                } else {
                    ShortcutsLink()
                        .accessibilityLabel("Open Mein Moers in Shortcuts")
                        .accessibilityIdentifier("Shortcuts.open")
                        .frame(maxWidth: .infinity)
                }
                if isCitizen && needsWasteSetup {
                    Button("Set up waste collection in Settings", systemImage: "gearshape", action: showSettings)
                        .accessibilityIdentifier("Shortcuts.wasteSettings")
                }
            } header: {
                Text("Custom Shortcuts")
            } footer: {
                if isCitizen {
                    Text("Choose Mein Moers from the app list as you edit. Try creating a reminder for the next waste collection.")
                } else {
                    Text("Choose Mein Moers from the app list as you edit. Try finding a stop and checking its next departures.")
                }
            }

            SwiftUI.Section {
                phrase("Find parking with Mein Moers", icon: "parkingsign.circle.fill", color: .blue)
                phrase("Find events with Mein Moers", icon: "calendar", color: .red)
                if isCitizen {
                    phrase("When is the next waste collection in Mein Moers", icon: "trash.fill", color: .green)
                } else {
                    phrase("Find a place with Mein Moers", icon: "mappin.circle.fill", color: .green)
                }
                phrase("Check departures with Mein Moers", icon: "bus.fill", color: .teal)
                phrase("Compare fuel prices with Mein Moers", icon: "fuelpump.fill", color: .orange)
                phrase("Read the headlines from Mein Moers", icon: "newspaper.fill", color: .indigo)
            } header: {
                Text("Ask Siri")
            }
        }
        .alert("Shortcuts Unavailable", isPresented: $showShortcutsUnavailable) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Install the Shortcuts app from Apple to create a shortcut.")
        }
        .onAppear {
            isCitizen = UserManager.shared.user.type == .citizen
            let service = Container.shared.rubbishService()
            needsWasteSetup = !service.isEnabled || service.rubbishStreet == nil
        }
    }

    private func createShortcut() {
        guard let editor = URL(string: "shortcuts://create-shortcut") else { return }
        openURL(editor) { accepted in
            showShortcutsUnavailable = !accepted
        }
    }

    private func phrase(_ text: LocalizedStringResource, icon: String, color: Color) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: icon)
                .foregroundStyle(color)
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    NavigationStack {
        ShortcutsScreen(showSettings: {})
            .navigationTitle("Siri & Shortcuts")
    }
}
