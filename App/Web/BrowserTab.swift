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
    var openerID: UUID?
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
    /// Running downloads hold on to their tab, so closing it does not stop them.
    private static var downloads: [ObjectIdentifier: (tab: BrowserTab, part: URL, name: String)] = [:]
    static var isDownloading: Bool { !downloads.isEmpty }
    /// True when the page never arrived, so the web view is still on the page before it.
    @Published private(set) var failedBeforeShowing = false
    /// False until the first page starts to show. Popups can be written to by their opener without loading anything.
    @Published private(set) var hasPage: Bool
    var canReturn: Bool { canGoBack || failedBeforeShowing && webView.url != nil && hasPage }
    private var dialogs = 0
    private var dialogsBlocked = false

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
        hasPage = popupConfiguration != nil
        super.init()
    }

    lazy var webView: PageView = {
        let configuration = popupConfiguration ?? {
            let fresh = WKWebViewConfiguration()
            if isPrivate { fresh.websiteDataStore = Self.privateData }
            return fresh
        }()
        configuration.preferences.isElementFullscreenEnabled = true
        // On by default on the Mac, which lets any page open windows without a click.
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.applicationNameForUserAgent = "Version/26.0 Safari/605.1.15"
        let view = PageView(frame: .zero, configuration: configuration)
        view.allowsBackForwardNavigationGestures = true
        view.allowsMagnification = true
        view.isInspectable = true
        #if DEBUG
        // Test runs often happen behind a locked screen, where WebKit would stop drawing pages.
        if UserDefaults.standard.string(forKey: "debugCommands") != nil { DebugDriver.keepDrawing(view) }
        #endif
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

    /// Plain http from anywhere but this Mac.
    var isUnencrypted: Bool {
        guard failure == nil, url?.scheme == "http", let host = url?.host else { return false }
        return !(["localhost", "127.0.0.1", "::1"].contains(host) || host.hasSuffix(".localhost"))
    }

    func goBack() {
        if failedBeforeShowing, webView.url != nil { failure = nil; showCurrentAddress() } else { webView.goBack() }
    }

    /// The address and title always belong to the page on screen, never to one that did not arrive.
    private func showCurrentAddress() {
        failedBeforeShowing = false
        guard let current = webView.url else { return }
        url = current
        if let name = webView.title, !name.isEmpty { title = name }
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

    func reload(fromOrigin: Bool = false) {
        // A load that was stopped or failed left nothing in the web view to reload.
        if failure != nil || webView.url == nil, let url { load(url) } else if fromOrigin { webView.reloadFromOrigin() } else { webView.reload() }
    }

    private func watch(_ view: WKWebView) {
        watchers = [
            view.observe(\.title) { [weak self] view, _ in MainActor.assumeIsolated {
                if let title = view.title, !title.isEmpty { self?.title = title }
            } },
            view.observe(\.url) { [weak self] view, _ in MainActor.assumeIsolated {
                guard let self, let url = view.url, url != self.url else { return }
                self.url = url
                // Sites like YouTube and GitHub change pages without loading one.
                if !view.isLoading { self.recordSoon() }
            } },
            view.observe(\.isLoading) { [weak self] view, _ in MainActor.assumeIsolated { self?.isLoading = view.isLoading } },
            view.observe(\.estimatedProgress) { [weak self] view, _ in MainActor.assumeIsolated { self?.progress = view.estimatedProgress } },
            view.observe(\.canGoBack) { [weak self] view, _ in MainActor.assumeIsolated { self?.canGoBack = view.canGoBack } },
            view.observe(\.canGoForward) { [weak self] view, _ in MainActor.assumeIsolated { self?.canGoForward = view.canGoForward } },
        ]
    }
}

extension BrowserTab: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        failure = nil
        failedBeforeShowing = false
        if let current = webView.url { url = current }
        // Started by the page, not from the address field: the old page is still showing, so its title stays too.
        if webView.url == webView.backForwardList.currentItem?.url { showCurrentAddress() }
    }
    private func recordSoon() {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            if let self, !self.isLoading, self.failure == nil { self.didFinishPage?(self) }
        }
    }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        hasPage = true
        neededWidth = 0
        dialogs = 0
        dialogsBlocked = false
        if webView.title?.isEmpty != false, let url = webView.url { title = url.lastPathComponent.count > 1 ? url.lastPathComponent : url.host ?? url.absoluteString }
        didCommitPage?(self)
        applyZoom()
        fitSoon()
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Small pages finish before their title arrives. Wait for it, or history keeps the stand-in.
        if webView.title?.isEmpty != false { recordSoon() } else { didFinishPage?(self) }
        fitSoon()
        Task { await loadFavicon() }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {}  // The page is already on screen, so keep what arrived.
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { show(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { failure = .crash }

    private func show(_ error: Error) {
        let error = error as NSError
        // Cancelled loads and loads that turned into downloads are not failures.
        if error.code == NSURLErrorCancelled || (error.domain == "WebKitErrorDomain" && [102, 204].contains(error.code)) { return showCurrentAddress() }
        if let failed = error.userInfo[NSURLErrorFailingURLErrorKey] as? URL { url = failed; title = failed.host ?? failed.absoluteString }
        failedBeforeShowing = true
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
        decisionHandler(.cancel)
        // Pages can fake a click, and sites like Zoom use a script instead of a link. So always ask. Frames never get to.
        if action.sourceFrame.isMainFrame, webView.window != nil, !dialogsBlocked, !["javascript", "applewebdata"].contains(scheme) { openOutside(target, from: action.sourceFrame) }
        if webView.url == nil, webView.backForwardList.currentItem == nil { requestClose?(self) }
    }

    private func openOutside(_ target: URL, from frame: WKFrameInfo) {
        guard let app = NSWorkspace.shared.urlForApplication(toOpen: target) else { return }
        let name = FileManager.default.displayName(atPath: app.path)
        if ask("This page wants to open \(target.scheme ?? "a link") in another app.", frame, buttons: ["Open \(name)", "Cancel"]) { NSWorkspace.shared.open(target) }
    }

    /// Sign-in boxes for routers, staging sites and other pages behind basic authentication.
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge,
                 completionHandler: @escaping @MainActor (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let space = challenge.protectionSpace
        guard [NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest].contains(space.authenticationMethod) else { return completionHandler(.performDefaultHandling, nil) }
        let name = NSTextField(frame: NSRect(x: 0, y: 32, width: 260, height: 24)), password = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        name.placeholderString = "User name"; password.placeholderString = "Password"
        name.nextKeyView = password
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 56))
        box.addSubview(name); box.addSubview(password)
        let alert = NSAlert()
        alert.messageText = "Sign in to \(space.host)"
        alert.informativeText = (challenge.previousFailureCount > 0 ? "That didn't work. Try again." : "This site asks for a user name and password.")
            + (space.receivesCredentialSecurely ? "" : " They will be sent without encryption.")
        alert.addButton(withTitle: "Sign In"); alert.addButton(withTitle: "Cancel")
        alert.accessoryView = box
        alert.window.initialFirstResponder = name
        // Going on without a password shows the site's own "not allowed" page.
        guard alert.runModal() == .alertFirstButtonReturn else { return completionHandler(.useCredential, nil) }
        completionHandler(.useCredential, URLCredential(user: name.stringValue, password: password.stringValue, persistence: .forSession))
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

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { keep(download) }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { keep(download) }

    private func keep(_ download: WKDownload) {
        download.delegate = self
        Self.downloads[ObjectIdentifier(download)] = (self, URL(fileURLWithPath: "/dev/null"), "")
        // A tab that was only opened for the download has nothing to show.
        if webView.url == nil || webView.backForwardList.currentItem == nil { requestClose?(self) }
    }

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
        guard !dialogsBlocked else { return false }
        dialogs += 1
        let alert = NSAlert()
        if dialogs > 1 { alert.showsSuppressionButton = true; alert.suppressionButton?.title = "Don't let this page ask again" }
        defer { if alert.suppressionButton?.state == .on { dialogsBlocked = true } }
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
        // Half a file must not look like a whole one, so it gets its real name at the end.
        let part = folder.appendingPathComponent("\(name).\(UUID().uuidString.prefix(4)).download")
        Self.downloads[ObjectIdentifier(download)] = (self, part, name)
        didDownload?(Notice(text: "Downloading \(name)"))
        completionHandler(part)
    }

    private static func freeName(_ name: String, in folder: URL) -> URL {
        let base = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
        var target = folder.appendingPathComponent(name)
        var copy = 2
        while FileManager.default.fileExists(atPath: target.path) {
            target = folder.appendingPathComponent(ext.isEmpty ? "\(base) \(copy)" : "\(base) \(copy).\(ext)")
            copy += 1
        }
        return target
    }

    static func dropUnfinishedDownloads() { downloads.values.filter { !$0.name.isEmpty }.forEach { try? FileManager.default.removeItem(at: $0.part) } }

    func downloadDidFinish(_ download: WKDownload) {
        guard let item = Self.downloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        let file = Self.freeName(item.name, in: item.part.deletingLastPathComponent())
        do { try FileManager.default.moveItem(at: item.part, to: file) } catch { didDownload?(Notice(text: "Couldn't save \(item.name)")); return }
        didDownload?(Notice(text: file.lastPathComponent, action: "Show", file: file))
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        if let item = Self.downloads.removeValue(forKey: ObjectIdentifier(download)), !item.name.isEmpty { try? FileManager.default.removeItem(at: item.part) }
        didDownload?(Notice(text: "Download failed. Nobody's proud of this one."))
    }
}

extension BrowserTab {
    /// Sites such as GitHub swap their icon between light and dark.
    func refreshFavicon() {
        guard isLoaded, !isLoading else { return }
        Task { try? await Task.sleep(for: .seconds(1)); await loadFavicon() }
    }

    /// Keeps no cookies or cache, so private tabs leave nothing on disk.
    private static let icons = URLSession(configuration: .ephemeral)

    /// Asks the site itself for its icon. Nothing goes to a third-party icon service.
    private func loadFavicon() async {
        guard let page = webView.url, ["http", "https"].contains(page.scheme ?? "") else { favicon = nil; return }
        let script = """
        [...document.querySelectorAll('link[rel~="icon"], link[rel="apple-touch-icon"]')].filter(l => !l.media || matchMedia(l.media).matches).map(l => l.href).filter(Boolean)
        """
        var candidates = ((try? await webView.evaluateJavaScript(script)) as? [String] ?? []).compactMap(URL.init(string:))
        if let root = URL(string: "/favicon.ico", relativeTo: page)?.absoluteURL { candidates.append(root) }
        for candidate in candidates.prefix(5) where ["http", "https", "data"].contains(candidate.scheme ?? "") {
            guard let (data, _) = try? await Self.icons.data(for: URLRequest(url: candidate, timeoutInterval: 5)),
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
