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
    @Published var failure: PageFailure?

    /// Asks the owner to open a page in a new tab. Returns the web view WebKit must use for popups.
    let isPrivate: Bool
    var fitsWidth = true { didSet { if fitsWidth != oldValue { fitSoon() } } }
    /// What the person chose. The page may be drawn smaller to fit.
    var zoom = 1.0 { didSet { applyZoom() } }
    private(set) var fit = 1.0
    private var neededWidth: CGFloat = 0
    private var fitting: Task<Void, Never>?

    var openInNewTab: ((URLRequest?, WKWebViewConfiguration?) -> WKWebView?)?
    var didCommitPage: ((BrowserTab) -> Void)?
    var didFinishPage: ((BrowserTab) -> Void)?
    var requestClose: ((BrowserTab) -> Void)?
    var didDownload: ((Notice) -> Void)?
    private var downloads: [ObjectIdentifier: URL] = [:]

    private var watchers: [NSKeyValueObservation] = []
    private var popupConfiguration: WKWebViewConfiguration?
    private var pendingURL: URL?
    private(set) var isLoaded = false

    init(id: UUID = UUID(), title: String = "New tab", url: URL? = nil, isPinned: Bool = false, isPrivate: Bool = false,
         popupConfiguration: WKWebViewConfiguration? = nil) {
        self.id = id
        self.title = title
        self.url = url
        self.isPinned = isPinned
        self.isPrivate = isPrivate
        self.popupConfiguration = popupConfiguration
        self.pendingURL = url
        super.init()
    }

    lazy var webView: PageView = {
        let configuration = popupConfiguration ?? {
            let fresh = WKWebViewConfiguration()
            if isPrivate { fresh.websiteDataStore = Self.privateData }
            return fresh
        }()
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.applicationNameForUserAgent = "Version/26.0 Safari/605.1.15"
        let view = PageView(frame: .zero, configuration: configuration)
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

    /// Shared by private tabs, kept in memory only.
    private static var privateData = WKWebsiteDataStore.nonPersistent()
    static func forgetPrivateData() { privateData = .nonPersistent() }

    // MARK: Fitting wide pages

    /// Some sites have a minimum width and would run off the right edge of a narrow window. Those get drawn a little smaller instead.
    func fitSoon() {
        guard isLoaded else { return }
        applyZoom()
        fitting?.cancel()
        fitting = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            await self?.measure()
        }
    }

    private func measure(tries: Int = 0) async {
        guard fitsWidth, webView.bounds.width > 0 else { return }
        // Pages that hide their overflow on purpose are left alone.
        let script = """
        (() => { const d = document.documentElement, b = document.body; if (!b) return 0;
          const hides = e => ['hidden', 'clip'].includes(getComputedStyle(e).overflowX);
          return hides(d) || hides(b) || d.scrollWidth <= innerWidth + 2 ? 0 : d.scrollWidth })()
        """
        guard let width = (try? await webView.evaluateJavaScript(script)) as? Double, width > 0 else { return }
        neededWidth = max(neededWidth, width)
        applyZoom()
        // Shrinking can move a page to its next layout, which may need a little more room. Two more tries settle it.
        if tries < 4, fit > 0.55 {
            try? await Task.sleep(for: .milliseconds(80))
            if !Task.isCancelled { await measure(tries: tries + 1) }
        }
    }

    private func applyZoom() {
        guard isLoaded else { return }
        let room = webView.bounds.width / zoom
        // Below 55% text gets too small to read, so very wide pages still scroll sideways.
        fit = fitsWidth && neededWidth > 0 && room > 0 ? min(1, max(0.55, room / neededWidth)) : 1
        if abs(webView.pageZoom - zoom * fit) > 0.001 { webView.pageZoom = zoom * fit }
    }

    func load(_ target: URL) {
        failure = nil
        url = target
        title = target.host ?? target.absoluteString
        if isLoaded { webView.load(URLRequest(url: target)) } else { pendingURL = target; _ = webView }
    }

    func shutDown() {
        watchers = []
        fitting?.cancel()
        guard isLoaded else { return }
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.removeFromSuperview()
        // Stops sound and video right away instead of whenever the view is freed.
        webView.loadHTMLString("", baseURL: nil)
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
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        neededWidth = 0
        didCommitPage?(self)
        applyZoom()
        fitSoon()
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        didFinishPage?(self)
        fitSoon()
        Task { await loadFavicon() }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { show(error) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { show(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { failure = .crash }

    private func show(_ error: Error) {
        let error = error as NSError
        // Cancelled loads and loads that turned into downloads are not failures.
        if error.code == NSURLErrorCancelled || (error.domain == "WebKitErrorDomain" && error.code == 102) { return }
        if let failed = error.userInfo[NSURLErrorFailingURLErrorKey] as? URL { url = failed }
        failure = PageFailure(error, url: url, isDark: NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua)
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        guard let target = action.request.url, let scheme = target.scheme?.lowercased() else { return decisionHandler(.cancel) }
        if action.navigationType == .linkActivated, action.modifierFlags.contains(.command) || action.buttonNumber == 4 {
            _ = openInNewTab?(action.request, nil)
            return decisionHandler(.cancel)
        }
        if action.shouldPerformDownload { return decisionHandler(.download) }
        if ["http", "https", "about", "blob", "data", "file"].contains(scheme) { return decisionHandler(.allow) }
        // mailto:, zoommtg: and friends go to their own app, only when the person clicked.
        if action.navigationType == .linkActivated { NSWorkspace.shared.open(target) }
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        openInNewTab?(nil, configuration)
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void) {
        let disposition = (response.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition") ?? ""
        let isAttachment = disposition.lowercased().hasPrefix("attachment")
        decisionHandler(response.canShowMIMEType && !isAttachment ? .allow : .download)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { download.delegate = self }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { download.delegate = self }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping @MainActor () -> Void) {
        _ = ask(message, frame, buttons: ["OK"])
        completionHandler()
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping @MainActor (Bool) -> Void) {
        completionHandler(ask(message, frame, buttons: ["OK", "Cancel"]))
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor (String?) -> Void) {
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = defaultText ?? ""
        completionHandler(ask(prompt, frame, buttons: ["OK", "Cancel"], field: field) ? field.stringValue : nil)
    }

    private func ask(_ message: String, _ frame: WKFrameInfo, buttons: [String], field: NSTextField? = nil) -> Bool {
        let alert = NSAlert()
        alert.messageText = frame.securityOrigin.host.isEmpty ? "This page says" : "\(frame.securityOrigin.host) says"
        alert.informativeText = message
        buttons.forEach { alert.addButton(withTitle: $0) }
        alert.accessoryView = field
        return alert.runModal() == .alertFirstButtonReturn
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

extension BrowserTab: WKDownloadDelegate {
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String,
                  completionHandler: @escaping @MainActor (URL?) -> Void) {
        guard let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else { return completionHandler(nil) }
        // Only the last part of the name counts, so a site cannot pick another folder.
        let name = (suggestedFilename as NSString).lastPathComponent
        let base = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
        var target = folder.appendingPathComponent(name)
        var copy = 2
        while FileManager.default.fileExists(atPath: target.path) {
            target = folder.appendingPathComponent(ext.isEmpty ? "\(base) \(copy)" : "\(base) \(copy).\(ext)")
            copy += 1
        }
        downloads[ObjectIdentifier(download)] = target
        didDownload?(Notice(text: "Downloading \(name)"))
        completionHandler(target)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let file = downloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        didDownload?(Notice(text: file.lastPathComponent, action: "Show", file: file))
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloads[ObjectIdentifier(download)] = nil
        didDownload?(Notice(text: "Download failed. Nobody's proud of this one."))
    }
}

extension BrowserTab {
    /// Sites such as GitHub swap their icon between light and dark.
    func refreshFavicon() {
        guard isLoaded, !isLoading else { return }
        Task { try? await Task.sleep(for: .seconds(1)); await loadFavicon() }
    }

    /// Asks the site itself for its icon. Nothing goes to a third-party icon service.
    private func loadFavicon() async {
        guard let page = webView.url, ["http", "https"].contains(page.scheme ?? "") else { favicon = nil; return }
        let script = """
        [...document.querySelectorAll('link[rel~="icon"], link[rel="apple-touch-icon"]')].filter(l => !l.media || matchMedia(l.media).matches).map(l => l.href).filter(Boolean)
        """
        var candidates = ((try? await webView.evaluateJavaScript(script)) as? [String] ?? []).compactMap(URL.init(string:))
        if let root = URL(string: "/favicon.ico", relativeTo: page)?.absoluteURL { candidates.append(root) }
        for candidate in candidates.prefix(5) where ["http", "https", "data"].contains(candidate.scheme ?? "") {
            guard let (data, _) = try? await URLSession.shared.data(for: URLRequest(url: candidate, timeoutInterval: 5)),
                  data.count < 1_000_000, let image = NSImage(data: data), image.isValid else { continue }
            guard webView.url?.host == page.host else { return }
            image.isTemplate = image.isOneShade
            favicon = image
            return
        }
        if webView.url?.host == page.host { favicon = nil }
    }
}

extension NSImage {
    /// True for all-white or all-black icons with a clear background. Those vanish in one appearance, so they take the text color instead.
    var isOneShade: Bool {
        let side = 16
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return false }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        NSGraphicsContext.restoreGraphicsState()
        var light = 0, dark = 0, clear = 0
        for x in 0..<side { for y in 0..<side {
            guard let color = rep.colorAt(x: x, y: y) else { return false }
            if color.alphaComponent < 0.5 { clear += 1; continue }
            let parts = [color.redComponent, color.greenComponent, color.blueComponent]
            if parts.allSatisfy({ $0 > 0.85 }) { light += 1 } else if parts.allSatisfy({ $0 < 0.2 }) { dark += 1 } else { return false }
        } }
        return clear > 20 && (light == 0) != (dark == 0)
    }
}
