import XCTest
@testable import T3Browser

@MainActor
final class StoreTests: XCTestCase {
    private var folder: URL!
    override func setUp() async throws { folder = FileManager.default.temporaryDirectory.appendingPathComponent("store-\(UUID())") }
    override func tearDown() async throws { try? FileManager.default.removeItem(at: folder) }

    private let a = URL(string: "http://localhost:3999/a")!, b = URL(string: "http://localhost:3999/b")!, c = URL(string: "http://localhost:3999/c")!

    func testCloseSelectsNeighborAndReopenRestores() {
        let store = BrowserStore(folder: folder)
        store.close(store.tabs[0])
        XCTAssertEqual(store.tabs.count, 1, "closing the last tab leaves a blank one")
        let first = store.newTab(a), second = store.newTab(b), third = store.newTab(c)
        store.select(second)
        store.close(second)
        XCTAssertEqual(store.selectedID, third.id)
        store.close(third)
        XCTAssertEqual(store.selectedID, first.id)
        store.reopen()
        XCTAssertEqual(store.selected?.url, c)
    }

    func testPinnedTabsStayFirstAndSurviveRestart() {
        let store = BrowserStore(folder: folder)
        store.newTab(a)
        let pinned = store.newTab(b)
        store.togglePin(pinned)
        XCTAssertEqual(store.tabs.first?.id, pinned.id)
        store.save()
        let again = BrowserStore(folder: folder)
        XCTAssertEqual(again.tabs.map(\.url), [b, a])
        XCTAssertEqual(again.tabs.map(\.isPinned), [true, false])
        XCTAssertEqual(again.selected?.url, b)
        XCTAssertFalse(again.tabs[1].isLoaded, "restored tabs wait until they are opened")
    }

    func testMoveOntoPinnedTabPins() {
        let store = BrowserStore(folder: folder)
        let one = store.newTab(a), two = store.newTab(b)
        store.togglePin(one)
        store.move(two.id, onto: one)
        XCTAssertTrue(two.isPinned)
        XCTAssertEqual(store.tabs.first?.id, two.id)
    }

    func testUnreadableStateIsKept() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: folder.appendingPathComponent("state.json"))
        XCTAssertEqual(BrowserStore(folder: folder).tabs.count, 1)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: folder.path).contains { $0.contains("unreadable") })
    }

    func testPaletteRanking() {
        let whole = PaletteSearch.score("arc", title: "Arc browser")!, prefix = PaletteSearch.score("arc", title: "Archive")!
        XCTAssertGreaterThan(whole, prefix)
        XCTAssertNil(PaletteSearch.score("arc zebra", title: "Arc browser"))
        XCTAssertNotNil(PaletteSearch.score("github", title: "Pull requests", keywords: "https://github.com/pulls"))
    }

    func testIconsAreBundled() {
        for name in ["plus", "search", "x", "pin", "earth", "refresh-cw", "panel-left-close", "ellipsis-vertical"] {
            XCTAssertNotNil(Bundle.main.url(forResource: name, withExtension: "svg"), name)
        }
    }
}

final class FaviconShadeTests: XCTestCase {
    private func icon(_ fills: [(NSColor, NSRect)]) -> NSImage {
        NSImage(size: NSSize(width: 32, height: 32), flipped: false) { _ in fills.forEach { $0.0.setFill(); $0.1.fill() }; return true }
    }

    func testOnlySingleShadeIconsAreRecolored() {
        let whole = NSRect(x: 0, y: 0, width: 32, height: 32), middle = NSRect(x: 8, y: 8, width: 16, height: 16)
        XCTAssertTrue(icon([(.white, middle)]).isOneShade)
        XCTAssertTrue(icon([(.black, middle)]).isOneShade)
        XCTAssertFalse(icon([(.orange, middle)]).isOneShade)
        XCTAssertFalse(icon([(.white, whole), (.black, middle)]).isOneShade)
        XCTAssertFalse(icon([(.white, whole)]).isOneShade, "a solid square has no shape to keep")
    }
}

@MainActor
final class SunsetTests: XCTestCase {
    func testScriptFinishesTypingAndCountsDownInOrder() {
        XCTAssertEqual(SunsetScript.typed(0, at: 0), "")
        for line in SunsetScript.lines.indices { XCTAssertEqual(SunsetScript.typed(line, at: SunsetScript.letterEnd - 1), SunsetScript.lines[line], "readable before it fades") }
        let seen = stride(from: 0, to: SunsetScript.end, by: 0.05).compactMap(SunsetScript.count(at:))
        XCTAssertEqual(seen.reduce(into: [Int]()) { if $0.last != $1 { $0.append($1) } }, [0, 1, 2])
    }

    func testSunsetNeverTouchesTabs() {
        let store = BrowserStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent("sunset-\(UUID())"))
        store.newTab(URL(string: "http://localhost:3999/a")!)
        let before = store.tabs.map(\.id), selected = store.selectedID
        store.sunset()
        XCTAssertNotNil(store.sunsetStart)
        store.endSunset()
        XCTAssertTrue(store.joking)
        XCTAssertEqual(store.tabs.map(\.id), before)
        XCTAssertEqual(store.selectedID, selected)
    }
}
