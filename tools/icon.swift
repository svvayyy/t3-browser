// Draws the app icon: swift tools/icon.swift <iconset folder>. Our own mark, no T3 artwork.
import AppKit
let svg = """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c1c1f"/><stop offset="1" stop-color="#050505"/></linearGradient></defs>
<rect x="100" y="100" width="824" height="824" rx="186" fill="url(#g)"/><rect x="103" y="103" width="818" height="818" rx="183" fill="none" stroke="#ffffff" stroke-opacity="0.14" stroke-width="6"/>
<g fill="none" stroke="#f5f5f5" stroke-width="34" stroke-linecap="round" stroke-linejoin="round"><circle cx="512" cy="470" r="216"/><path d="M296 470H728"/><path d="M512 254C392 380 392 560 512 686C632 560 632 380 512 254Z"/></g>
<rect x="296" y="764" width="432" height="34" rx="17" fill="#ffffff" fill-opacity="0.14"/><rect x="296" y="764" width="286" height="34" rx="17" fill="#346bf1"/></svg>
"""
let image = NSImage(data: Data(svg.utf8))!
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for (points, scale) in [16, 32, 128, 256, 512].flatMap({ [($0, 1), ($0, 2)] }) {
    let side = points * scale
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
    try rep.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"))
}
