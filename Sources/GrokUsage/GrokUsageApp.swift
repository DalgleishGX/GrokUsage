import SwiftUI

@main
struct GrokUsageApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = UsageStore.shared

    var body: some Scene {
        Window("Grok Usage", id: "main") {
            UsageWindow(store: store)
                .onAppear { store.start() }
        }
        .defaultSize(width: 360, height: 420)
        .windowResizability(.contentSize)
        .windowToolbarStyle(.automatic)
        .restorationBehavior(.disabled)

        Settings {
            SettingsView(store: store)
        }

        MenuBarExtra {
            MenuContent(store: store)
        } label: {
            HStack(spacing: 4) {
                GrokLogoView(size: 15)
                Text(store.menuTitle)
            }
        }
        .menuBarExtraStyle(.window)
    }
}
