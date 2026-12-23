import Foundation

struct Suggestion: Identifiable, Equatable {
    enum Kind { case go, search, tab, history }
    let kind: Kind
    let title: String
    var detail = ""
    let url: URL
    var tab: UUID?
    var id: String { "\(kind)-\(tab?.uuidString ?? "")-\(url.absoluteString)" }
}

/// What the address field offers while typing.
enum Suggestions {
    /// Recent and often-visited pages first. A visit loses half its weight every two weeks.
    static func weight(_ visit: Visit, now: Date = Date()) -> Double {
        let days = max(0, now.timeIntervalSince(visit.date)) / 86_400
        return pow(0.5, days / 14) * (1 + log2(Double(max(visit.count, 1))))
    }

    static func matches(_ text: String, in history: [Visit], limit: Int = 6, now: Date = Date()) -> [Visit] {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        return history.compactMap { visit -> (Double, Visit)? in
            let address = plain(visit.url)
            let score = address.hasPrefix(query.lowercased()) ? 1.6 : PaletteSearch.score(query, title: visit.title, keywords: address)
            return score.map { ($0 * (0.4 + weight(visit, now: now)), visit) }
        }
        .sorted { $0.0 > $1.0 }.prefix(limit).map(\.1)
    }

    /// "gith" becomes "github.com" when that site was visited before. Hosts only, so a long old link never fills in by itself.
    static func completion(_ text: String, in history: [Visit], now: Date = Date()) -> String? {
        let typed = text.lowercased()
        guard typed.count >= 2, !typed.contains(where: { $0.isWhitespace || $0 == "/" || $0 == ":" }) else { return nil }
        var best: [String: Double] = [:]
        for visit in history {
            guard let host = visit.url.host?.lowercased(), visit.url.port == nil else { continue }
            let short = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
            if short.hasPrefix(typed), short != typed { best[short, default: 0] += weight(visit, now: now) }
        }
        guard let host = best.max(by: { ($0.value, $1.key) < ($1.value, $0.key) })?.key else { return nil }
        return text + host.dropFirst(typed.count)
    }

    static func plain(_ url: URL) -> String {
        var text = url.absoluteString.lowercased()
        for prefix in ["https://", "http://", "www."] where text.hasPrefix(prefix) { text.removeFirst(prefix.count) }
        return text
    }
}
