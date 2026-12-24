import XCTest
@testable import T3Browser

final class WheelGlideTests: XCTestCase {
    func testTravelsTheSameDistanceInManySmallSteps() {
        var glide = WheelGlide()
        glide.add(x: 0, y: -3)
        var moves: [Int] = []
        while !glide.isDone, moves.count < 200 { moves.append(glide.step(1.0 / 60).y) }
        XCTAssertEqual(moves.reduce(0, +), -120)
        XCTAssertGreaterThan(moves.count, 10)
        XCTAssertLessThan(moves.count, 40, "settles in well under a second")
        XCTAssertTrue(moves.allSatisfy { $0 <= 0 && $0 > -40 })
    }

    func testTinyAndReversedNotches() {
        var small = WheelGlide()
        small.add(x: 0, y: 0.1)
        var total = 0
        while !small.isDone { total += small.step(1.0 / 144).y }
        XCTAssertEqual(total, 4)
        var turn = WheelGlide()
        turn.add(x: 0, y: -10)
        _ = turn.step(1.0 / 60)
        turn.add(x: 0, y: 1)
        XCTAssertGreaterThanOrEqual(turn.step(1.0 / 60).y, 0, "turning back does not keep going the old way")
    }
}

final class SuggestionTests: XCTestCase {
    private let now = Date()
    private func visit(_ address: String, _ title: String, days: Double = 0, count: Int = 1) -> Visit {
        Visit(title: title, url: URL(string: address)!, date: now.addingTimeInterval(-days * 86_400), count: count)
    }

    func testCompletesKnownSites() {
        let history = [visit("https://github.com/a/b", "Repo", count: 5), visit("https://www.gitlab.com/", "GitLab", days: 40)]
        XCTAssertEqual(Suggestions.completion("gi", in: history, now: now), "github.com")
        XCTAssertEqual(Suggestions.completion("gitl", in: history, now: now), "gitlab.com")
        XCTAssertNil(Suggestions.completion("g", in: history, now: now))
        XCTAssertNil(Suggestions.completion("github.com", in: history, now: now))
        XCTAssertNil(Suggestions.completion("git hub", in: history, now: now))
    }

    func testFrequentAndRecentPagesWin() {
        let history = [visit("https://a.com/", "Cats", days: 60), visit("https://b.com/", "Cats", count: 8), visit("https://c.com/", "Dogs")]
        XCTAssertEqual(Suggestions.matches("cats", in: history, now: now).map(\.url.host), ["b.com", "a.com"])
    }

    func testOlderSavedFilesStillLoad() throws {
        let old = Data(#"{"title":"A","url":"https://a.com","date":0}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(Visit.self, from: old).count, 1)
        let mixed = Data(#"{"searchEngine":"AltaVista","appearance":"dark"}"#.utf8)
        let preferences = try JSONDecoder().decode(Preferences.self, from: mixed)
        XCTAssertEqual(preferences.searchEngine, .google)
        XCTAssertEqual(preferences.appearance, "dark")
        XCTAssertTrue(preferences.smoothScrolling)
    }
}

@MainActor
final class PrivateTabTests: XCTestCase {
    func testPrivateTabsLeaveNothingBehind() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("private-\(UUID())")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = BrowserStore(folder: folder)
        let tab = store.newTab(URL(string: "http://localhost:3999/secret")!, isPrivate: true)
        XCTAssertFalse(tab.webView.configuration.websiteDataStore.isPersistent)
        tab.didFinishPage?(tab)
        XCTAssertTrue(store.history.isEmpty)
        store.save()
        XCTAssertFalse(try String(contentsOf: folder.appendingPathComponent("state.json"), encoding: .utf8).contains("secret"))
        store.close(tab)
        XCTAssertTrue(store.closed.isEmpty)
    }
}

final class PageFailureTests: XCTestCase {
    private func failure(_ code: Int, _ address: String, dark: Bool = true) -> PageFailure {
        PageFailure(NSError(domain: NSURLErrorDomain, code: code), url: URL(string: address), isDark: dark)
    }

    func testReasonsMatchTheProblem() {
        XCTAssertEqual(failure(NSURLErrorCannotConnectToHost, "http://localhost:3000").title, "Nothing is running on this port")
        XCTAssertEqual(failure(NSURLErrorCannotConnectToHost, "https://a.com").title, "This site can't be reached")
        XCTAssertEqual(failure(NSURLErrorServerCertificateUntrusted, "https://a.com").title, "This connection isn't secure")
        XCTAssertEqual(failure(NSURLErrorNotConnectedToInternet, "https://github.com").title, "You're offline")
        XCTAssertNotEqual(failure(NSURLErrorTimedOut, "https://github.com").hint, failure(NSURLErrorTimedOut, "https://github.com", dark: false).hint)
        XCTAssertTrue(failure(NSURLErrorTimedOut, "https://a.com").reason.contains("-1001"))
    }
}
