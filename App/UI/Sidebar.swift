import SwiftUI
import UniformTypeIdentifiers

struct Sidebar: View {
    @EnvironmentObject private var store: BrowserStore
    @State private var showClosed = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text("T3").foregroundStyle(Theme.sidebarText)
                Text("Browser").foregroundStyle(Theme.muted)
                Spacer(minLength: 0)
            }
            .font(.system(size: 14, weight: .medium)).tracking(-0.35).lineLimit(1)
            .padding(.leading, 130)
            .frame(height: Theme.topBar)
            .windowDrag()

            HStack(spacing: 4) {
                SearchRow { store.paletteOpen = true }
                IconButton(icon: "plus", label: "New tab (⌘T)", box: 28, glyph: 16, tint: Theme.sidebarIcon, hoverFill: Theme.rowHover) { store.newTab() }
            }
            .padding(8)

            ScrollViewReader { list in
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(store.tabs) { TabRow(tab: $0) }
                    }
                    .padding(.horizontal, 8).padding(.bottom, 8)
                    .animation(.easeOut(duration: 0.15), value: store.tabs.map(\.id))
                }
                .scrollIndicators(.never)
                // After the new row exists, or there is nothing to scroll to yet.
                .onChange(of: store.selectedID, initial: true) { _, id in if let id { DispatchQueue.main.async { list.scrollTo(id) } } }
            }

            if !store.closed.isEmpty { closedShelf }
            footer
        }
        .background { ZStack { Theme.sidebar; Grain() } }
        .overlay(alignment: .trailing) { Theme.border.frame(width: 1) }
    }

    private var closedShelf: some View {
        VStack(spacing: 1) {
            Button { showClosed.toggle() } label: {
                HStack(spacing: 8) {
                    Text("Recently closed").font(.system(size: 12, weight: .medium))
                    Spacer()
                    Text("\(store.closed.count)").font(.system(size: 12)).monospacedDigit()
                    Icon("chevron-down", 12).rotationEffect(.degrees(showClosed ? 0 : -90))
                }
                .foregroundStyle(Theme.muted).padding(.horizontal, 10).frame(height: 32).contentShape(.rect)
            }
            .buttonStyle(.plain)
            if showClosed {
                ForEach(Array(store.closed.prefix(6).enumerated()), id: \.offset) { index, saved in
                    ClosedRow(title: saved.title) { store.reopen(at: index) }
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private var footer: some View {
        HStack(spacing: 4) {
            IconButton(icon: "history", label: "History (⌘Y)", box: 32, glyph: 16, tint: Theme.sidebarIcon, hoverFill: Theme.rowHover) { store.paletteOpen = true }
            IconButton(icon: "palette", label: "Switch between light and dark", box: 32, glyph: 16, tint: Theme.sidebarIcon, hoverFill: Theme.rowHover) {
                store.setAppearance(NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? "light" : "dark")
            }
            IconButton(icon: "settings", label: "Settings (⌘,)", box: 32, glyph: 16, tint: Theme.sidebarIcon, hoverFill: Theme.rowHover) { store.sidebarSheet = false; store.settingsOpen = true }
            Spacer(minLength: 4)
            // ViewThatFits keeps showing its last child after both turn empty, so take the whole thing away.
            if let notice = store.notice, !notice.isLong {
                ViewThatFits(in: .horizontal) { NoticeText(); NoticeText(isShort: true) }.id(notice.id)
            }
        }
        .padding(EdgeInsets(top: 4, leading: 8, bottom: 8, trailing: 8))
    }
}

/// Short messages: "Closed tab, Undo". Long ones do not fit beside the buttons, so RootView floats those over the page.
struct NoticeText: View {
    var isFloating = false
    /// Only the action, for a sidebar too narrow for both.
    var isShort = false
    @EnvironmentObject private var store: BrowserStore

    var body: some View {
        if let notice = store.notice, isFloating || !notice.isLong {
            HStack(spacing: isFloating ? 10 : 4) {
                if !isShort || notice.action == nil { Text(notice.text).foregroundStyle(isFloating ? Theme.text : Theme.muted).truncationMode(.middle) }
                if let action = notice.action {
                    Button(action) {
                        store.notice = nil
                        if let file = notice.file { NSWorkspace.shared.activateFileViewerSelecting([file]) } else { store.reopen() }
                    }
                    .buttonStyle(.plain).fontWeight(.medium).foregroundStyle(isFloating ? Theme.primaryText : Theme.sidebarText)
                }
            }
            .font(.system(size: isFloating ? 13 : 11)).lineLimit(1).padding(.trailing, isFloating ? 0 : 6)
        }
    }
}

private struct SearchRow: View {
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Icon("search", 16)
                Text("Search").font(.system(size: 14, weight: .medium))
                Spacer()
                Text("⌘K").font(.system(size: 12, weight: .medium)).opacity(hovering ? 1 : 0)
            }
            .foregroundStyle(hovering ? Theme.sidebarText : Theme.muted)
            .padding(.horizontal, 8).frame(height: 32)
            .background(hovering ? Theme.rowHover : .clear, in: .rect(cornerRadius: 6))
            .contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { hovering = $0 }
    }
}

private struct ClosedRow: View {
    let title: String
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Icon("undo-2", 14).frame(width: 16)
                Text(title).font(.system(size: 14)).lineLimit(1)
                Spacer(minLength: 0)
            }
            .foregroundStyle(hovering ? Theme.sidebarText : Theme.muted)
            .padding(.horizontal, 10).frame(height: 36)
            .background(hovering ? Theme.rowHover : .clear, in: .rect(cornerRadius: 6))
            .contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { hovering = $0 }
    }
}

struct Favicon: View {
    let image: NSImage?
    var size: CGFloat = 16
    var body: some View {
        if let image {
            Image(nsImage: image).resizable().interpolation(.high).scaledToFit().frame(width: size, height: size).clipShape(.rect(cornerRadius: size / 4)).foregroundStyle(Theme.text)
        } else { Icon("earth", size).foregroundStyle(Theme.muted) }
    }
}

struct TabRow: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject private var store: BrowserStore
    @State private var hovering = false
    @State private var closeHover = false
    @Environment(\.colorScheme) private var colorScheme

    private var isOpen: Bool { store.selectedID == tab.id }

    var body: some View {
        HStack(spacing: 10) {
            Group { if tab.isLoading { Spinner().foregroundStyle(Theme.muted) } else if tab.isPrivate, tab.favicon == nil { Icon("hat-glasses").foregroundStyle(Theme.muted) } else { Favicon(image: tab.favicon) } }.frame(width: 16, height: 16)
            Text(tab.title)
                .font(.system(size: 14, weight: isOpen ? .medium : .regular))
                .foregroundStyle(Theme.sidebarText.opacity(isOpen || hovering ? 1 : 0.75))
                .lineLimit(1)
            Spacer(minLength: 0)
            if hovering {
                Button { store.close(tab) } label: {
                    Icon("x", 14).foregroundStyle(closeHover ? Theme.sidebarText : Theme.muted).frame(width: 14, height: 24)
                        .contentShape(Rectangle().inset(by: -5))
                }
                .buttonStyle(.plain).onHover { closeHover = $0 }.help("Close tab (⌘W)").accessibilityLabel("Close tab")
            } else if tab.isPrivate {
                Icon("hat-glasses", 12).foregroundStyle(Theme.muted.opacity(0.65)).opacity(tab.favicon == nil ? 0 : 1)
            } else if tab.isPinned {
                Icon("pin", 12).foregroundStyle(Theme.muted.opacity(0.65))
            }
        }
        .padding(.horizontal, 10).frame(height: 36)
        .background(isOpen ? Theme.rowOpen : hovering ? Theme.rowHover : .clear, in: .rect(cornerRadius: 6))
        .overlay { if isOpen { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.rowHairline) } }
        .contentShape(.rect)
        .onTapGesture { store.select(tab) }
        .onHover { hovering = $0 }
        .contextMenu {
            Button(tab.isPinned ? "Unpin Tab" : "Pin Tab") { store.togglePin(tab) }
            Button("Duplicate Tab") { store.newTab(tab.url, isPrivate: tab.isPrivate) }
            if let url = tab.url {
                Button("Copy Link") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(url.absoluteString, forType: .string) }
            }
            Divider()
            Button("Close Tab") { store.close(tab) }
            Button("Close Other Tabs") { store.tabs.filter { $0.id != tab.id && !$0.isPinned }.forEach(store.close) }
        }
        .onDrag { NSItemProvider(object: tab.id.uuidString as NSString) }
        .onDrop(of: [.text], isTargeted: nil) { providers in
            _ = providers.first?.loadObject(ofClass: NSString.self) { value, _ in
                guard let text = value as? String, let id = UUID(uuidString: text) else { return }
                Task { @MainActor in store.move(id, onto: tab) }
            }
            return true
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOpen ? [.isButton, .isSelected] : .isButton)
        .accessibilityValue(tab.isPinned ? "Pinned" : tab.isPrivate ? "Private" : "")
        .accessibilityAction { store.select(tab) }
        .accessibilityAction(named: "Close tab") { store.close(tab) }
        .help(tab.title)
        .onChange(of: colorScheme) { tab.refreshFavicon() }
    }
}
