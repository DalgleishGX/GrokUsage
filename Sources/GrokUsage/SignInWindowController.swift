import AppKit
import SwiftUI

@MainActor
final class SignInWindowController: NSObject, NSWindowDelegate {
    private let session: UsageSession
    private let onClose: () -> Void
    private var window: NSWindow?

    init(session: UsageSession, onClose: @escaping () -> Void) {
        self.session = session
        self.onClose = onClose
    }

    func show() {
        session.loadSignInPage()

        if window == nil {
            let root = SignInView(webView: session.signInView) { [weak self] in
                self?.window?.close()
            }
            let hosting = NSHostingController(rootView: root)
            let window = NSWindow(contentViewController: hosting)
            window.title = "Sign in to Grok"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.setContentSize(NSSize(width: 980, height: 740))
            window.center()
            window.isReleasedWhenClosed = false
            window.delegate = self
            self.window = window
        }

        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        onClose()
    }
}
