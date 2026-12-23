import Foundation

/// T3 Code's palette scoring, trimmed down: every typed word must match, whole words beat prefixes, prefixes beat middles.
enum PaletteSearch {
    static func score(_ query: String, title: String, keywords: String = "") -> Double? {
        let words = split(query)
        guard !words.isEmpty else { return 0 }
        let titleWords = split(title), extraWords = split(keywords)
        var total = 0.0
        for word in words {
            let best = max(match(word, titleWords), match(word, extraWords) * 0.6)
            guard best > 0 else { return nil }
            total += best
        }
        var score = total / Double(words.count)
        let plainTitle = title.lowercased(), plainQuery = query.trimmingCharacters(in: .whitespaces).lowercased()
        if plainTitle == plainQuery { score += 0.5 } else if words.count > 1, plainTitle.contains(plainQuery) { score += 0.25 }
        return score
    }

    private static func match(_ word: String, _ candidates: [String]) -> Double {
        candidates.reduce(0) { best, candidate in
            if candidate == word { return max(best, 1) }
            if candidate.hasPrefix(word) { return max(best, 0.7 + 0.2 * Double(word.count) / Double(candidate.count)) }
            return word.count >= 3 && candidate.contains(word) ? max(best, 0.3) : best
        }
    }

    private static func split(_ text: String) -> [String] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}
