import Foundation

/// What to show when a page does not load. The friendly line comes first; the technical reason stays underneath for whoever has to fix it.
struct PageFailure: Equatable {
    var title: String
    var hint: String
    var reason: String
    var isCrash = false

    static let crash = PageFailure(title: "This page crashed out.", hint: "Your browser didn't. Reload and we'll never speak of it.",
                                   reason: "The page's process stopped", isCrash: true)

    init(title: String, hint: String, reason: String, isCrash: Bool = false) {
        self.title = title; self.hint = hint; self.reason = reason; self.isCrash = isCrash
    }

    init(_ error: NSError, url: URL?, isDark: Bool) {
        let host = url?.host ?? "this site"
        let isLocal = ["localhost", "127.0.0.1", "::1"].contains(host) || host.hasSuffix(".localhost")
        title = "This site can't be reached"
        hint = error.localizedDescription
        reason = "\(error.domain) \(error.code)"
        guard error.domain == NSURLErrorDomain else { return }
        switch error.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorDataNotAllowed:
            title = "You're offline"
            hint = "The browser is doing great, though."
        case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
            title = "No site at that address"
            hint = "Check the spelling of \(host), then blame DNS."
        case NSURLErrorTimedOut:
            title = "That took too long"
            hint = "\(host) never answered. We gave it a fair shot."
        case NSURLErrorCannotConnectToHost where isLocal:
            title = "Nothing is running on this port"
            hint = "Did you start the dev server?"
        case NSURLErrorCannotConnectToHost, NSURLErrorNetworkConnectionLost:
            hint = "\(host) refused or dropped the connection."
        case NSURLErrorHTTPTooManyRedirects:
            title = "This page keeps redirecting"
            hint = "\(host) sent us in circles. Clearing its cookies can help."
        case NSURLErrorServerCertificateHasBadDate, NSURLErrorServerCertificateUntrusted, NSURLErrorServerCertificateHasUnknownRoot,
             NSURLErrorServerCertificateNotYetValid, NSURLErrorSecureConnectionFailed, NSURLErrorClientCertificateRejected:
            title = "This connection isn't secure"
            hint = "The certificate for \(host) doesn't check out. Not worth it."
        default: break
        }
        if host == "github.com", error.code != NSURLErrorNotConnectedToInternet {
            title = "Can't reach GitHub"
            hint = isDark ? "At least this page is dark mode." : "Sorry about the brightness."
        }
    }
}
