import AppKit
import WebKit

/// The web view, plus smooth scrolling for wheel mice.
///
/// A wheel mouse reports whole notches, and WebKit jumps the page by that much in one frame.
/// This spreads each notch over a short glide. Trackpads and free-spinning wheels already send
/// fine-grained events, so those pass straight through.
final class PageView: WKWebView {
    static var smoothScrolling = true

    /// A page can be asked to take focus before it is on screen.
    var focusWhenShown = false

    private var glide = WheelGlide()
    private var ticker: CADisplayLink?
    private var lastTick: CFTimeInterval = 0
    private var source: NSEvent?

    override func scrollWheel(with event: NSEvent) {
        let isPlainWheel = !event.hasPreciseScrollingDeltas && event.phase.isEmpty && event.momentumPhase.isEmpty
        guard isPlainWheel, Self.smoothScrolling, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              event.modifierFlags.isDisjoint(with: [.command, .control]) else {
            stopGlide()
            return super.scrollWheel(with: event)
        }
        source = event
        glide.add(x: event.scrollingDeltaX, y: event.scrollingDeltaY)
        guard ticker == nil else { return }
        lastTick = CACurrentMediaTime()
        ticker = displayLink(target: self, selector: #selector(tick))
        ticker?.add(to: .main, forMode: .common)
        send(glide.step(1.0 / 120))
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stopGlide() }
        if focusWhenShown, let window { focusWhenShown = false; window.makeFirstResponder(self) }
    }

    @objc private func tick() {
        let now = CACurrentMediaTime()
        send(glide.step(now - lastTick))
        lastTick = now
        if glide.isDone { stopGlide() }
    }

    private func stopGlide() {
        ticker?.invalidate()
        ticker = nil
        glide = WheelGlide()
        source = nil
    }

    private func send(_ move: (x: Int, y: Int)) {
        guard move.x != 0 || move.y != 0, let source, let event = source.cgEvent?.copy() else { return }
        event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        for (line, fixed, point, value) in [
            (CGEventField.scrollWheelEventDeltaAxis1, CGEventField.scrollWheelEventFixedPtDeltaAxis1, CGEventField.scrollWheelEventPointDeltaAxis1, move.y),
            (.scrollWheelEventDeltaAxis2, .scrollWheelEventFixedPtDeltaAxis2, .scrollWheelEventPointDeltaAxis2, move.x),
        ] {
            event.setIntegerValueField(line, value: Int64(value / 10))
            event.setDoubleValueField(fixed, value: Double(value) / 10)
            event.setIntegerValueField(point, value: Int64(value))
        }
        guard var made = NSEvent(cgEvent: event) else { return }
        if made.window == nil {
            // Without a window, the event reports its screen position as its window position.
            // Aim it so that number is the real window position; WebKit uses it to find what to scroll.
            let spot = source.locationInWindow
            event.location = CGPoint(x: spot.x, y: (NSScreen.screens.first?.frame.height ?? 0) - spot.y)
            made = NSEvent(cgEvent: event) ?? made
        }
        super.scrollWheel(with: made)
    }
}

/// The math of the glide: covers most of the distance quickly, then settles. New notches add to what is left.
struct WheelGlide {
    /// WebKit and Chrome both move 40 points per wheel line, so a notch travels as far as before.
    static let pointsPerLine = 40.0
    private static let settle = 0.065

    private var left = SIMD2<Double>.zero
    private var carry = SIMD2<Double>.zero
    var isDone: Bool { left == .zero }

    mutating func add(x: Double, y: Double) {
        let more = SIMD2(x, y) * Self.pointsPerLine
        // Turning the wheel back stops the glide at once instead of fighting it.
        for axis in 0..<2 where left[axis] * more[axis] < 0 { left[axis] = 0; carry[axis] = 0 }
        left += more
    }

    /// Whole points to move after `time` more seconds. Leftover fractions wait for the next frame, so nothing is lost.
    mutating func step(_ time: Double) -> (x: Int, y: Int) {
        var out = SIMD2<Double>.zero
        for axis in 0..<2 {
            let part = abs(left[axis]) < 0.6 ? left[axis] : left[axis] * (1 - exp(-max(time, 0) / Self.settle))
            left[axis] -= part
            carry[axis] += part
            out[axis] = left[axis] == 0 ? carry[axis].rounded() : carry[axis].rounded(.towardZero)
            carry[axis] = left[axis] == 0 ? 0 : carry[axis] - out[axis]
        }
        return (Int(out.x), Int(out.y))
    }
}
