#if DEBUG
import AppKit
import AVFoundation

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
                case "look": store.preferences.appearance = value
                case "size": let n = value.split(separator: " ").compactMap { Double($0) }; window.setContentSize(NSSize(width: n[0], height: n[1]))
                case "click", "hover", "double": let n = value.split(separator: " ").compactMap { Double($0) }; mouse(parts[0], n[0], n[1], window)
                case "type": value.forEach { key(String($0), 0, [], window) }
                case "key": let p = value.split(separator: " ").map(String.init); key(named[p[0]]?.0 ?? p[0], named[p[0]]?.1 ?? 0, p.contains("cmd") ? .command : [], window)
                case "shot": shoot(window, value)
                case "print": print("STATE", "tabs", store.tabs.map { "\($0.title.prefix(18))|pin=\($0.isPinned)|icon=\($0.favicon != nil)|fail=\($0.failure?.title ?? "-")" }, "selected", store.tabs.firstIndex { $0.id == store.selectedID } ?? -1, "sunset", store.sunsetStart != nil, "joking", store.joking, "palette", store.paletteOpen, "find", store.findOpen, "menu", store.menuOpen, "sidebar", store.sidebarOpen, "zoom", store.selected?.zoom ?? 0, "fit", store.selected?.fit ?? 0, "narrow", store.isNarrow, "lights", window.standardWindowButton(.closeButton).map { $0.convert($0.bounds, to: nil) } ?? .zero, "url", store.selected?.url?.absoluteString ?? "-", "notice", store.notice?.text ?? "-", "frame", window.frame, "responder", type(of: window.firstResponder!)); fflush(stdout)
                case "record": let p = value.split(separator: " ").map(String.init); record(window.windowNumber, seconds: Double(p[0])!, to: p[1])
                case "blank": print("STATE colors", colors(window), "| onscreen", window.occlusionState.contains(.visible), "asleep", CGDisplayIsAsleep(CGMainDisplayID()) != 0, "| in", store.selected?.title.prefix(20) ?? "-", "loading", store.selected?.isLoading ?? false, "progress", store.selected?.progress ?? 0, "web url", store.selected?.webView.url?.absoluteString ?? "none", "item", store.selected?.webView.backForwardList.currentItem?.url.host ?? "none"); fflush(stdout)
                case "tab": if let n = Int(value), store.tabs.indices.contains(n) { store.select(store.tabs[n]) }
                case "private": store.newTab(isPrivate: true)
                case "flip": store.land(value == "tre" ? .treFlip : .kickflip)
                case "js": if let tab = store.selected, tab.isLoaded { print("JS", (try? await tab.webView.evaluateJavaScript(value)).map { "\($0)" } ?? "failed"); fflush(stdout) }
                case "wheel": let n = value.split(separator: " ").compactMap { Double($0) }; wheel(n[0], n[1], notches: Int32(n[2]), window)
                case "quit": NSApp.terminate(nil)
                default: print("unknown", line)
                }
                try? await Task.sleep(for: .milliseconds(60))
            }
        }
    }

    static func keepDrawing(_ view: NSView) {
        let selector = NSSelectorFromString("_setWindowOcclusionDetectionEnabled:")
        guard view.responds(to: selector), let method = view.method(for: selector) else { return }
        unsafeBitCast(method, to: (@convention(c) (NSObject, Selector, Bool) -> Void).self)(view, selector, false)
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

    /// One event from a plain wheel mouse: whole lines, no phases.
    private static func wheel(_ x: Double, _ y: Double, notches: Int32, _ window: NSWindow) {
        guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: notches, wheel2: 0, wheel3: 0) else { return }
        let spot = window.convertPoint(toScreen: NSPoint(x: x, y: window.frame.height - y))
        event.location = CGPoint(x: spot.x, y: NSScreen.screens[0].frame.height - spot.y)
        if let made = NSEvent(cgEvent: event) { window.contentView?.hitTest(NSPoint(x: x, y: window.frame.height - y))?.scrollWheel(with: made) }
    }

    private static func key(_ text: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags, _ window: NSWindow) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            if let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                                            windowNumber: window.windowNumber, context: nil, characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: code) { NSApp.postEvent(event, atStart: false) }
        }
    }

    /// Films the window from a background queue at up to 60 frames a second. Frame times are real, so playback speed is true.
    private static func record(_ number: Int, seconds: Double, to path: String) {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return }
        let capture = unsafeBitCast(symbol, to: Capture.self)
        DispatchQueue.global(qos: .userInitiated).async {
            func frame() -> CGImage? { capture(.null, 1 << 3, UInt32(number), 1 | 1 << 3)?.takeRetainedValue() }
            guard let first = frame() else { return print("capture failed") }
            let width = first.width & ~1, height = first.height & ~1, url = URL(fileURLWithPath: path)
            try? FileManager.default.removeItem(at: url)
            guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mp4) else { return print("capture failed") }
            let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
                                                                              AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 24_000_000]])
            input.expectsMediaDataInRealTime = true
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height])
            writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
            let start = CACurrentMediaTime()
            var frames = 0, last = -1.0
            while CACurrentMediaTime() - start < seconds {
                let time = CACurrentMediaTime() - start
                if time - last < 1.0 / 60 { usleep(1000); continue }
                last = time
                guard input.isReadyForMoreMediaData, let image = frame(), let pool = adaptor.pixelBufferPool else { continue }
                var made: CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made)
                guard let buffer = made else { continue }
                CVPixelBufferLockBaseAddress(buffer, [])
                let context = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: width, height: height, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
                context?.setFillColor(.black); context?.fill(CGRect(x: 0, y: 0, width: width, height: height))
                context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
                CVPixelBufferUnlockBaseAddress(buffer, [])
                if adaptor.append(buffer, withPresentationTime: CMTime(seconds: time, preferredTimescale: 6000)) { frames += 1 }
            }
            input.markAsFinished()
            writer.finishWriting { print("STATE capture", frames, "frames", width, height); fflush(stdout) }
        }
    }

    /// How many different colors the page area shows. One or two means a blank page.
    private static func colors(_ window: NSWindow) -> Int {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage"),
              let image = unsafeBitCast(symbol, to: Capture.self)(.null, 1 << 3, UInt32(window.windowNumber), 1 | 1 << 4)?.takeRetainedValue() else { return -1 }
        let rep = NSBitmapImageRep(cgImage: image)
        var seen = Set<String>()
        for x in stride(from: rep.pixelsWide * 2 / 5, to: rep.pixelsWide - 20, by: 9) { for y in stride(from: 80, to: rep.pixelsHigh - 40, by: 11) {
            if let c = rep.colorAt(x: x, y: y) { seen.insert("\(Int(c.redComponent * 255)),\(Int(c.greenComponent * 255)),\(Int(c.blueComponent * 255))") }
        } }
        return seen.count
    }

    private static func shoot(_ window: NSWindow, _ path: String) {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return print("no capture") }
        guard let image = unsafeBitCast(symbol, to: Capture.self)(.null, 1 << 3, UInt32(window.windowNumber), 1 | 1 << 4)?.takeRetainedValue(),
              let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return print("capture failed") }
        try? data.write(to: URL(fileURLWithPath: path))
    }
}
#endif
