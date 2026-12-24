import SwiftUI

private struct PaletteItem: Identifiable {
    let id: String
    let icon: String
    var favicon: NSImage?
    let title: String
    var detail: String?
    var keys = ""
    var keywords = ""
    let run: () -> Void
}

struct Palette: View {
    @EnvironmentObject private var store: BrowserStore
    @State private var query = ""
    @State private var selection = 0
    @FocusState private var focused: Bool
    let top: CGFloat
    let windowHeight: CGFloat

    var body: some View {
        let groups = self.groups
        let items = groups.flatMap(\.items)
        ZStack(alignment: .top) {
            Theme.canvas.opacity(0.62).allowsHitTesting(false)
            ClickCatcher { store.paletteOpen = false }
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Icon("search").foregroundStyle(Theme.muted.opacity(0.8))
                    TextField("Search tabs, history, and commands...", text: $query)
                        .textFieldStyle(.plain).font(.system(size: 14)).focused($focused)
                        .onSubmit { run(items) }
                        .onKeyPress(.downArrow) { selection = min(selection + 1, max(items.count - 1, 0)); return .handled }
                        .onKeyPress(.upArrow) { selection = max(selection - 1, 0); return .handled }
                }
                .padding(.horizontal, 17).frame(height: 48)
                list(groups)
                HStack(spacing: 12) {
                    hint(["↑", "↓"], "Navigate"); hint(["Enter"], "Select"); hint(["Esc"], "Close")
                    Spacer()
                }
                .padding(.horizontal, 16).frame(height: 41).background(Theme.text.opacity(0.025))
                .overlay(alignment: .top) { Theme.text.opacity(0.07).frame(height: 1) }
            }
            .clipShape(.rect(cornerRadius: 16)).glass(radius: 16)
            .frame(maxWidth: 576).padding(.horizontal, 16).padding(.top, top)
        }
        .onExitCommand { store.paletteOpen = false }
        .onAppear { focused = true }
        .onDisappear {
            // Hand the keyboard back to the page, unless the command already put it somewhere.
            if NSApp.keyWindow?.firstResponder is NSWindow || NSApp.keyWindow == nil { store.focusPage() }
        }
        .onChange(of: query) { selection = 0 }
    }

    private func list(_ groups: [(name: String, items: [PaletteItem])]) -> some View {
        let order = Dictionary(uniqueKeysWithValues: groups.flatMap(\.items).enumerated().map { ($1.id, $0) })
        let height = groups.reduce(10.0) { $0 + 34 + $1.items.reduce(0) { $0 + ($1.detail == nil ? 32 : 48) } }
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(groups, id: \.name) { group in
                        Text(group.name).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted).padding(.horizontal, 8).frame(height: 28)
                            .padding(.top, group.name == groups.first?.name ? 0 : 6)
                        ForEach(group.items) { item in
                            let index = order[item.id] ?? 0
                            row(item, selected: index == selection).id(item.id)
                                .onContinuousHover { phase in if case .active = phase, NSEvent.pressedMouseButtons == 0, selection != index, mouseMoved { selection = index } }
                                .onTapGesture { store.paletteOpen = false; item.run() }
                        }
                    }
                }
                .padding(8)
            }
            .frame(height: min(height, 331, max(windowHeight - top - 48 - 41 - 16, 80)))
            .onChange(of: selection) { if let id = order.first(where: { $0.value == selection })?.key { proxy.scrollTo(id) } }
        }
    }

    /// Scrolling slides rows under a still pointer. Only a real move may change the selection.
    private var mouseMoved: Bool { NSApp.currentEvent?.type == .mouseMoved || NSApp.currentEvent?.type == .mouseEntered }

    private func row(_ item: PaletteItem, selected: Bool) -> some View {
        HStack(spacing: 8) {
            if let favicon = item.favicon { Favicon(image: favicon) } else { Icon(item.icon).foregroundStyle(Theme.muted) }
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title).font(.system(size: 14)).foregroundStyle(Theme.text)
                if let detail = item.detail { Text(detail).font(.system(size: 12)).foregroundStyle(Theme.muted) }
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            HStack(spacing: 4) { ForEach(Array(item.keys.enumerated()), id: \.offset) { KeyCap(text: String($0.element)) } }
        }
        .padding(.horizontal, 8).frame(height: item.detail == nil ? 32 : 48)
        .background(selected ? Theme.paletteRow : .clear, in: .rect(cornerRadius: 8)).contentShape(.rect)
        .accessibilityElement(children: .combine).accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private func hint(_ keys: [String], _ label: String) -> some View {
        HStack(spacing: 4) {
            ForEach(keys, id: \.self) { KeyCap(text: $0) }
            Text(label).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.muted)
        }
    }

    private func run(_ items: [PaletteItem]) {
        guard items.indices.contains(selection) else { return }
        store.paletteOpen = false
        items[selection].run()
    }

    private var groups: [(name: String, items: [PaletteItem])] {
        let text = query.trimmingCharacters(in: .whitespaces)
        var result: [(name: String, items: [PaletteItem])] = []
        let tabs = rank(store.tabs.filter { $0.url != nil && (!text.isEmpty || $0.id != store.selectedID) }.map { tab in
            PaletteItem(id: "tab-\(tab.id)", icon: "earth", favicon: tab.favicon, title: tab.title, detail: tab.url?.host,
                        keywords: tab.url?.absoluteString ?? "") { store.select(tab) }
        }, limit: 6)
        let history = rank(store.history.map { visit in
            PaletteItem(id: "visit-\(visit.url)", icon: "history", title: visit.title, detail: visit.url.absoluteString,
                        keywords: visit.url.absoluteString) { store.open(visit.url) }
        }, limit: text.isEmpty ? 8 : 12)
        let actions = rank(commands, limit: 12)
        // Typing the start of a command means the command, not a web search for it.
        let wantsAction = text.count >= 3 && actions.contains { $0.title.lowercased().hasPrefix(text.lowercased()) }
        if wantsAction { result.append(("Actions", actions)) }
        if !text.isEmpty, let url = AddressParser.url(for: text, engine: store.preferences.searchEngine) {
            let isSearch = url == store.preferences.searchEngine.url(for: text)
            result.append(("Go", [PaletteItem(id: "go", icon: isSearch ? "search" : "globe", title: isSearch ? "Search the web for “\(text)”" : "Open \(text)") { store.open(url) }]))
        } else { result.append(("Actions", actions)) }
        result += [("Open tabs", tabs), ("History", history)]
        if !text.isEmpty, !wantsAction { result.append(("Actions", actions)) }
        return result.filter { !$0.items.isEmpty }
    }

    private func rank(_ items: [PaletteItem], limit: Int) -> [PaletteItem] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return Array(items.prefix(limit)) }
        let scored = items.enumerated().compactMap { index, item in
            PaletteSearch.score(query, title: item.title, keywords: item.keywords).map { (score: $0, index: index, item: item) }
        }
        return scored.sorted { $0.score == $1.score ? $0.index < $1.index : $0.score > $1.score }.prefix(limit).map(\.item)
    }

    private var commands: [PaletteItem] {
        var list = [
            PaletteItem(id: "new", icon: "plus", title: "New tab", keys: "⌘T") { store.newTab() },
            PaletteItem(id: "copy", icon: "link", title: "Copy page address", keys: "⇧⌘C", keywords: "url link") { store.copyAddress() },
            PaletteItem(id: "sidebar", icon: "panel-left", title: "Toggle sidebar", keys: "⌘B") { store.toggleSidebar() },
        ]
        if let tab = store.selected {
            list.append(PaletteItem(id: "pin", icon: tab.isPinned ? "pin-off" : "pin", title: tab.isPinned ? "Unpin tab" : "Pin tab", keys: "⇧⌘P") { store.togglePin(tab) })
        }
        list.append(PaletteItem(id: "sunset", icon: "sunset", title: "Sunset this browser", keywords: "shut down kill quit arc farewell") { store.sunset() })
        if !store.closed.isEmpty { list.append(PaletteItem(id: "reopen", icon: "undo-2", title: "Reopen closed tab", keys: "⇧⌘T") { store.reopen() }) }
        for (value, name) in [("system", "System"), ("light", "Light"), ("dark", "Dark")] where value != store.preferences.appearance && !query.isEmpty {
            list.append(PaletteItem(id: "look-\(value)", icon: "palette", title: "Appearance: \(name)", keywords: "theme mode") { store.setAppearance(value) })
        }
        if query.count >= 3 {
            list.append(PaletteItem(id: "kickflip", icon: "refresh-cw", title: "Do a kickflip", keywords: "skate trick") { store.land(.kickflip) })
            list.append(PaletteItem(id: "tre", icon: "refresh-cw", title: "Do a tre flip", keywords: "skate trick 360") { store.land(.treFlip) })
        }
        if !query.isEmpty {
            list.append(PaletteItem(id: "private", icon: "hat-glasses", title: "New private tab", keys: "⇧⌘N", keywords: "incognito") { store.newTab(isPrivate: true) })
            list.append(PaletteItem(id: "settings", icon: "settings", title: "Settings", keys: "⌘,", keywords: "preferences search engine default browser") { store.settingsOpen = true })
        }
        if !query.isEmpty { list.append(PaletteItem(id: "clear", icon: "trash-2", title: "Clear history", keywords: "delete") { store.clearHistory() }) }
        return list
    }
}

struct KeyCap: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
            .padding(.horizontal, 4).frame(minWidth: 20).frame(height: 20).background(Theme.text.opacity(0.07), in: .rect(cornerRadius: 4))
    }
}
