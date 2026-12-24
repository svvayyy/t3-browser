import SwiftUI
import WebKit

struct WebHost: NSViewRepresentable {
    let tab: BrowserTab

    /// Sizes the page itself. Autoresizing from the zero size a new host starts with leaves some pages blank.
    final class Host: NSView {
        var resized: (() -> Void)?
        override func layout() {
            super.layout()
            // In element full screen WebKit moves the view out and owns its size.
            guard let page = subviews.first, page.frame != bounds else { return }
            page.frame = bounds
            resized?()
        }
    }

    func makeNSView(context: Context) -> Host { Host() }
    func updateNSView(_ host: Host, context: Context) {
        let web = tab.webView
        host.resized = { [weak tab] in tab?.fitSoon() }
        guard host.subviews.first !== web, web.fullscreenState == .notInFullscreen else { return }
        host.subviews.forEach { $0.removeFromSuperview() }
        host.addSubview(web)
        host.needsLayout = true
    }
}

struct TabContent: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject private var store: BrowserStore

    var body: some View {
        VStack(spacing: 0) {
            Toolbar(tab: tab)
            ZStack(alignment: .topTrailing) {
                if tab.url == nil && !tab.isLoaded { NewTabPage(isPrivate: tab.isPrivate) } else {
                    WebHost(tab: tab)
                    // An empty web view is gray in dark mode, so cover it until the page starts to arrive.
                    if !tab.hasPage { Theme.canvas.allowsHitTesting(false) }
                    if let failure = tab.failure { ErrorPage(tab: tab, failure: failure) }
                }
                if let trick = store.trick { TrickView(trick: trick.kind, page: trick.page) { store.finishTrick() } }
                if store.findOpen, tab.isLoaded { FindBar(tab: tab).padding(12) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
        .background { ZStack { Theme.canvas; Grain() } }
    }
}

struct Toolbar: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject private var store: BrowserStore
    @State private var focused = false
    @State private var hovering = false
    @State private var suggestions: [Suggestion] = []
    @State private var choice = 0

    var body: some View {
        HStack(spacing: 4) {
            HStack(spacing: 2) {
                IconButton(icon: "arrow-left", label: "Back (⌘[)") { tab.goBack() }.disabled(!tab.canReturn)
                IconButton(icon: "arrow-right", label: "Forward (⌘])") { tab.webView.goForward() }.disabled(!tab.canGoForward)
                IconButton(icon: "refresh-cw", label: tab.isLoading ? "Stop" : "Reload (⌘R)", spinning: tab.isLoading) {
                    if tab.isLoading { tab.webView.stopLoading() } else { tab.reload() }
                }
                .disabled(tab.url == nil)
            }
            if tab.isPrivate { Icon("hat-glasses", 16).foregroundStyle(Theme.muted).padding(.leading, 4).help("Private tab: no history, and cookies are gone when the last one closes") }
            if tab.isUnencrypted, !focused {
                HStack(spacing: 4) { Icon("lock-open", 12); Text("Not secure").font(.system(size: 12, weight: .medium)) }
                    .foregroundStyle(Theme.muted).padding(.leading, 6).fixedSize().help("This page was sent without encryption. Don't type passwords here.")
            }
            AddressField(url: tab.url?.absoluteString ?? "", focusRequest: store.addressFocus, isFocused: $focused,
                         complete: { Suggestions.completion($0, in: store.history) },
                         edited: { text in suggestions = text.map(store.suggestions(for:)) ?? []; choice = 0 },
                         move: { step in
                             guard !suggestions.isEmpty else { return false }
                             choice = (choice + step + suggestions.count) % suggestions.count
                             return true
                         },
                         submit: { text in
                             let picked = choice > 0 && suggestions.indices.contains(choice) ? suggestions[choice] : nil
                             suggestions = []
                             if let picked { store.choose(picked) } else { store.go(text) }
                         })
                .id(tab.id)
                .padding(.horizontal, 8).frame(height: 28)
                .background(focused ? Theme.canvas : hovering ? Theme.accent : .clear, in: .rect(cornerRadius: 8))
                .overlay {
                    if focused {
                        RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.primary.opacity(0.24), lineWidth: 4)
                        RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.primary)
                    }
                }
                .onHover { hovering = $0 }
                .overlay(alignment: .top) {
                    if focused, !suggestions.isEmpty {
                        SuggestionList(items: suggestions, choice: $choice) { picked in suggestions = []; store.choose(picked) }.offset(y: 34)
                    }
                }
            IconButton(icon: "ellipsis-vertical", label: "More", hoverFill: Theme.accent) { store.menuOpen.toggle() }
        }
        .padding(.leading, store.sidebarOpen && !store.isNarrow ? 12 : store.isFullScreen ? 50 : 130).padding(.trailing, 12)
        .frame(height: Theme.topBar)
        .windowDrag()
        // The old tab's field goes away without saying it lost focus.
        .onChange(of: tab.id) { focused = false; suggestions = [] }
        .overlay(alignment: .bottom) { LoadingBar(isLoading: tab.isLoading).id(tab.id) }
        .zIndex(1)
    }
}

struct SuggestionList: View {
    let items: [Suggestion]
    @Binding var choice: Int
    let pick: (Suggestion) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Button { pick(item) } label: {
                    HStack(spacing: 8) {
                        Icon(icon(item.kind)).foregroundStyle(Theme.muted)
                        Text(item.title).font(.system(size: 14)).foregroundStyle(Theme.text).layoutPriority(1)
                        Text(item.detail).font(.system(size: 12)).foregroundStyle(Theme.muted)
                        Spacer(minLength: 0)
                    }
                    .lineLimit(1).padding(.horizontal, 8).frame(height: 32)
                    .background(index == choice ? Theme.paletteRow : .clear, in: .rect(cornerRadius: 6)).contentShape(.rect)
                }
                .buttonStyle(.plain).onHover { if $0 { choice = index } }
            }
        }
        .padding(4).glass(radius: 10)
    }

    private func icon(_ kind: Suggestion.Kind) -> String {
        switch kind { case .go: "globe"; case .search: "search"; case .tab: "panel-left"; case .history: "history" }
    }
}

/// Runs on time, like T3 Code's: 4% to 90% over 5.3 s, then fills and fades when the page is done.
struct LoadingBar: View {
    let isLoading: Bool
    @State private var amount = 0.04
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        UnevenRoundedRectangle(bottomTrailingRadius: 1, topTrailingRadius: 1).fill(Theme.primary)
            .shadow(color: Theme.primary.opacity(0.6), radius: 3)
            .scaleEffect(x: amount, anchor: .leading)
            .frame(height: 2).opacity(visible ? 1 : 0)
            .allowsHitTesting(false).accessibilityHidden(true)
            .onChange(of: isLoading, initial: true) { _, loading in
                if loading {
                    var instant = Transaction(); instant.disablesAnimations = true
                    withTransaction(instant) { amount = reduceMotion ? 0.9 : 0.04; visible = true }
                    if !reduceMotion { DispatchQueue.main.async { withAnimation(.timingCurve(0.1, 0.5, 0.2, 1, duration: 5.3)) { amount = 0.9 } } }
                } else if visible {
                    withAnimation(.easeOut(duration: 0.15)) { amount = 1 }
                    withAnimation(.easeOut(duration: 0.15).delay(0.22)) { visible = false }
                }
            }
    }
}

struct NewTabPage: View {
    var isPrivate = false
    @EnvironmentObject private var store: BrowserStore

    var body: some View {
        if isPrivate || store.history.isEmpty {
            VStack(spacing: 24) {
                ZStack {
                    tile.scaleEffect(0.84).rotationEffect(.degrees(-10)).offset(x: -10)
                    tile.scaleEffect(0.84).rotationEffect(.degrees(10)).offset(x: 10)
                    tile.overlay { Icon(isPrivate ? "hat-glasses" : "globe", 18).foregroundStyle(Theme.muted) }
                }
                VStack(spacing: 8) {
                    Text(isPrivate ? "This tab forgets everything." : "Nothing here yet. Enjoy it while it lasts.").font(.system(size: 20, weight: .semibold)).foregroundStyle(Theme.text)
                    Text(isPrivate ? "No history, and its cookies are gone when the last private tab closes. Sites can still see you." : "Type an address above, or press ⌘K to search.").font(.system(size: 14)).foregroundStyle(Theme.muted)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) { Icon("history"); Text("Recently used").font(.system(size: 14, weight: .medium)) }.foregroundStyle(Theme.muted)
                    VStack(spacing: 0) {
                        ForEach(Array(store.history.prefix(8).enumerated()), id: \.element.id) { index, visit in
                            if index > 0 { Theme.border.opacity(0.6).frame(height: 1) }
                            RecentRow(visit: visit) { store.open(visit.url) }
                        }
                    }
                    .background(Theme.canvas).clipShape(.rect(cornerRadius: 12))
                    .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border.opacity(0.7)) }
                }
                .padding(.horizontal, 20).padding(.vertical, 32).frame(maxWidth: 576)
                .overlay(alignment: .bottom) {
                    if Calendar.current.dateComponents([.month, .day], from: Date()) == DateComponents(month: 12, day: 22) {
                        Text("Arc's last day was December 22, 2026. Thanks for the sidebar.").font(.system(size: 12)).foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var tile: some View {
        RoundedRectangle(cornerRadius: 6).fill(Theme.popover).overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.border) }.frame(width: 36, height: 36)
    }
}

private struct RecentRow: View {
    let visit: Visit
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(String((visit.url.host ?? "?").replacingOccurrences(of: "www.", with: "").prefix(1)).uppercased())
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
                    .frame(width: 28, height: 28).background(Theme.accent, in: .rect(cornerRadius: 4))
                VStack(alignment: .leading, spacing: 2) {
                    Text(visit.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                    Text("\(visit.url.host ?? "")\(visit.url.path) · \(visit.date.formatted(.relative(presentation: .named)))").font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(12).frame(height: 60).background(hovering ? Theme.accent : .clear).contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { hovering = $0 }
    }
}

struct ErrorPage: View {
    @ObservedObject var tab: BrowserTab
    let failure: PageFailure
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Icon("triangle-alert", 40).foregroundStyle(Theme.muted.opacity(0.7)).padding(.bottom, 12)
            Text(failure.title).font(.system(size: 24, weight: .semibold)).foregroundStyle(Theme.text)
            Text(failure.hint).font(.system(size: 14)).foregroundStyle(Theme.muted)
            Button { tab.reload() } label: {
                Text("Reload").font(.system(size: 14, weight: .medium)).foregroundStyle(.white).padding(.horizontal, 10).frame(height: 28)
                    .background(Theme.primary, in: .rect(cornerRadius: 8))
            }
            .buttonStyle(PressScale()).padding(.top, 12)
            Text(failure.reason).font(.system(size: 12)).foregroundStyle(Theme.muted).textSelection(.enabled).padding(.top, 8)
        }
        .padding(32).frame(maxWidth: 576, alignment: .leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.canvas)
    }
}

struct FindBar: View {
    let tab: BrowserTab
    @EnvironmentObject private var store: BrowserStore
    @State private var query = ""
    @State private var missing = false
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 2) {
            TextField("Find in page", text: $query).textFieldStyle(.plain).font(.system(size: 14)).focused($focused)
                .onSubmit { find(backwards: NSEvent.modifierFlags.contains(.shift)); focused = true }
                .onChange(of: query) { find() }
            if missing { Text("0/0").help("0 matches. We checked twice.").font(.system(size: 12)).monospacedDigit().foregroundStyle(Theme.danger).frame(minWidth: 40) }
            IconButton(icon: "chevron-up", label: "Previous match", glyph: 16) { find(backwards: true) }
            IconButton(icon: "chevron-down", label: "Next match", glyph: 16) { find() }
            IconButton(icon: "x", label: "Close", glyph: 16) { close() }
        }
        .padding(.leading, 15).padding(.trailing, 6).frame(width: 352, height: 36).glass(radius: 16)
        .onExitCommand { close() }
        .onAppear { focused = true }
        .onChange(of: store.findFocus) { focused = true }
    }

    private func close() { store.findOpen = false; store.focusPage() }

    private func find(backwards: Bool = false) {
        guard !query.isEmpty else { missing = false; return }
        let options = WKFindConfiguration()
        options.backwards = backwards
        options.wraps = true
        let asked = query
        tab.webView.find(asked, configuration: options) { result in if asked == query { missing = !result.matchFound } }
    }
}
