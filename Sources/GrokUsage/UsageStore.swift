import AppKit
import Foundation
import ServiceManagement
import SwiftUI

@MainActor
@Observable
final class UsageStore {
    static let shared = UsageStore()

    var state: UsageState = .loading
    var isRefreshing = false
    var launchAtLogin = SMAppService.mainApp.status == .enabled
    var lastSnapshot: UsageSnapshot?

    let session = UsageSession()
    private var refreshTask: Task<Void, Never>?
    private var signInWindow: SignInWindowController?
    private var started = false

    var menuTitle: String {
        switch state {
        case .ready(let snapshot): snapshot.menuTitle
        case .signedOut: "Sign in"
        case .loading: lastSnapshot?.menuTitle ?? "…"
        case .failed: lastSnapshot?.menuTitle ?? "!"
        }
    }

    var displayedSnapshot: UsageSnapshot? {
        if case .ready(let snapshot) = state { return snapshot }
        return lastSnapshot
    }

    private init() {
        if let saved = SnapshotStore.load() {
            lastSnapshot = saved
            state = .ready(saved)
        }
    }

    func start() {
        guard !started else { return }
        started = true
        refreshTask = Task { [weak self] in
            await self?.refresh()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                await self?.refresh()
            }
        }
    }

    func refresh() async {
        isRefreshing = true
        if displayedSnapshot == nil {
            state = .loading
        }

        do {
            switch try await session.fetchUsage() {
            case .signedOut:
                state = .signedOut
            case .ready(var snapshot):
                snapshot.products = ProductNames.remap(snapshot.products)
                lastSnapshot = snapshot
                SnapshotStore.save(snapshot)
                state = .ready(snapshot)
            case .failed(let message):
                if lastSnapshot == nil {
                    state = .failed(message)
                }
            }
        } catch {
            if lastSnapshot == nil {
                state = .failed(error.localizedDescription)
            }
        }

        isRefreshing = false
    }

    func showSignIn() {
        if signInWindow == nil {
            signInWindow = SignInWindowController(session: session) { [weak self] in
                Task { await self?.refresh() }
            }
        }
        signInWindow?.show()
    }

    func openUsagePage() {
        NSWorkspace.shared.open(UsageSession.usageURL)
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    func quit() {
        NSApp.terminate(nil)
    }
}
