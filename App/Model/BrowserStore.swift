import AppKit
import Combine
import WebKit

struct SavedTab: Codable, Equatable { var title: String; var url: URL?; var isPinned = false }
struct Visit: Codable, Equatable, Identifiable { var title: String; var url: URL; var date: Date; var id: URL { url } }

private struct SavedState: Codable {
    var tabs: [SavedTab] = []
    var selected = 0
    var closed: [SavedTab] = []
    var history: [Visit] = []
    var sidebarOpen = true
    var sidebarWidth = 256.0
    var appearance = "system"
}

struct Notice: Equatable { let id = UUID(); var text: String; var action: String?; var file: URL? }

@MainActor
final class BrowserStore: ObservableObject {
    static let zoomSteps = [0.25, 0.33, 0.5, 0.67, 0.75, 0.8, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2, 2.5, 3, 4, 5]

    @Published private(set) var tabs: [BrowserTab] = []
    @Published var selectedID: UUID?
    @Published private(set) var closed: [SavedTab] = []
    @Published private(set) var history: [Visit] = []
    @Published var sidebarOpen = true
    @Published var sidebarWidth = 256.0
    @Published var appearance = "system" { didSet { applyAppearance() } }
    @Published var paletteOpen = false
    @Published var findOpen = false
    @Published var menuOpen = false
    @Published private(set) var sunsetStart: Date?
    @Published var joking = false
    @Published var addressFocus = 0
    @Published var findFocus = 0
    @Published var notice: Notice?

    private let file: URL
    private var saves: AnyCancellable?

    init(folder: URL) {
        file = folder.appendingPathComponent("state.json")
        restore()
        saves = objectWillChange.debounce(for: .seconds(1), scheduler: RunLoop.main).sink { [weak self] in self?.save() }
    }

    var selected: BrowserTab? { tabs.first { $0.id == selectedID } }
    var pinned: [BrowserTab] { tabs.filter(\.isPinned) }
    var unpinned: [BrowserTab] { tabs.filter { !$0.isPinned } }

    // MARK: Tabs

    @discardableResult
    func newTab(_ url: URL? = nil, select: Bool = true, popup: WKWebViewConfiguration? = nil) -> BrowserTab {
        let tab = BrowserTab(url: url, popupConfiguration: popup)
        connect(tab)
        tabs.append(tab)
        if select { self.select(tab) }
        if url != nil || popup != nil { _ = tab.webView }
        if url == nil, popup == nil, select { addressFocus += 1 }
        return tab
    }

    func select(_ tab: BrowserTab) {
        guard selectedID != tab.id else { return }
        if findOpen { findOpen = false }
        menuOpen = false
        selectedID = tab.id
        if tab.url != nil { focusPage() }
    }

    func close(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        if let url = tab.url {
            closed.insert(SavedTab(title: tab.title, url: url, isPinned: tab.isPinned), at: 0)
            closed = Array(closed.prefix(20))
            notice = Notice(text: "Closed tab", action: "Undo")
        }
        tab.shutDown()
        tabs.remove(at: index)
        if tabs.isEmpty { newTab() } else if selectedID == tab.id { select(tabs[min(index, tabs.count - 1)]) }
    }

    func reopen(at index: Int = 0) {
        guard closed.indices.contains(index) else { return }
        let saved = closed.remove(at: index)
        let tab = newTab(saved.url)
        tab.title = saved.title
        if saved.isPinned { togglePin(tab) }
        notice = nil
    }

    func togglePin(_ tab: BrowserTab) {
        tab.isPinned.toggle()
        tabs = pinned + unpinned
    }

    func move(_ id: UUID, onto target: BrowserTab) {
        guard id != target.id, let from = tabs.firstIndex(where: { $0.id == id }),
              let to = tabs.firstIndex(where: { $0.id == target.id }) else { return }
        let tab = tabs.remove(at: from)
        tab.isPinned = target.isPinned
        tabs.insert(tab, at: to)
    }

    func step(_ offset: Int) {
        guard let index = tabs.firstIndex(where: { $0.id == selectedID }) else { return }
        select(tabs[(index + offset + tabs.count) % tabs.count])
    }

    func go(_ text: String) {
        guard let url = AddressParser.url(for: text) else { return }
        open(url)
    }

    func open(_ url: URL) {
        if let selected { selected.load(url); focusPage() } else { newTab(url) }
    }

    /// For links from other apps: fills the blank tab when one is showing.
    func openFromOutside(_ url: URL) {
        if let selected, selected.url == nil, !selected.isLoaded { selected.load(url) } else { newTab(url) }
        focusPage()
    }

    func focusPage() {
        guard let view = selected?.webView else { return }
        DispatchQueue.main.async { view.window?.makeFirstResponder(view) }
    }

    func zoom(_ direction: Int) {
        guard let view = selected?.webView else { return }
        let now = view.pageZoom
        switch direction {
        case 0: view.pageZoom = 1
        case 1...: view.pageZoom = Self.zoomSteps.first { $0 > now + 0.001 } ?? now
        default: view.pageZoom = Self.zoomSteps.last { $0 < now - 0.001 } ?? now
        }
        objectWillChange.send()
    }

    func sunset() {
        guard sunsetStart == nil else { return }
        paletteOpen = false; menuOpen = false; findOpen = false; joking = false
        NSApp?.keyWindow?.makeFirstResponder(nil)
        sunsetStart = Date()
    }

    func endSunset() {
        guard sunsetStart != nil else { return }
        sunsetStart = nil
        joking = true
    }

    func clearHistory() { history = []; closed = [] }

    private func connect(_ tab: BrowserTab) {
        tab.openInNewTab = { [weak self] request, configuration in
            guard let self else { return nil }
            let tab = self.newTab(request?.url, select: configuration != nil, popup: configuration)
            return configuration == nil ? nil : tab.webView
        }
        tab.didFinishPage = { [weak self] in self?.record($0) }
        tab.requestClose = { [weak self] in self?.close($0) }
        tab.didDownload = { [weak self] in self?.notice = $0 }
    }

    private func record(_ tab: BrowserTab) {
        guard let url = tab.url, ["http", "https"].contains(url.scheme ?? "") else { return }
        history.removeAll { $0.url == url }
        history.insert(Visit(title: tab.title, url: url, date: Date()), at: 0)
        if history.count > 1000 { history.removeLast(history.count - 1000) }
    }

    // MARK: Saving

    func applyAppearance() {
        NSApp?.appearance = switch appearance {
        case "light": NSAppearance(named: .aqua)
        case "dark": NSAppearance(named: .darkAqua)
        default: nil
        }
    }

    func save() {
        let kept = tabs.filter { $0.url != nil }
        let state = SavedState(tabs: kept.map { SavedTab(title: $0.title, url: $0.url, isPinned: $0.isPinned) },
                               selected: kept.firstIndex { $0.id == selectedID } ?? 0, closed: closed, history: history,
                               sidebarOpen: sidebarOpen, sidebarWidth: sidebarWidth, appearance: appearance)
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(state).write(to: file, options: .atomic)
        } catch { NSLog("Could not save browser state: %@", error.localizedDescription) }
    }

    private func restore() {
        var state = SavedState()
        if let data = try? Data(contentsOf: file) {
            if let saved = try? JSONDecoder().decode(SavedState.self, from: data) { state = saved } else {
                // Keep an unreadable file instead of saving over it.
                try? FileManager.default.moveItem(at: file, to: file.appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970))"))
            }
        }
        closed = state.closed
        history = state.history
        sidebarOpen = state.sidebarOpen
        sidebarWidth = state.sidebarWidth
        appearance = state.appearance
        tabs = state.tabs.map { BrowserTab(title: $0.title, url: $0.url, isPinned: $0.isPinned) }
        tabs.forEach(connect)
        if tabs.isEmpty { newTab() } else { selectedID = tabs[min(max(state.selected, 0), tabs.count - 1)].id }
    }
}
