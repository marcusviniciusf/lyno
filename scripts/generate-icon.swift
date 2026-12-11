import AppKit
import Foundation

// Usage: swift scripts/generate-icon.swift [iconset-dir] [optional-asset-png]
// Writes icon_*.png into the iconset directory. Pass a second path to also
// refresh the tracked source asset in assets/.
let arguments = CommandLine.arguments
let iconset = arguments.count > 1 ? arguments[1] : "work/Entrelinha.iconset"
let asset = arguments.count > 2 ? arguments[2] : nil
try FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)

let sizes = [(16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x"), (128, "128x128"), (256, "128x128@2x"), (256, "256x256"), (512, "256x256@2x"), (512, "512x512"), (1024, "512x512@2x")]
for (pixels, name) in sizes {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(pixels) / 1024
    let t = NSAffineTransform(); t.scale(by: scale); t.concat()
    NSColor(calibratedRed: 0.10, green: 0.25, blue: 0.19, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 56, y: 56, width: 912, height: 912), xRadius: 208, yRadius: 208).fill()
    NSColor.white.setFill()
    for rect in [NSRect(x: 260, y: 660, width: 504, height: 66), NSRect(x: 260, y: 300, width: 504, height: 66)] {
        NSBezierPath(roundedRect: rect, xRadius: 33, yRadius: 33).fill()
    }
    NSColor(calibratedRed: 0.58, green: 0.88, blue: 0.70, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 380, y: 480, width: 384, height: 66), xRadius: 33, yRadius: 33).fill()
    NSGraphicsContext.restoreGraphicsState()
    let png = rep.representation(using: .png, properties: [:])!
    try png.write(to: URL(fileURLWithPath: "\(iconset)/icon_\(name).png"))
    if pixels == 1024, let asset { try png.write(to: URL(fileURLWithPath: asset)) }
}
