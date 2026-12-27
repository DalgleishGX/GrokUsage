import AppKit
import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("usage: make-icon.swift <GrokMark.svg> <out.png>\n", stderr)
    exit(1)
}

let svgURL = URL(fileURLWithPath: args[1])
let outURL = URL(fileURLWithPath: args[2])
let size: CGFloat = 1024

guard let mark = NSImage(contentsOf: svgURL) else {
    fputs("Could not load Grok mark\n", stderr)
    exit(1)
}

let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

let rect = NSRect(x: 0, y: 0, width: size, height: size)
NSColor(calibratedRed: 0.07, green: 0.07, blue: 0.08, alpha: 1).setFill()
rect.fill()

let inset: CGFloat = 132
let markRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let tinted = NSImage(size: markRect.size)
tinted.lockFocus()
mark.draw(in: NSRect(origin: .zero, size: markRect.size), from: .zero, operation: .sourceOver, fraction: 1)
NSColor.white.set()
NSRect(origin: .zero, size: markRect.size).fill(using: .sourceAtop)
tinted.unlockFocus()
tinted.draw(in: markRect, from: .zero, operation: .sourceOver, fraction: 1)

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    fputs("Could not encode icon\n", stderr)
    exit(1)
}

try png.write(to: outURL)
