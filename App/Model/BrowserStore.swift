import AppKit
import Combine
import WebKit

struct SavedTab: Codable, Equatable { var title: String; var url: URL?; var isPinned = false }
struct Visit: Codable, Equatable, Identifiable {
    var title: String
    var url: URL
    var date: Date
    var count = 1
    var id: URL { url }

    init(title: String, url: URL, date: Date, count: Int = 1) { self.title = title; self.url = url; self.date = date; self.count = count }
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        title = try box.decode(String.self, forKey: .title)
        url = try box.decode(URL.self, forKey: .url)
        date = try box.decode(Date.self, forKey: .date)
        count = (try? box.decode(Int.self, forKey: .count)) ?? 1
    }
}

private struct SavedState: Codable {
    var tabs: [SavedTab] = []
    var selected = 0
    var closed: [SavedTab] = []
    var history: [Visit] = []
    var sidebarOpen = true
    var sidebarWidth = 256.0
    var appearance: String?
    var preferences: Preferences?
    var zooms: [String: Double]?
}

struct Notice: Equatable {
    let id = UUID()
    var text: String
    var action: String?
    var file: URL?
    var isLong: Bool { text.count > 14 }
}

@MainActor
final class BrowserStore: ObservableObject {
    static let zoomSteps = [0.25, 0.33, 0.5, 0.67, 0.75, 0.8, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2, 2.5, 3, 4, 5]

    @Published private(set) var tabs: [BrowserTab] = []
    @Published var selectedID: UUID?
    @Published private(set) var closed: [SavedTab] = []
    @Published private(set) var history: [Visit] = []
    @Published var sidebarOpen = true
    @Published var sidebarWidth = 256.0
    @Published var preferences = Preferences() { didSet { applyPreferences() } }
    @Published var settingsOpen = false
    /// In a narrow window the sidebar slides over the page instead of squeezing it.
    @Published var isNarrow = false { didSet { if isNarrow != oldValue { sidebarSheet = false } } }
    @Published var sidebarSheet = false
    @Published var isFullScreen = false
    private var zooms: [String: Double] = [:]
    @Published var trick: (kind: Trick, page: NSImage)?
    private var closedAt = Date.distantPast
    private var copies = (day: "", count: 0)
    private var bragged = false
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
    func newTab(_ url: URL? = nil, select: Bool = true, popup: WKWebViewConfiguration? = nil, isPrivate: Bool = false) -> BrowserTab {
        let tab = BrowserTab(title: url?.host ?? (isPrivate ? "Private tab" : "New tab"), url: url, isPrivate: isPrivate, popupConfiguration: popup)
        connect(tab)
        tabs.append(tab)
        if tabs.count == 150, !bragged { bragged = true; notice = Notice(text: "150 tabs. None of them are syncing anywhere.") }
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
        sidebarSheet = false
        if tab.url != nil { focusPage() }
    }

    func close(_ tab: BrowserTab) { close(tab, quietly: false) }

    private func close(_ tab: BrowserTab, quietly: Bool) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        if let url = tab.url, !tab.isPrivate, !quietly {
            closed.insert(SavedTab(title: tab.title, url: url, isPinned: tab.isPinned), at: 0)
            closed = Array(closed.prefix(20))
            closedAt = Date()
            let wasLast = !tabs.contains { $0.id != tab.id && $0.url != nil }
            notice = Notice(text: wasLast ? "That's every tab. Until next time, peace nerds." : "Closed tab", action: "Undo")
        }
        tab.shutDown()
        tabs.remove(at: index)
        if tab.isPrivate, !tabs.contains(where: \.isPrivate) { BrowserTab.forgetPrivateData() }
        if tabs.isEmpty { newTab() } else if selectedID == tab.id { select(tabs[min(index, tabs.count - 1)]) }
    }

    func reopen(at index: Int = 0) {
        guard closed.indices.contains(index) else { return }
        let saved = closed.remove(at: index)
        let tab = newTab(saved.url)
        tab.title = saved.title
        if saved.isPinned { togglePin(tab) }
        notice = Date().timeIntervalSince(closedAt) < 3 ? Notice(text: "I was wrong. Tab's back.") : nil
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
        guard let url = AddressParser.url(for: text, engine: preferences.searchEngine) else { return }
        open(url)
    }

    func open(_ url: URL) {
        if let selected { selected.load(url); focusPage() } else { newTab(url) }
    }

    /// For links from other apps: fills the blank tab when one is showing.
    func openFromOutside(_ url: URL) {
        if let selected, selected.url == nil, !selected.isLoaded, !selected.isPrivate { selected.load(url) } else { newTab(url) }
        focusPage()
    }

    func focusPage() {
        // Asking a blank tab for its web view would create one and hide the new tab page.
        guard let tab = selected, tab.isLoaded || tab.url != nil else { return }
        let view = tab.webView
        DispatchQueue.main.async { if let window = view.window { window.makeFirstResponder(view) } else { view.focusWhenShown = true } }
    }

    func zoom(_ direction: Int) {
        guard let tab = selected, tab.isLoaded else { return }
        switch direction {
        case 0: tab.zoom = 1
        case 1...: tab.zoom = Self.zoomSteps.first { $0 > tab.zoom + 0.001 } ?? tab.zoom
        default: tab.zoom = Self.zoomSteps.last { $0 < tab.zoom - 0.001 } ?? tab.zoom
        }
        if let host = tab.url?.host, !tab.isPrivate { zooms[host] = tab.zoom == 1 ? nil : tab.zoom }
        tab.fitSoon()
        objectWillChange.send()
    }

    func toggleSidebar() { if isNarrow { sidebarSheet.toggle() } else { sidebarOpen.toggle() } }

    func suggestions(for text: String) -> [Suggestion] {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard let url = AddressParser.url(for: query, engine: preferences.searchEngine) else { return [] }
        let isSearch = url == preferences.searchEngine.url(for: query)
        var list = [Suggestion(kind: isSearch ? .search : .go, title: query, detail: isSearch ? "Search \(preferences.searchEngine.rawValue)" : "Open", url: url)]
        let open = tabs.filter { $0.id != selectedID && !$0.isPrivate }
        for visit in Suggestions.matches(query, in: history) where visit.url != url {
            let tab = open.first { $0.url == visit.url }
            list.append(Suggestion(kind: tab == nil ? .history : .tab, title: visit.title, detail: tab == nil ? Suggestions.plain(visit.url) : "Switch to tab", url: visit.url, tab: tab?.id))
        }
        return list
    }

    func choose(_ suggestion: Suggestion) {
        if let tab = tabs.first(where: { $0.id == suggestion.tab }) { select(tab); focusPage() } else { open(suggestion.url) }
    }

    func copyAddress() {
        guard let url = selected?.url else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)
        let today = Date().formatted(.iso8601.year().month().day())
        copies = (today, copies.day == today ? copies.count + 1 : 1)
        notice = Notice(text: copies.count == 10 ? "Link copied. That's 10 today. ⌘C is getting jealous." : "Link copied")
    }

    func setAppearance(_ look: String) {
        let hour = Calendar.current.component(.hour, from: Date())
        guard look == "light", preferences.appearance != "light", hour >= 22 || hour < 6 else { preferences.appearance = look; return }
        notice = Notice(text: "Flashbang warning.")
        Task { try? await Task.sleep(for: .seconds(1)); preferences.appearance = look }
    }

    func land(_ kind: Trick) {
        guard trick == nil, let tab = selected, tab.isLoaded, tab.failure == nil else { notice = Notice(text: "Open a page first. Can't flip nothing."); return }
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { notice = Notice(text: "Landed it. You had to be there."); return }
        tab.webView.takeSnapshot(with: nil) { [weak self] image, _ in
            if let image { self?.trick = (kind, image) }
        }
    }

    func finishTrick() {
        guard let done = trick else { return }
        trick = nil
        notice = Notice(text: done.kind.landed)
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
        tab.fitsWidth = preferences.fitNarrowPages
        tab.didCommitPage = { [weak self] tab in
            let wanted = tab.url?.host.flatMap { self?.zooms[$0] } ?? 1
            if !tab.isPrivate, tab.zoom != wanted { tab.zoom = wanted }
        }
        tab.openInNewTab = { [weak self, weak opener = tab] request, configuration in
            guard let self else { return nil }
            let tab = self.newTab(request?.url, select: configuration != nil, popup: configuration, isPrivate: opener?.isPrivate ?? false)
            if configuration != nil { tab.openerID = opener?.id }
            return configuration == nil ? nil : tab.webView
        }
        tab.didFinishPage = { [weak self] in self?.record($0) }
        tab.requestClose = { [weak self] tab in
            guard let self else { return }
            // A sign-in window goes back to the page that opened it, and closing itself is not worth an Undo.
            if self.selectedID == tab.id, let opener = self.tabs.first(where: { $0.id == tab.openerID }) { self.select(opener) }
            self.close(tab, quietly: true)
        }
        tab.didDownload = { [weak self] in self?.notice = $0 }
    }

    private func record(_ tab: BrowserTab) {
        guard !tab.isPrivate, let url = tab.url, ["http", "https"].contains(url.scheme ?? "") else { return }
        let earlier = history.first { $0.url == url }?.count ?? 0
        history.removeAll { $0.url == url }
        history.insert(Visit(title: tab.title, url: url, date: Date(), count: earlier + 1), at: 0)
        if history.count > 1000 { history.removeLast(history.count - 1000) }
    }

    // MARK: Saving

    func applyPreferences() {
        PageView.smoothScrolling = preferences.smoothScrolling
        tabs.forEach { $0.fitsWidth = preferences.fitNarrowPages }
        NSApp?.appearance = switch preferences.appearance {
        case "light": NSAppearance(named: .aqua)
        case "dark": NSAppearance(named: .darkAqua)
        default: nil
        }
    }

    func save() {
        let kept = tabs.filter { $0.url != nil && !$0.isPrivate }
        let state = SavedState(tabs: kept.map { SavedTab(title: $0.title, url: $0.url, isPinned: $0.isPinned) },
                               selected: kept.firstIndex { $0.id == selectedID } ?? 0, closed: closed, history: history,
                               sidebarOpen: sidebarOpen, sidebarWidth: sidebarWidth, preferences: preferences, zooms: zooms)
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
        var saved = state.preferences ?? Preferences()
        if state.preferences == nil, let old = state.appearance { saved.appearance = old }
        zooms = state.zooms ?? [:]
        preferences = saved
        tabs = state.tabs.map { BrowserTab(title: $0.title, url: $0.url, isPinned: $0.isPinned) }
        tabs.forEach(connect)
        if tabs.isEmpty { newTab() } else { selectedID = tabs[min(max(state.selected, 0), tabs.count - 1)].id }
    }
}
