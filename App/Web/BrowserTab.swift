import AppKit
import Combine
import WebKit

/// One tab. The web view is created on first use, so restored tabs cost nothing until they are opened.
@MainActor
final class BrowserTab: NSObject, ObservableObject, Identifiable {
    let id: UUID
    @Published var title: String
    @Published var url: URL?
    @Published var favicon: NSImage?
    @Published var isPinned: Bool
    @Published private(set) var isLoading = false
    @Published private(set) var progress = 0.0
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published var failure: String?

    /// Asks the owner to open a page in a new tab. Returns the web view WebKit must use for popups.
    var openInNewTab: ((URLRequest?, WKWebViewConfiguration?) -> WKWebView?)?
    var didFinishPage: ((BrowserTab) -> Void)?
    var requestClose: ((BrowserTab) -> Void)?

    private var watchers: [NSKeyValueObservation] = []
    private var popupConfiguration: WKWebViewConfiguration?
    private var pendingURL: URL?
    private(set) var isLoaded = false

    init(id: UUID = UUID(), title: String = "New tab", url: URL? = nil, isPinned: Bool = false,
         popupConfiguration: WKWebViewConfiguration? = nil) {
        self.id = id
        self.title = title
        self.url = url
        self.isPinned = isPinned
        self.popupConfiguration = popupConfiguration
        self.pendingURL = url
        super.init()
    }

    lazy var webView: WKWebView = {
        let configuration = popupConfiguration ?? WKWebViewConfiguration()
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.applicationNameForUserAgent = "Version/26.0 Safari/605.1.15"
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.allowsBackForwardNavigationGestures = true
        view.allowsMagnification = true
        view.isInspectable = true
        view.navigationDelegate = self
        view.uiDelegate = self
        watch(view)
        isLoaded = true
        if let pendingURL { view.load(URLRequest(url: pendingURL)) }
        pendingURL = nil
        return view
    }()

    func load(_ target: URL) {
        failure = nil
        url = target
        if isLoaded { webView.load(URLRequest(url: target)) } else { pendingURL = target; _ = webView }
    }

    func reload() {
        if failure != nil, let url { load(url) } else { webView.reload() }
    }

    private func watch(_ view: WKWebView) {
        watchers = [
            view.observe(\.title) { [weak self] view, _ in MainActor.assumeIsolated {
                if let title = view.title, !title.isEmpty { self?.title = title }
            } },
            view.observe(\.url) { [weak self] view, _ in MainActor.assumeIsolated {
                if let url = view.url { self?.url = url }
            } },
            view.observe(\.isLoading) { [weak self] view, _ in MainActor.assumeIsolated { self?.isLoading = view.isLoading } },
            view.observe(\.estimatedProgress) { [weak self] view, _ in MainActor.assumeIsolated { self?.progress = view.estimatedProgress } },
            view.observe(\.canGoBack) { [weak self] view, _ in MainActor.assumeIsolated { self?.canGoBack = view.canGoBack } },
            view.observe(\.canGoForward) { [weak self] view, _ in MainActor.assumeIsolated { self?.canGoForward = view.canGoForward } },
        ]
    }
}

extension BrowserTab: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { failure = nil }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { didFinishPage?(self) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { show(error) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { show(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { failure = "This page stopped working." }

    private func show(_ error: Error) {
        let error = error as NSError
        // Cancelled loads and loads that turned into downloads are not failures.
        if error.code == NSURLErrorCancelled || (error.domain == "WebKitErrorDomain" && error.code == 102) { return }
        if let failed = error.userInfo[NSURLErrorFailingURLErrorKey] as? URL { url = failed }
        failure = error.localizedDescription
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        guard let target = action.request.url, let scheme = target.scheme?.lowercased() else { return decisionHandler(.cancel) }
        if action.navigationType == .linkActivated, action.modifierFlags.contains(.command) {
            _ = openInNewTab?(action.request, nil)
            return decisionHandler(.cancel)
        }
        if ["http", "https", "about", "blob", "data", "file"].contains(scheme) { return decisionHandler(.allow) }
        // mailto:, zoommtg: and friends go to their own app, only when the person clicked.
        if action.navigationType == .linkActivated { NSWorkspace.shared.open(target) }
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        openInNewTab?(nil, configuration)
    }

    func webViewDidClose(_ webView: WKWebView) { requestClose?(self) }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = parameters.allowsDirectories
        completionHandler(panel.runModal() == .OK ? panel.urls : nil)
    }
}
