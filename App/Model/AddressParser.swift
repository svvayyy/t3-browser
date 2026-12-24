import Foundation

/// Turns what was typed in the address field into a URL: a web address when it looks like one, otherwise a search.
enum AddressParser {
    static func url(for raw: String, engine: SearchEngine = .google) -> URL? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()
        if ["http://", "https://", "file://"].contains(where: lower.hasPrefix) || lower == "about:blank" {
            return URL(string: text) ?? engine.url(for: text)
        }
        if !text.contains(where: \.isWhitespace), let host = host(in: text), isAddress(host) || hasPort(text) {
            // A bare name with a port is a machine on the network, like router:8080.
            let scheme = isLocal(host) || !host.contains(".") ? "http" : "https"
            return URL(string: "\(scheme)://\(text)") ?? engine.url(for: text)
        }
        return engine.url(for: text)
    }

    private static func host(in text: String) -> String? {
        guard !text.contains("@") else { return nil }
        return URLComponents(string: "http://\(text)")?.host
    }

    private static func hasPort(_ text: String) -> Bool { URLComponents(string: "http://\(text)")?.port != nil }

    private static func isLocal(_ host: String) -> Bool {
        host == "localhost" || host.hasSuffix(".localhost") || host.hasSuffix(".local") || isIPv4(host) || host.hasPrefix("[")
    }

    private static func isIPv4(_ host: String) -> Bool {
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 4 && parts.allSatisfy { UInt8($0) != nil }
    }

    private static func isAddress(_ host: String) -> Bool {
        if isLocal(host) { return true }
        let host = host.hasSuffix(".") ? String(host.dropLast()) : host
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2, labels.allSatisfy({ !$0.isEmpty }), let last = labels.last else { return false }
        return last.count >= 2 && last.contains(where: \.isLetter)
    }
}
