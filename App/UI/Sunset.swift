import SwiftUI

/// "Sunset this browser": a fake shutdown. Nothing real is closed; the tabs underneath are never touched.
enum SunsetScript {
    static let lines = ["We've decided to sunset T3 Browser.", "It is not going anywhere."]
    static let countdown = [(3, "“You're overreacting”"), (2, "“Arc will be fine”"), (1, "Welp.")]
    static let punchline = "jk. It's open source. You can't kill it."
    static let dare = "Not enough? Fork it!"
    static let repository = URL(string: "https://github.com/svvayyy/t3-browser")!

    static let lineStarts = [1.5, 3.6]
    static let typing = 26.0          // letters per second
    static let letterEnd = 6.2
    static let beat = 1.15            // length of each countdown number
    static var blackout: Double { letterEnd + 0.2 + beat * Double(countdown.count) }
    static var end: Double { blackout + 1.1 }

    static func typed(_ line: Int, at time: Double) -> String {
        String(lines[line].prefix(max(0, Int((time - lineStarts[line]) * typing))))
    }

    static func count(at time: Double) -> Int? {
        let index = Int(((time - letterEnd - 0.2) / beat).rounded(.down))
        return time < blackout && countdown.indices.contains(index) ? index : nil
    }
}

struct SunsetView: View {
    let start: Date
    let sidebarWidth: CGFloat?
    @EnvironmentObject private var store: BrowserStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation) { context in
            let time = max(0, context.date.timeIntervalSince(start))
            ZStack(alignment: .topLeading) {
                ClickCatcher {}
                Sky(time: reduceMotion ? 3.4 : time).opacity(ease(time / 1.3))
                if let sidebarWidth { tabs(time).frame(width: sidebarWidth).allowsHitTesting(false) }
                letter(time)
                if let index = SunsetScript.count(at: time) { number(index, time) }
                Color.black.opacity(time >= SunsetScript.blackout ? 1 : 0)
            }
        }
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SunsetScript.lines.joined(separator: " "))
        .task {
            try? await Task.sleep(for: .seconds(SunsetScript.end))
            if !Task.isCancelled { store.endSunset() }
        }
    }

    /// The same rows as the real sidebar, in the same places, going out one at a time.
    private func tabs(_ time: Double) -> some View {
        let shown = Array(store.tabs.prefix(16))
        let gap = min(0.55, 3.2 / Double(max(shown.count, 1)))
        return VStack(spacing: 1) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { index, tab in
                let gone = ease((time - 2.4 - Double(shown.count - 1 - index) * gap) / 0.6)
                HStack(spacing: 10) {
                    Favicon(image: tab.favicon)
                    Text(tab.title).font(.system(size: 14, weight: .medium)).lineLimit(1)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10).frame(height: 36)
                .background(.black.opacity(0.18), in: .rect(cornerRadius: 6))
                .opacity(1 - gone).blur(radius: gone * 5).offset(y: gone * 14)
            }
        }
        .padding(.horizontal, 8).padding(.top, 100)
        .opacity(ease(time / 0.8))
    }

    private func letter(_ time: Double) -> some View {
        GeometryReader { window in
            // Beside the fading tabs when the window is too small to center without running into them.
            let tabs = sidebarWidth ?? 0, inset = window.size.width / 2 - 280 < tabs ? tabs : 0
            let size = min(34, 34 * (window.size.width - inset - 48) / 544)
            VStack(spacing: 14) {
                ForEach(0..<SunsetScript.lines.count, id: \.self) { line in
                    // The full line holds the space, so typing never shifts the text.
                    Text(SunsetScript.lines[line]).hidden()
                        .overlay(alignment: .leading) { Text(SunsetScript.typed(line, at: time)).fixedSize() }
                }
            }
            .font(.system(size: size, weight: .semibold)).tracking(-0.6).foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 12, y: 2)
            .opacity(1 - ease((time - SunsetScript.letterEnd + 0.35) / 0.35))
            .lineLimit(1).frame(maxWidth: .infinity, maxHeight: .infinity).padding(.leading, inset).offset(y: -110)
        }
    }

    private func number(_ index: Int, _ time: Double) -> some View {
        let inside = time - SunsetScript.letterEnd - 0.2 - Double(index) * SunsetScript.beat
        let pop = ease(inside / 0.18), item = SunsetScript.countdown[index]
        return VStack(spacing: 6) {
            Text("\(item.0)").font(.system(size: 190, weight: .bold)).monospacedDigit().tracking(-8)
            Text(item.1).font(.system(size: 28, weight: .medium)).opacity(0.85)
        }
        .foregroundStyle(.white).shadow(color: .black.opacity(0.4), radius: 16)
        .scaleEffect(reduceMotion ? 1 : 1.25 - 0.25 * pop).opacity(pop)
        .frame(maxWidth: .infinity, maxHeight: .infinity).offset(y: -40)
    }
}

private func ease(_ value: Double) -> Double {
    let x = min(max(value, 0), 1)
    return x * x * (3 - 2 * x)
}

/// A low sun over water. Everything comes from `time`, so any moment draws the same way twice.
private struct Sky: View {
    let time: Double

    private struct Tone { let at: Double; let top, middle, horizon: SIMD3<Double> }
    private static let tones = [
        Tone(at: 0, top: [0.27, 0.36, 0.62], middle: [0.93, 0.58, 0.42], horizon: [1.00, 0.80, 0.48]),
        Tone(at: 3, top: [0.20, 0.17, 0.42], middle: [0.88, 0.34, 0.30], horizon: [1.00, 0.62, 0.26]),
        Tone(at: 6, top: [0.07, 0.06, 0.20], middle: [0.36, 0.13, 0.33], horizon: [0.86, 0.30, 0.22]),
        Tone(at: 9.6, top: [0.01, 0.01, 0.04], middle: [0.03, 0.02, 0.09], horizon: [0.13, 0.05, 0.13]),
    ]

    private var tone: Tone {
        let next = Self.tones.firstIndex { $0.at > time } ?? Self.tones.count - 1
        let a = Self.tones[max(next - 1, 0)], b = Self.tones[next]
        let mix = b.at == a.at ? 1 : min(max((time - a.at) / (b.at - a.at), 0), 1)
        func blend(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { x + (y - x) * mix }
        return Tone(at: time, top: blend(a.top, b.top), middle: blend(a.middle, b.middle), horizon: blend(a.horizon, b.horizon))
    }

    private func color(_ c: SIMD3<Double>, _ alpha: Double = 1) -> Color { Color(red: c.x, green: c.y, blue: c.z, opacity: alpha) }

    var body: some View {
        Canvas { context, size in
            let tone = self.tone
            let line = (size.height * 0.70).rounded()
            let radius = min(size.width, size.height) * 0.13
            let sink = min(max(time / 8, 0), 1)
            let sun = CGPoint(x: size.width * 0.5, y: line - radius * 1.5 + radius * 2.9 * sink)
            let sky = CGRect(x: 0, y: 0, width: size.width, height: line), sea = CGRect(x: 0, y: line, width: size.width, height: size.height - line)

            context.fill(Path(sky), with: .linearGradient(Gradient(colors: [color(tone.top), color(tone.middle), color(tone.horizon)]),
                                                          startPoint: .zero, endPoint: CGPoint(x: 0, y: line)))
            let night = ease((time - 5) / 4)
            if night > 0 {
                for index in 0..<90 {
                    let x = fraction(index, 12.9898) * size.width, y = pow(fraction(index, 78.233), 1.5) * line * 0.8
                    let twinkle = 0.6 + 0.4 * sin(time * 3 + Double(index))
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.8, height: 1.8)), with: .color(.white.opacity(night * twinkle)))
                }
            }
            var air = context
            air.clip(to: Path(sky))
            let glow = 1 - ease((time - 5.5) / 3)
            air.fill(Path(sky), with: .radialGradient(Gradient(stops: (0...8).map { step in
                let far = Double(step) / 8
                return .init(color: color([1, 0.72 - 0.25 * far, 0.38 - 0.12 * far], 0.75 * glow * pow(1 - far, 2.6)), location: far)
            }), center: sun, startRadius: radius * 0.6, endRadius: radius * 7))
            air.fill(Path(ellipseIn: CGRect(x: sun.x - radius, y: sun.y - radius, width: radius * 2, height: radius * 2)),
                     with: .linearGradient(Gradient(colors: [color([1, 0.94, 0.72]), color([1, 0.55, 0.25])]),
                                           startPoint: CGPoint(x: 0, y: sun.y - radius), endPoint: CGPoint(x: 0, y: sun.y + radius)))

            context.fill(Path(sea), with: .linearGradient(Gradient(colors: [color(tone.middle * 0.62), color(tone.top * 0.35)]),
                                                          startPoint: CGPoint(x: 0, y: line), endPoint: CGPoint(x: 0, y: size.height)))
            // Light on the water: short bars that widen and thin out toward the viewer.
            for index in 0..<26 {
                let depth = Double(index) / 26
                let y = line + 4 + pow(depth, 1.35) * sea.height
                let sway = sin(time * 1.7 + Double(index) * 1.9)
                let width = radius * (0.9 + depth * 1.5) * (0.62 + 0.38 * fraction(index, 39.425)) * (0.85 + 0.15 * sway)
                let bar = CGRect(x: sun.x - width / 2 + sway * (3 + depth * 16), y: y, width: width, height: 2 + depth * 4)
                context.fill(Path(roundedRect: bar, cornerRadius: bar.height / 2), with: .color(color([1, 0.72, 0.42], (0.8 - depth * 0.55) * glow)))
            }
        }
    }

    private func fraction(_ index: Int, _ seed: Double) -> Double {
        let value = sin(Double(index + 1) * seed) * 43758.5453
        return value - value.rounded(.down)
    }
}

/// The payoff, over the browser that never went anywhere.
struct JustKidding: View {
    @EnvironmentObject private var store: BrowserStore

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).allowsHitTesting(false)
            ClickCatcher { store.joking = false }
            VStack(spacing: 8) {
                Text(SunsetScript.punchline).font(.system(size: 26, weight: .semibold)).tracking(-0.4).foregroundStyle(Theme.text).lineLimit(1).minimumScaleFactor(0.8)
                Text(SunsetScript.dare).font(.system(size: 16)).foregroundStyle(Theme.muted)
                HStack(spacing: 8) {
                    button("Phew", filled: false) { store.joking = false }
                    button("Steal our code", filled: true) { store.joking = false; store.newTab(SunsetScript.repository) }
                }
                .padding(.top, 16)
            }
            .padding(.horizontal, 40).padding(.vertical, 32)
            .glass(radius: 16).padding(.horizontal, 16)
        }
    }

    private func button(_ title: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(filled ? .white : Theme.text)
                .padding(.horizontal, 14).frame(height: 32)
                .background(filled ? Theme.primary : Theme.accent, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(filled ? .clear : Theme.control) }
        }
        .buttonStyle(PressScale())
    }
}
