import SwiftUI
import AppKit

@main
struct DevMenuBarApp: App {
    @StateObject private var brewMonitor = BrewMonitor()
    @StateObject private var npmMonitor = NpmMonitor()

    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(brewMonitor: brewMonitor, npmMonitor: npmMonitor)
        } label: {
            MenuBarLabelView(brewMonitor: brewMonitor, npmMonitor: npmMonitor)
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(brewMonitor: brewMonitor, npmMonitor: npmMonitor)
        }
    }
}
