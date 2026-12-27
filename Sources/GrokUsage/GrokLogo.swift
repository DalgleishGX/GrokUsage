import AppKit
import SwiftUI

enum GrokLogo {
    static func image(pointSize: CGFloat) -> NSImage {
        let image = load()
        image.isTemplate = true
        image.size = NSSize(width: pointSize, height: pointSize)
        return image
    }

    private static func load() -> NSImage {
        let candidates = [
            Bundle.main.url(forResource: "GrokMark", withExtension: "svg"),
            Bundle.main.resourceURL?.appendingPathComponent("GrokMark.svg")
        ]
        for url in candidates.compactMap({ $0 }) {
            if let image = NSImage(contentsOf: url) {
                return image
            }
        }
        return NSImage(size: NSSize(width: 16, height: 16))
    }
}

struct GrokLogoView: View {
    var size: CGFloat = 16

    var body: some View {
        Image(nsImage: GrokLogo.image(pointSize: size))
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityLabel("Grok")
    }
}
