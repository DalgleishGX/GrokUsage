import SwiftUI

struct SettingsView: View {
    @Bindable var store: UsageStore

    var body: some View {
        Form {
            Section("Account") {
                Button("Sign in to Grok") {
                    store.showSignIn()
                }
                Button("Open Usage Page") {
                    store.openUsagePage()
                }
            }

            Section("General") {
                Toggle("Open at Login", isOn: Binding(
                    get: { store.launchAtLogin },
                    set: { store.setLaunchAtLogin($0) }
                ))
            }
        }
        .formStyle(.grouped)
        .frame(width: 420, height: 220)
        .padding()
    }
}
