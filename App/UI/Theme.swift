import SwiftUI

/// Colors from T3 Code's stock theme (spec 01). Each one follows the system's light or dark setting.
enum Theme {
    static let canvas = pair(0xFCFCFC, 0x000000)
    static let sidebar = pair(0xFAFAFA, 0x000000)
    static let popover = pair(0xFFFFFF, 0x111111)
    static let text = pair(0x18181B, 0xF5F5F5)
    static let sidebarText = pair(0x18181B, 0xF1F3F7)
    static let muted = pair(0x71717B, 0xA1A1A1)
    static let sidebarIcon = pair(0x86858E, 0x8B8B8B)
    static let primary = pair(0x1B4ED8, 0x346BF1)
    /// Primary, light enough to read as text on dark surfaces.
    static let primaryText = pair(0x1B4ED8, 0x7DA2F8)
    static let border = pair(0xE4E4E7, 0xFFFFFF, 1, 0.08)
    static let control = pair(0xD4D4D8, 0xFFFFFF, 1, 0.11)
    static let accent = pair(0xF4F4F5, 0xFFFFFF, 1, 0.04)
    static let mutedFill = pair(0xFAFAFA, 0xFFFFFF, 1, 0.03)
    static let rowHover = pair(0xFCFCFC, 0xF1F3F7, 1, 0.08)
    static let rowOpen = pair(0xFFFFFF, 0xF1F3F7, 1, 0.11)
    static let rowHairline = pair(0xE4E4E7, 0xFFFFFF, 0.7, 0)
    static let danger = pair(0xC10007, 0xFF6467)
    static let paletteRow = pair(0xF4F4F5, 0xF5F5F5, 1, 0.08)
    static let glassBorder = pair(0x18181B, 0xF5F5F5, 0.10, 0.10)
    static let topBar: CGFloat = 52

    static func pair(_ light: UInt32, _ dark: UInt32, _ lightAlpha: CGFloat = 1, _ darkAlpha: CGFloat = 1) -> Color {
        Color(nsColor: nsPair(light, dark, lightAlpha, darkAlpha))
    }

    static func nsPair(_ light: UInt32, _ dark: UInt32, _ lightAlpha: CGFloat = 1, _ darkAlpha: CGFloat = 1) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: isDark ? darkAlpha : lightAlpha)
        }
    }
}

/// A lucide icon from the bundle, drawn as a template so it takes the current color.
struct Icon: View {
    let name: String
    var size: CGFloat = 16
    init(_ name: String, _ size: CGFloat = 16) { self.name = name; self.size = size }

    @MainActor private static var cache: [String: NSImage] = [:]
    @MainActor private static func image(_ name: String) -> NSImage {
        if let hit = cache[name] { return hit }
        let image = Bundle.main.url(forResource: name, withExtension: "svg").flatMap(NSImage.init(contentsOf:)) ?? NSImage()
        image.isTemplate = true
        cache[name] = image
        return image
    }

    var body: some View {
        Image(nsImage: Self.image(name)).resizable().renderingMode(.template).frame(width: size, height: size).accessibilityHidden(true)
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.timingCurve(0.4, 0, 0.2, 1, duration: 0.15), value: configuration.isPressed)
    }
}

struct IconButton: View {
    let icon: String
    let label: String
    var box: CGFloat = 24
    var glyph: CGFloat = 14
    var tint: Color = Theme.muted
    var hoverFill: Color = Theme.accent
    var spinning = false
    let action: () -> Void
    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Group { if spinning { Spinner(icon: icon, size: glyph) } else { Icon(icon, glyph) } }
                .foregroundStyle(tint)
                .frame(width: box, height: box)
                .background(hovering && isEnabled ? hoverFill : .clear, in: .rect(cornerRadius: 8))
                .contentShape(.rect)
        }
        .buttonStyle(PressScale())
        .opacity(isEnabled ? 1 : 0.64)
        .onHover { hovering = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}

struct Spinner: View {
    var icon = "loader-circle"
    var size: CGFloat = 16
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            Icon(icon, size).rotationEffect(.degrees(reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1) * 360))
        }
    }
}

struct Blur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .withinWindow
        view.state = .active
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

extension View {
    /// T3 Code's floating surface: mostly solid popover color over a blur, hairline border, low shadow.
    func glass(radius: CGFloat) -> some View {
        // The shadow belongs to the surface alone. On the whole view, every row and label casts one through the glass.
        background { ZStack { Blur(); Theme.popover.opacity(0.84) }.clipShape(.rect(cornerRadius: radius)).compositingGroup().shadow(color: .black.opacity(0.28), radius: 18, y: 14) }
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(Theme.glassBorder) }
    }
}

/// The faint noise T3 Code lays over its canvas and sidebar.
struct Grain: View {
    @MainActor private static let tile: NSImage = {
        let side = 256
        var bytes = (0..<side * side).map { _ in UInt8.random(in: 0...255) }
        let image = CGContext(data: &bytes, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side,
                              space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)?.makeImage()
        return image.map { NSImage(cgImage: $0, size: NSSize(width: side, height: side)) } ?? NSImage()
    }()
    var body: some View {
        Image(nsImage: Self.tile).resizable(resizingMode: .tile).opacity(0.015).allowsHitTesting(false).accessibilityHidden(true)
    }
}
