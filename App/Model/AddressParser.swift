import Foundation

/// Turns what was typed in the address field into a URL: a web address when it looks like one, otherwise a search.
enum AddressParser {
    static func url(for raw: String) -> URL? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()
        if ["http://", "https://", "file://"].contains(where: lower.hasPrefix) || lower == "about:blank" {
            return URL(string: text) ?? search(text)
        }
        if !text.contains(where: \.isWhitespace), let host = host(in: text), isAddress(host) {
            let scheme = isLocal(host) ? "http" : "https"
            return URL(string: "\(scheme)://\(text)") ?? search(text)
        }
        return search(text)
    }

    static func search(_ text: String) -> URL? {
        var parts = URLComponents(string: "https://www.google.com/search")
        // URLQueryItem leaves "+" alone, which a search engine reads as a space.
        let safe = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        parts?.percentEncodedQuery = "q=" + (text.addingPercentEncoding(withAllowedCharacters: safe) ?? "")
        return parts?.url
    }

    private static func host(in text: String) -> String? {
        guard !text.contains("@") else { return nil }
        return URLComponents(string: "http://\(text)")?.host
    }

    private static func isLocal(_ host: String) -> Bool {
        host == "localhost" || host.hasSuffix(".localhost") || host.hasSuffix(".local") || isIPv4(host) || host.hasPrefix("[")
    }

    private static func isIPv4(_ host: String) -> Bool {
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 4 && parts.allSatisfy { UInt8($0) != nil }
    }

    private static func isAddress(_ host: String) -> Bool {
        if isLocal(host) { return true }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2, labels.allSatisfy({ !$0.isEmpty }), let last = labels.last else { return false }
        return last.count >= 2 && last.contains(where: \.isLetter)
    }
}
