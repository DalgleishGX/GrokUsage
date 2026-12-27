import SwiftUI

struct MenuContent: View {
    @Bindable var store: UsageStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            content
        }
        .padding(12)
        .frame(width: 260)
        .configureMenuBarExtraWindow()
    }

    private var header: some View {
        HStack(spacing: 8) {
            GrokLogoView(size: 16)
            Text("Grok Usage")
                .font(.headline)
            Spacer(minLength: 0)
            Button {
                Task { await store.refresh() }
            } label: {
                if store.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .buttonStyle(.borderless)
            .help("Refresh")
            .disabled(store.isRefreshing)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .signedOut:
            Text("Sign in from Settings to show usage.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        case .loading:
            if let snapshot = store.lastSnapshot {
                usageDetails(snapshot)
            } else {
                Text("Checking usage…")
                    .foregroundStyle(.secondary)
            }
        case .failed(let message):
            if let snapshot = store.lastSnapshot {
                usageDetails(snapshot)
            } else {
                Text(message)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .ready(let snapshot):
            usageDetails(snapshot)
        }
    }

    private func usageDetails(_ snapshot: UsageSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(Int(snapshot.usedPercent.rounded()))%")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                Text("used")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(snapshot.remainingPercent.rounded()))% left")
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: min(snapshot.usedPercent, 100), total: 100)
                .tint(snapshot.usedPercent >= 90 ? .red : snapshot.usedPercent >= 70 ? .orange : .accentColor)

            if let resets = snapshot.resetDisplay {
                labeled("Reset", resets)
            }
            if let credits = snapshot.extraCreditsText {
                labeled("Extra credits", credits)
            }

            if !snapshot.products.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(snapshot.products) { product in
                        HStack {
                            Text(product.name)
                            Spacer()
                            Text("\(format(product.percent))%")
                                .foregroundStyle(.secondary)
                        }
                        .font(.callout)
                    }
                }
            }
        }
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
        }
        .font(.callout)
    }

    private func format(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }
}
