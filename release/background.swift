// Draws the disk image window: swift release/background.swift <folder>
import AppKit
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for scale in [1, 2] {
    let size = NSSize(width: 640, height: 400)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 640 * scale, pixelsHigh: 400 * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
    // Finder writes the icon names in black or white to match the system, so the middle stays readable with both.
    NSGradient(colorsAndLocations: (color(0.98, 0.62, 0.34), 0), (color(0.86, 0.42, 0.40), 0.45), (color(0.24, 0.20, 0.42), 1))!.draw(in: NSRect(origin: .zero, size: size), angle: 90)
    let center = NSMutableParagraphStyle()
    center.alignment = .center
    func text(_ string: String, _ points: CGFloat, _ weight: NSFont.Weight, _ alpha: CGFloat, y: CGFloat) {
        NSAttributedString(string: string, attributes: [.font: NSFont.systemFont(ofSize: points, weight: weight), .foregroundColor: NSColor.white.withAlphaComponent(alpha), .paragraphStyle: center])
            .draw(in: NSRect(x: 0, y: y, width: 640, height: points * 1.5))
    }
    text("T3 Browser", 26, .semibold, 1, y: 328)
    text("Drag it to Applications. It is not going anywhere.", 14, .regular, 0.9, y: 300)
    text("Unofficial fan project. Not affiliated with T3 Tools, Inc.", 11, .regular, 0.95, y: 18)
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 282, y: 190)); arrow.line(to: NSPoint(x: 358, y: 190))
    arrow.move(to: NSPoint(x: 340, y: 208)); arrow.line(to: NSPoint(x: 358, y: 190)); arrow.line(to: NSPoint(x: 340, y: 172))
    arrow.lineWidth = 5; arrow.lineCapStyle = .round; arrow.lineJoinStyle = .round
    NSColor.white.setStroke(); arrow.stroke()
    try rep.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(scale == 1 ? "background.png" : "background@2x.png"))
}
