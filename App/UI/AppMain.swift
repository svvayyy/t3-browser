import AppKit
import Combine
import SwiftUI

@main
enum AppMain {
    @MainActor static func main() {
        let delegate = AppDelegate()
        NSApplication.shared.delegate = delegate
        withExtendedLifetime(delegate) { NSApplication.shared.run() }
    }
}

/// Hidden title bar with the traffic lights centered in the 52 px top bar.
final class BrowserWindow: NSWindow {
    /// These belong to the browser even when a page wants them too.
    private static let ours: Set<String> = ["k", "l", "t", "w"]

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command), let key = event.charactersIgnoringModifiers?.lowercased(), Self.ours.contains(key),
           NSApp.mainMenu?.performKeyEquivalent(with: event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }

    #if DEBUG
    // A locked Mac never makes a window active. Scripted runs should still look the way people see it.
    private static let isScripted = UserDefaults.standard.string(forKey: "debugCommands") != nil
    override var isKeyWindow: Bool { Self.isScripted || super.isKeyWindow }
    override var isMainWindow: Bool { Self.isScripted || super.isMainWindow }
    @objc(_hasActiveAppearance) func scriptedActiveAppearance() -> Bool { isKeyWindow }
    @objc(_hasActiveControls) func scriptedActiveControls() -> Bool { isKeyWindow }
    @objc(hasKeyAppearance) func scriptedKeyAppearance() -> Bool { isKeyWindow }
    #endif

    func placeTrafficLights() {
        guard !styleMask.contains(.fullScreen), let close = standardWindowButton(.closeButton),
              let bar = close.superview, let container = bar.superview else { return }
        let height = Theme.topBar
        // AppKit puts the buttons back on resize, focus and appearance changes. Runs often, so stop when nothing moved.
        let target = NSRect(x: 0, y: frame.height - height, width: frame.width, height: height)
        let origin = NSPoint(x: 16, y: ((height - close.frame.height) / 2).rounded())
        guard container.frame != target || bar.frame.size != target.size || close.frame.origin != origin else { return }
        container.frame = target
        bar.frame = container.bounds
        for (index, kind) in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton].enumerated() {
            guard let button = standardWindowButton(kind) else { continue }
            button.setFrameOrigin(NSPoint(x: 16 + CGFloat(index) * 23, y: ((height - button.frame.height) / 2).rounded()))
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    private(set) var store: BrowserStore!
    private var window: BrowserWindow!
    private var waiting: [URL] = []
    private var escape: Any?
    private var look: NSKeyValueObservation?
    private var lights: AnyCancellable?

    func applicationDidFinishLaunching(_ note: Notification) {
        store = BrowserStore(folder: Self.stateFolder)
        store.applyPreferences()
        NSApp.mainMenu = makeMenu()
        NSApp.setActivationPolicy(.regular)

        window = BrowserWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 780),
                               styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = "T3 Browser"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.isMovable = true
        window.tabbingMode = .disallowed
        window.minSize = NSSize(width: 480, height: 360)
        window.backgroundColor = Theme.nsPair(0xFFFFFF, 0x000000)
        window.contentView = NSHostingView(rootView: RootView().environmentObject(store))
        window.delegate = self
        window.center()
        if !Self.isTesting { window.setFrameAutosaveName("Browser") }
        window.makeKeyAndOrderFront(nil)
        window.placeTrafficLights()
        // AppKit gives the keyboard to the address field first. A restored page should have it.
        store.focusPage()
        // The page holds focus while these are open, so Escape has to be caught before it gets there.
        escape = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let store = self?.store, event.keyCode == 53, store.menuOpen || store.paletteOpen || store.sunsetStart != nil || store.joking || store.settingsOpen || store.sidebarSheet else { return event }
            store.settingsOpen = false
            store.sidebarSheet = false
            store.joking = false
            store.endSunset()
            store.menuOpen = false
            store.paletteOpen = false
            return nil
        }
        // Black means black: the window buttons go out too.
        lights = store.$sunsetStart.sink { [weak self] start in
            for kind in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] { self?.window.standardWindowButton(kind)?.alphaValue = start == nil ? 1 : 0 }
            self?.placeLightsSoon()
        }
        look = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.placeLightsSoon() }
        }
        waiting.forEach(store.openFromOutside)
        waiting = []
        #if DEBUG
        DebugDriver.start(window: window, store: store)
        #endif
    }

    /// AppKit moves the buttons a moment after the change that caused it, so check a few times.
    private func placeLightsSoon() {
        for delay in [0, 0.02, 0.1, 0.4] { DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.window.placeTrafficLights() } }
    }

    private static let isTesting = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil

    private static var stateFolder: URL {
        if isTesting { return FileManager.default.temporaryDirectory.appendingPathComponent("t3browser-test-\(UUID())") }
        if let custom = UserDefaults.standard.string(forKey: "stateFolder") { return URL(fileURLWithPath: custom) }
        return URL.applicationSupportDirectory.appendingPathComponent("T3 Browser")
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard store != nil else { waiting += urls; return }
        urls.forEach(store.openFromOutside)
        window.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool { window.makeKeyAndOrderFront(nil); return true }
    func applicationShouldTerminate(_ app: NSApplication) -> NSApplication.TerminateReply {
        guard BrowserTab.isDownloading else { return .terminateNow }
        let alert = NSAlert()
        alert.messageText = "A download is still running. Quit anyway?"
        alert.addButton(withTitle: "Quit")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn ? .terminateNow : .terminateCancel
    }
    func applicationWillTerminate(_ note: Notification) { store?.save(); BrowserTab.dropUnfinishedDownloads() }
    func windowDidUpdate(_ note: Notification) { window?.placeTrafficLights() }
    func windowDidResize(_ note: Notification) { window.placeTrafficLights() }
    func windowDidBecomeKey(_ note: Notification) { window?.placeTrafficLights() }
    func windowDidResignKey(_ note: Notification) { window.placeTrafficLights() }
    func windowDidExitFullScreen(_ note: Notification) { window.placeTrafficLights() }

    // MARK: Menu bar

    private func makeMenu() -> NSMenu {
        let bar = NSMenu()
        func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
            let holder = NSMenuItem(), menu = NSMenu(title: title)
            items.forEach(menu.addItem)
            holder.submenu = menu
            bar.addItem(holder)
            return menu
        }
        func item(_ title: String, _ action: Selector?, _ key: String = "", _ flags: NSEvent.ModifierFlags = .command, tag: Int = 0) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.keyEquivalentModifierMask = flags
            item.tag = tag
            return item
        }
        _ = menu("T3 Browser", [
            item("About T3 Browser", #selector(about)), .separator(),
            item("Settings…", #selector(settings), ","), .separator(),
            item("Hide T3 Browser", #selector(NSApplication.hide(_:)), "h"), .separator(),
            item("Quit T3 Browser", #selector(NSApplication.terminate(_:)), "q"),
        ])
        _ = menu("File", [
            item("New Tab", #selector(newTab), "t"), item("New Private Tab", #selector(newPrivateTab), "n", [.command, .shift]), item("Reopen Closed Tab", #selector(reopenTab), "t", [.command, .shift]),
            item("Open Location…", #selector(focusAddress), "l"), .separator(),
            item("Close Tab", #selector(closeTab), "w"), item("Close Window", #selector(NSWindow.performClose(_:)), "w", [.command, .shift]), .separator(),
            item("Print…", #selector(printPage), "p"),
        ])
        _ = menu("Edit", [
            item("Undo", Selector(("undo:")), "z"), item("Redo", Selector(("redo:")), "z", [.command, .shift]), .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"), item("Copy", #selector(NSText.copy(_:)), "c"), item("Copy Page Address", #selector(copyAddress), "c", [.command, .shift]), item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Select All", #selector(NSText.selectAll(_:)), "a"), .separator(), item("Find on Page…", #selector(find), "f"),
        ])
        _ = menu("View", [
            item("Search Everything…", #selector(palette), "k"), item("Toggle Sidebar", #selector(sidebar), "b"), .separator(),
            item("Reload", #selector(reload), "r"), item("Hard Reload", #selector(hardReload), "r", [.command, .shift]), .separator(),
            item("Actual Size", #selector(zoom(_:)), "0", tag: 0), item("Zoom In", #selector(zoom(_:)), "=", tag: 1),
            item("Zoom Out", #selector(zoom(_:)), "-", tag: -1), .separator(),
            item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ])
        _ = menu("History", [
            item("Back", #selector(back), "["), item("Forward", #selector(forward), "]"), item("Show History", #selector(palette), "y"), .separator(),
            item("Clear History…", #selector(clearHistory)),
        ])
        let tabKey = "\t"
        _ = menu("Tabs", [
            item("Pin or Unpin Tab", #selector(pin), "p", [.command, .shift]), .separator(),
            item("Next Tab", #selector(nextTab), tabKey, .control), item("Previous Tab", #selector(previousTab), tabKey, [.control, .shift]), .separator(),
        ] + (1...9).map { item("Tab \($0)", #selector(jump(_:)), "\($0)", tag: $0 - 1) })
        NSApp.windowsMenu = menu("Window", [item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m")])
        return bar
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        // No closing real tabs in the middle of the bit.
        if store.sunsetStart != nil, item.target === self || item.target == nil, item.action != #selector(NSApplication.terminate(_:)) { return false }
        return switch item.action {
        case #selector(back): store.selected?.canReturn == true
        case #selector(forward): store.selected?.canGoForward == true
        case #selector(reopenTab): !store.closed.isEmpty
        case #selector(find), #selector(reload), #selector(hardReload), #selector(zoom(_:)), #selector(printPage): store.selected?.isLoaded == true
        case #selector(jump(_:)): store.tabs.indices.contains(item.tag)
        default: true
        }
    }

    private func showWindow() { if !window.isVisible { window.makeKeyAndOrderFront(nil) } }
    @objc private func newTab() { showWindow(); store.paletteOpen = false; store.newTab() }
    @objc private func reopenTab() { showWindow(); store.reopen() }
    @objc private func focusAddress() { showWindow(); store.paletteOpen = false; store.addressFocus += 1 }
    @objc private func closeTab() { if store.paletteOpen { store.paletteOpen = false } else if store.settingsOpen { store.settingsOpen = false } else if NSApp.keyWindow == nil || window.isKeyWindow, let tab = store.selected { store.close(tab) } else { NSApp.keyWindow?.performClose(nil) } }
    @objc private func find() { store.findOpen = true; store.findFocus += 1 }
    @objc private func palette() { showWindow(); store.menuOpen = false; store.paletteOpen.toggle() }
    @objc private func sidebar() { store.toggleSidebar() }
    @objc private func about() {
        let text = "An unofficial fan project. Not made or endorsed by T3 Tools, Inc.\nFree and open source: \(SunsetScript.repository.absoluteString.dropFirst(8))"
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        NSApp.orderFrontStandardAboutPanel(options: [.credits: NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: center])])
    }
    @objc private func settings() { showWindow(); store.paletteOpen = false; store.menuOpen = false; store.settingsOpen.toggle() }
    @objc private func newPrivateTab() { showWindow(); store.paletteOpen = false; store.newTab(isPrivate: true) }
    @objc func printPage() {
        guard let tab = store.selected, tab.isLoaded else { return }
        let job = tab.webView.printOperation(with: NSPrintInfo.shared)
        // WebKit prints blank pages when this view has no size.
        job.view?.frame = NSRect(x: 0, y: 0, width: 612, height: 792)
        job.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
    }
    @objc private func copyAddress() {
        store.copyAddress()
    }
    @objc private func reload() { store.selected?.reload() }
    @objc private func hardReload() { store.selected?.reload(fromOrigin: true) }
    @objc private func zoom(_ item: NSMenuItem) { store.zoom(item.tag) }
    @objc private func back() { store.selected?.goBack() }
    @objc private func forward() { store.selected?.webView.goForward() }
    @objc private func pin() { if let tab = store.selected { store.togglePin(tab) } }
    @objc private func nextTab() { store.step(1) }
    @objc private func previousTab() { store.step(-1) }
    @objc private func jump(_ item: NSMenuItem) { if store.tabs.indices.contains(item.tag) { store.select(store.tabs[item.tag]) } }
    @objc private func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "Clear history and recently closed tabs?"
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn { store.clearHistory() }
    }
}
