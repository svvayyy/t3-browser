import SwiftUI

extension View {
    /// Lets an empty part of the 52 px top bar move the window. Double-click zooms, like a normal title bar.
    func windowDrag() -> some View {
        background {
            Color.clear.contentShape(.rect)
                .onTapGesture(count: 2) { NSApp.keyWindow?.performZoom(nil) }
                .gesture(WindowDragGesture())
        }
    }
}

/// Catches clicks outside a popup. A clear SwiftUI view lets them fall through to the web page.
struct ClickCatcher: NSViewRepresentable {
    let action: () -> Void
    final class Catcher: NSView {
        var action: (() -> Void)?
        override func mouseDown(with event: NSEvent) { action?() }
        override func rightMouseDown(with event: NSEvent) { action?() }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }
    func makeNSView(context: Context) -> Catcher { Catcher() }
    func updateNSView(_ view: Catcher, context: Context) { view.action = action }
}

struct RootView: View {
    @EnvironmentObject private var store: BrowserStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { window in
            let limit = max(208, window.size.width - 640)
            let width = min(max(store.sidebarWidth, 208), limit)
            let docked = store.sidebarOpen && !store.isNarrow
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    if docked {
                        Sidebar().frame(width: width)
                    }
                    if let tab = store.selected { TabContent(tab: tab) }
                }
                if store.sidebarSheet {
                    ClickCatcher { store.sidebarSheet = false }
                    Sidebar().frame(width: min(max(store.sidebarWidth, 208), window.size.width - 60))
                        .shadow(color: .black.opacity(0.35), radius: 24, x: 8)
                        .transition(reduceMotion ? .opacity : .move(edge: .leading))
                }
                if docked { SidebarEdge(width: width, limit: limit).offset(x: width - 8) }
                IconButton(icon: docked || store.sidebarSheet ? "panel-left-close" : "panel-left", label: "Toggle sidebar (⌘B)", box: 28, glyph: 16) { store.toggleSidebar() }
                    .offset(x: store.isFullScreen ? 10 : 90, y: 12)
                if store.menuOpen, let tab = store.selected {
                    ClickCatcher { store.menuOpen = false }
                    MoreMenu(tab: tab).padding(.top, 44).padding(.trailing, 12).frame(maxWidth: .infinity, alignment: .topTrailing)
                }
                if let notice = store.notice {
                    if notice.isLong || !(docked || store.sidebarSheet) {
                        NoticeText(isFloating: true).padding(.horizontal, 14).frame(height: 36).glass(radius: 10)
                            .frame(maxWidth: 460).fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, docked ? width : 0).padding(.horizontal, 16).padding(.bottom, 16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                            .transition(.opacity)
                    }
                }
                if store.paletteOpen {
                    Palette(top: max(min(window.size.height * 0.25, window.size.height * 0.9 - 420), window.size.height * 0.1, 60), windowHeight: window.size.height)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.98)))
                }
                if store.settingsOpen { SettingsView().transition(.opacity) }
                if let start = store.sunsetStart { SunsetView(start: start, sidebarWidth: docked ? width : nil) }
                if store.joking { JustKidding() }
            }
            .animation(.easeInOut(duration: 0.2), value: store.paletteOpen)
            .animation(.easeInOut(duration: 0.15), value: store.settingsOpen)
            .animation(.easeOut(duration: 0.18), value: store.sidebarSheet)
            .task(id: store.notice?.id) {
                guard let shown = store.notice else { return }
                try? await Task.sleep(for: .seconds(shown.action == nil ? 4 : 6))
                if !Task.isCancelled, store.notice == shown { store.notice = nil }
            }
            .animation(.easeOut(duration: 0.15), value: store.notice)
            .onChange(of: window.size.width < 768, initial: true) { _, narrow in store.isNarrow = narrow }
        }
        .ignoresSafeArea()
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification)) { _ in store.isFullScreen = true }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willExitFullScreenNotification)) { _ in store.isFullScreen = false }
    }
}

private struct SidebarEdge: View {
    let width: CGFloat
    let limit: CGFloat
    @EnvironmentObject private var store: BrowserStore
    @State private var hovering = false
    @State private var start: CGFloat?

    var body: some View {
        Color.clear.frame(width: 16).frame(maxHeight: .infinity).contentShape(.rect)
            .overlay { Theme.border.frame(width: 2).opacity(hovering || start != nil ? 1 : 0) }
            .onHover { inside in
                hovering = inside
                if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() }
            }
            .onTapGesture(count: 2) { store.sidebarWidth = 256 }
            .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .global)
                .onChanged { drag in
                    let from = start ?? width
                    start = from
                    store.sidebarWidth = min(max((from + drag.translation.width).rounded(), 208), limit)
                }
                .onEnded { _ in start = nil })
            .padding(.top, Theme.topBar)
    }
}

struct MoreMenu: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject private var store: BrowserStore

    var body: some View {
        VStack(spacing: 0) {
            MenuRow(title: "Find on page", keys: "⌘F", enabled: tab.isLoaded) { store.findOpen = true }
            MenuRow(title: "Hard reload", keys: "⇧⌘R", enabled: tab.isLoaded) { tab.reload(fromOrigin: true) }
            MenuRow(title: tab.isPinned ? "Unpin tab" : "Pin tab", keys: "⇧⌘P") { store.togglePin(tab) }
            line
            HStack(spacing: 4) {
                Text("Zoom").font(.system(size: 14)).foregroundStyle(Theme.text)
                Spacer()
                IconButton(icon: "minus", label: "Zoom out") { store.zoom(-1) }
                Text("\(Int((tab.zoom * 100).rounded()))%").font(.system(size: 12)).monospacedDigit().foregroundStyle(Theme.muted).frame(width: 48)
                IconButton(icon: "plus", label: "Zoom in") { store.zoom(1) }
                IconButton(icon: "rotate-ccw", label: "Reset zoom") { store.zoom(0) }
            }
            .padding(.leading, 8).frame(height: 28).disabled(!tab.isLoaded)
            line
            MenuRow(title: "New private tab", keys: "⇧⌘N") { store.newTab(isPrivate: true) }
            MenuRow(title: "Print…", keys: "⌘P", enabled: tab.isLoaded) { NSApp.sendAction(#selector(AppDelegate.printPage), to: nil, from: nil) }
            MenuRow(title: "Settings", keys: "⌘,") { store.settingsOpen = true }
        }
        .padding(4).frame(width: 240).glass(radius: 8)
        .onExitCommand { store.menuOpen = false }
    }

    private var line: some View { Theme.border.frame(height: 1).padding(.horizontal, 8).padding(.vertical, 4) }
}

private struct MenuRow: View {
    let title: String
    var keys = ""
    var chosen = false
    var enabled = true
    let action: () -> Void
    @EnvironmentObject private var store: BrowserStore
    @State private var hovering = false

    var body: some View {
        Button { store.menuOpen = false; action() } label: {
            HStack {
                Text(title).font(.system(size: 14)).foregroundStyle(Theme.text)
                Spacer()
                Text(keys).font(.system(size: 12, weight: .medium)).tracking(1.2).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 8).frame(height: 28)
            .background(chosen ? Theme.text.opacity(0.08) : hovering && enabled ? Theme.accent : .clear, in: .rect(cornerRadius: 4)).contentShape(.rect)
        }
        .buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.64).onHover { hovering = $0 }
    }
}
