import AppKit
import SwiftUI

// MARK: - NSWindow access from SwiftUI

struct WindowAccessor: NSViewRepresentable {
    let onWindow: @MainActor (NSWindow) -> Void

    func makeNSView(context: Context) -> AccessorView {
        AccessorView(onWindow: onWindow)
    }

    func updateNSView(_ nsView: AccessorView, context: Context) {}

    final class AccessorView: NSView {
        let onWindow: @MainActor (NSWindow) -> Void

        init(onWindow: @escaping @MainActor (NSWindow) -> Void) {
            self.onWindow = onWindow
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            onWindow(window)
        }
    }
}

enum MainWindowChrome {
    @MainActor
    static func configure(_ window: NSWindow) {
        window.titlebarAppearsTransparent = false
        window.titleVisibility = .visible
        window.isMovableByWindowBackground = true
        window.styleMask.remove(.resizable)
        window.standardWindowButton(.zoomButton)?.isEnabled = false

        if #available(macOS 26.0, *) {
            window.toolbarStyle = .automatic
        } else {
            window.toolbarStyle = .unified
        }
    }
}

enum MenuBarPanelChrome {
    @MainActor
    static func configure(_ window: NSWindow) {
        // MenuBarExtra(.window) supplies Liquid Glass on macOS 26+ when linked against a current SDK.
        // Clear host-window chrome so we do not stack legacy materials on top of the system panel.
        window.isOpaque = false
        window.backgroundColor = .clear

        if #available(macOS 26.0, *) {
            window.hasShadow = false
            clearLayerChrome(window.contentView)
            clearLayerChrome(window.contentView?.superview)
        }
    }

    @MainActor
    private static func clearLayerChrome(_ view: NSView?) {
        guard let view else { return }
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
        view.layer?.borderWidth = 0
        view.layer?.shadowOpacity = 0
        view.layer?.cornerRadius = 0
    }
}

extension View {
    func configureMainWindowChrome() -> some View {
        background {
            WindowAccessor(onWindow: MainWindowChrome.configure)
        }
    }

    func configureMenuBarExtraWindow() -> some View {
        background {
            WindowAccessor(onWindow: MenuBarPanelChrome.configure)
        }
    }

    @ViewBuilder
    func usageWindowBackground() -> some View {
        if #available(macOS 26.0, *) {
            containerBackground(.windowBackground, for: .window)
        } else {
            self
        }
    }

}