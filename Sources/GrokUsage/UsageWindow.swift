import SwiftUI

struct UsageWindow: View {
    @Bindable var store: UsageStore

    var body: some View {
        content
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 16)
            .frame(width: 360, alignment: .leading)
            .usageWindowBackground()
            .configureMainWindowChrome()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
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
                    .help("Refresh")
                    .disabled(store.isRefreshing)
                }
                if #available(macOS 26.0, *) {
                    ToolbarSpacer(.fixed)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .signedOut:
            signedOutMessage
        case .loading:
            if let snapshot = store.lastSnapshot {
                usageDetails(snapshot, stale: true)
            } else {
                ProgressView("Checking usage…")
                    .frame(maxWidth: .infinity, minHeight: 120)
            }
        case .failed(let message):
            if let snapshot = store.lastSnapshot {
                VStack(alignment: .leading, spacing: 12) {
                    usageDetails(snapshot, stale: true)
                    Text(message)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text(message)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
            }
        case .ready(let snapshot):
            usageDetails(snapshot, stale: false)
        }
    }

    private var signedOutMessage: some View {
        Text("Sign in from Grok Usage > Settings to show weekly usage.")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func usageDetails(_ snapshot: UsageSnapshot, stale: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(Int(snapshot.usedPercent.rounded()))%")
                    .font(.system(size: 44, weight: .semibold, design: .rounded))
                Text("used")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(snapshot.remainingPercent.rounded()))% left")
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: min(snapshot.usedPercent, 100), total: 100)
                .tint(snapshot.usedPercent >= 90 ? .red : snapshot.usedPercent >= 70 ? .orange : .accentColor)

            if let plan = snapshot.planName {
                labeled("Plan", plan)
            }
            if let reset = snapshot.resetDisplay {
                labeled("Reset", reset)
            }
            if let credits = snapshot.extraCreditsText {
                labeled("Extra credits", credits)
            }

            if !snapshot.products.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("This week")
                        .font(.headline)
                    ForEach(snapshot.products) { product in
                        HStack {
                            Text(product.name)
                            Spacer()
                            Text("\(format(product.percent))%")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        ProgressView(value: min(product.percent, 100), total: 100)
                    }
                }
            }

            Text(stale ? "Showing last reading · updated \(snapshot.fetchedAt.formatted(date: .omitted, time: .shortened))" : "Updated \(snapshot.fetchedAt.formatted(date: .omitted, time: .shortened))")
                .font(.caption)
                .foregroundStyle(.tertiary)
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