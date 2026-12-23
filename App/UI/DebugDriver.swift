#if DEBUG
import AppKit

/// Test-only. Debug builds started with `-debugCommands <file>` run the lines in that file, so the app can be checked without screen recording.
@MainActor
final class DebugDriver {
    private typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?

    static func start(window: NSWindow, store: BrowserStore) {
        guard let path = UserDefaults.standard.string(forKey: "debugCommands"),
              let text = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        Task {
            for line in text.split(separator: "\n") {
                let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
                let value = parts.count > 1 ? parts[1] : ""
                switch parts[0] {
                case "wait": try? await Task.sleep(for: .seconds(Double(value) ?? 1))
                case "open": URL(string: value).map(store.openFromOutside)
                case "look": store.appearance = value
                case "size": let n = value.split(separator: " ").compactMap { Double($0) }; window.setContentSize(NSSize(width: n[0], height: n[1]))
                case "click", "hover", "double": let n = value.split(separator: " ").compactMap { Double($0) }; mouse(parts[0], n[0], n[1], window)
                case "type": value.forEach { key(String($0), 0, [], window) }
                case "key": let p = value.split(separator: " ").map(String.init); key(named[p[0]]?.0 ?? p[0], named[p[0]]?.1 ?? 0, p.contains("cmd") ? .command : [], window)
                case "shot": shoot(window, value)
                case "print": print("STATE", "tabs", store.tabs.map { "\($0.title.prefix(18))|pin=\($0.isPinned)|icon=\($0.favicon != nil)|fail=\($0.failure ?? "-")" }, "selected", store.tabs.firstIndex { $0.id == store.selectedID } ?? -1, "palette", store.paletteOpen, "find", store.findOpen, "menu", store.menuOpen, "sidebar", store.sidebarOpen, "zoom", store.selected?.isLoaded == true ? store.selected!.webView.pageZoom : 0, "lights", window.standardWindowButton(.closeButton).map { $0.convert($0.bounds, to: nil) } ?? .zero, "url", store.selected?.url?.absoluteString ?? "-", "notice", store.notice?.text ?? "-", "frame", window.frame, "responder", type(of: window.firstResponder!)); fflush(stdout)
                case "quit": NSApp.terminate(nil)
                default: print("unknown", line)
                }
                try? await Task.sleep(for: .milliseconds(60))
            }
        }
    }

    private static let named: [String: (String, UInt16)] = ["return": ("\r", 36), "esc": ("\u{1b}", 53), "down": ("\u{F701}", 125), "up": ("\u{F700}", 126)]

    /// x and y count from the top left of the window.
    private static func mouse(_ kind: String, _ x: Double, _ y: Double, _ window: NSWindow) {
        let point = NSPoint(x: x, y: window.frame.height - y)
        func send(_ type: NSEvent.EventType, _ clicks: Int) {
            if let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                              windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: 1) { NSApp.postEvent(event, atStart: false) }
        }
        if kind == "hover" {
            let spot = window.convertPoint(toScreen: point), top = NSScreen.screens[0].frame.height
            CGWarpMouseCursorPosition(CGPoint(x: spot.x, y: top - spot.y))
            return send(.mouseMoved, 0)
        }
        for clicks in 1...(kind == "double" ? 2 : 1) { send(.leftMouseDown, clicks); send(.leftMouseUp, clicks) }
    }

    private static func key(_ text: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags, _ window: NSWindow) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            if let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                                            windowNumber: window.windowNumber, context: nil, characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: code) { NSApp.postEvent(event, atStart: false) }
        }
    }

    private static func shoot(_ window: NSWindow, _ path: String) {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return print("no capture") }
        guard let image = unsafeBitCast(symbol, to: Capture.self)(.null, 1 << 3, UInt32(window.windowNumber), 1 | 1 << 4)?.takeRetainedValue(),
              let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return print("capture failed") }
        try? data.write(to: URL(fileURLWithPath: path))
    }
}
#endif
