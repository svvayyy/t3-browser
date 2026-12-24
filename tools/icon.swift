// Draws the app icon from tools/logo.png: swift tools/icon.swift <iconset folder>, then iconutil -c icns.
import AppKit
let logo = NSImage(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("logo.png"))!
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for (points, scale) in [16, 32, 128, 256, 512].flatMap({ [($0, 1), ($0, 2)] }) {
    let side = CGFloat(points * scale), unit = side / 1024
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(side), pixelsHigh: Int(side), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    context.imageInterpolation = .high
    NSGraphicsContext.current = context
    // Apple's icon grid: an 824 square with rounded corners inside 1024.
    let tile = NSRect(x: 100 * unit, y: 100 * unit, width: 824 * unit, height: 824 * unit)
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: tile, xRadius: 186 * unit, yRadius: 186 * unit).addClip()
    NSColor.black.setFill()
    tile.fill()
    // The letters fill more of the tile at small sizes, so they stay readable.
    let zoom: CGFloat = points <= 32 ? 1.14 : 1.04
    logo.draw(in: tile.insetBy(dx: tile.width * (1 - zoom) / 2, dy: tile.height * (1 - zoom) / 2).offsetBy(dx: 0, dy: -tile.height * 0.017 * zoom))
    NSGraphicsContext.restoreGraphicsState()
    let edge = NSBezierPath(roundedRect: tile.insetBy(dx: 3 * unit, dy: 3 * unit), xRadius: 183 * unit, yRadius: 183 * unit)
    edge.lineWidth = 6 * unit
    NSColor.white.withAlphaComponent(0.16).setStroke()
    edge.stroke()
    try rep.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"))
}
