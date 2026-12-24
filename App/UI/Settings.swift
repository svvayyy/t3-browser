import SwiftUI
import WebKit

struct SettingsView: View {
    @EnvironmentObject private var store: BrowserStore
    @State private var isDefault = Self.checkDefault()
    @State private var cleared = false

    var body: some View {
        ZStack {
            Theme.canvas.opacity(0.62).allowsHitTesting(false)
            ClickCatcher { store.settingsOpen = false }
            VStack(spacing: 0) {
                HStack {
                    Text("Settings").font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.text)
                    Spacer()
                    IconButton(icon: "x", label: "Close (Esc)", box: 28, glyph: 16) { store.settingsOpen = false }
                }
                .padding(.leading, 20).padding(.trailing, 12).frame(height: 52)
                Theme.border.frame(height: 1)
                ScrollView {
                    VStack(spacing: 20) {
                        section {
                            row("Default browser", isDefault ? "Links from other apps open here." : "Open links from other apps in T3 Browser.") {
                                TextButton(isDefault ? "This is the default" : "Make default") { makeDefault() }.disabled(isDefault)
                            }
                            line
                            row("Search engine", "Used by the address bar and ⌘K.") {
                                Picker("Search engine", selection: $store.preferences.searchEngine) { ForEach(SearchEngine.allCases) { Text($0.rawValue).tag($0) } }
                                    .labelsHidden().fixedSize()
                            }
                        }
                        section {
                            row("Appearance", "Pages that support it follow along.") {
                                Picker("Appearance", selection: Binding(get: { store.preferences.appearance }, set: { store.setAppearance($0) })) {
                                    Text("System").tag("system"); Text("Light").tag("light"); Text("Dark").tag("dark")
                                }
                                .labelsHidden().pickerStyle(.segmented).fixedSize()
                            }
                            line
                            row("Smooth scrolling", "Glides between the steps of a mouse wheel.") { Toggle("Smooth scrolling", isOn: $store.preferences.smoothScrolling).toggleStyle(.switch).tint(Theme.primary).labelsHidden() }
                            line
                            row("Fit pages to the window", "Shrinks pages that are too wide instead of cutting them off.") { Toggle("Fit pages to the window", isOn: $store.preferences.fitNarrowPages).toggleStyle(.switch).tint(Theme.primary).labelsHidden() }
                        }
                        section {
                            row("Browsing data", "Clears history, cookies and cache. You will be signed out of sites.") {
                                TextButton(cleared ? "Cleared" : "Clear…", danger: !cleared) { clear() }.disabled(cleared)
                            }
                        }
                        Text("T3 Browser \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") · Unofficial fan project, not affiliated with T3 Tools, Inc.")
                            .font(.system(size: 12)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    }
                    .padding(20)
                }
            }
            .frame(maxWidth: 600, maxHeight: 520)
            .background(Theme.canvas).clipShape(.rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.glassBorder) }
            .shadow(color: .black.opacity(0.35), radius: 24, y: 16)
            .padding(.horizontal, 20).padding(.vertical, 40)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in isDefault = Self.checkDefault() }
    }

    private func section(@ViewBuilder _ rows: () -> some View) -> some View {
        VStack(spacing: 0, content: rows).background(Theme.popover, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border) }
    }

    private var line: some View { Theme.border.frame(height: 1) }

    private func row(_ title: String, _ detail: String, @ViewBuilder _ control: () -> some View) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Text(detail).font(.system(size: 12)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            control()
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }

    private static func checkDefault() -> Bool {
        NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://example.com")!)?.standardizedFileURL == Bundle.main.bundleURL.standardizedFileURL
    }

    private func makeDefault() {
        Task {
            // macOS shows its own confirmation.
            try? await NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpenURLsWithScheme: "http")
            isDefault = Self.checkDefault()
        }
    }

    private func clear() {
        let alert = NSAlert()
        alert.messageText = "Clear all browsing data?"
        alert.informativeText = "This removes history, cookies and cached files, and signs you out of sites. Your open tabs stay."
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        Task {
            await WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
            store.clearHistory()
            cleared = true
        }
    }
}

struct TextButton: View {
    let title: String
    var danger = false
    let action: () -> Void
    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled
    init(_ title: String, danger: Bool = false, action: @escaping () -> Void) { self.title = title; self.danger = danger; self.action = action }

    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(danger ? Theme.danger : Theme.text)
                .padding(.horizontal, 10).frame(height: 28)
                .background(hovering && isEnabled ? Theme.accent : .clear, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.control) }.contentShape(.rect)
        }
        .buttonStyle(PressScale()).opacity(isEnabled ? 1 : 0.64).onHover { hovering = $0 }
    }
}
