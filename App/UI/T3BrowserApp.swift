import SwiftUI
import WebKit

@main
struct T3BrowserApp: App {
    var body: some Scene {
        WindowGroup { ShellPlaceholder() }
    }
}

/// Stand-in until the design specs are in. Proves the engine runs.
struct ShellPlaceholder: View {
    @StateObject private var tab = BrowserTab(url: URL(string: "https://example.com"))
    var body: some View { WebHost(tab: tab).frame(minWidth: 800, minHeight: 500).navigationTitle(tab.title) }
}

struct WebHost: NSViewRepresentable {
    let tab: BrowserTab
    func makeNSView(context: Context) -> WKWebView { tab.webView }
    func updateNSView(_ view: WKWebView, context: Context) {}
}
