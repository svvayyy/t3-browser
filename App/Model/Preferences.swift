import Foundation

enum SearchEngine: String, Codable, CaseIterable, Identifiable {
    case google = "Google", duckDuckGo = "DuckDuckGo", bing = "Bing", brave = "Brave", kagi = "Kagi", ecosia = "Ecosia"
    var id: String { rawValue }

    private var address: String {
        switch self {
        case .google: "https://www.google.com/search"
        case .duckDuckGo: "https://duckduckgo.com/"
        case .bing: "https://www.bing.com/search"
        case .brave: "https://search.brave.com/search"
        case .kagi: "https://kagi.com/search"
        case .ecosia: "https://www.ecosia.org/search"
        }
    }

    func url(for text: String) -> URL? {
        // "+" has to be escaped too, because search engines read it as a space.
        let safe = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        return text.addingPercentEncoding(withAllowedCharacters: safe).flatMap { URL(string: "\(address)?q=\($0)") }
    }
}

/// Every key is optional on disk, so older and newer versions can read each other's files.
struct Preferences: Codable, Equatable {
    var appearance = "system"
    var searchEngine = SearchEngine.google
    var smoothScrolling = true
    var fitNarrowPages = true

    init() {}
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        appearance = (try? box.decode(String.self, forKey: .appearance)) ?? appearance
        searchEngine = (try? box.decode(SearchEngine.self, forKey: .searchEngine)) ?? searchEngine
        smoothScrolling = (try? box.decode(Bool.self, forKey: .smoothScrolling)) ?? smoothScrolling
        fitNarrowPages = (try? box.decode(Bool.self, forKey: .fitNarrowPages)) ?? fitNarrowPages
    }
}
