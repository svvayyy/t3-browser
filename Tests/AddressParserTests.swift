import XCTest
@testable import T3Browser

final class AddressParserTests: XCTestCase {
    private func check(_ input: String, _ expected: String?, line: UInt = #line) {
        XCTAssertEqual(AddressParser.url(for: input)?.absoluteString, expected, line: line)
    }

    func testAddresses() {
        check("t3.gg", "https://t3.gg")
        check(" github.com/pingdotgg?a=1 ", "https://github.com/pingdotgg?a=1")
        check("http://example.com", "http://example.com")
        check("localhost:3000/x", "http://localhost:3000/x")
        check("router:8080", "http://router:8080")
        check("example.com.", "https://example.com.")
        check("192.168.1.5:8080", "http://192.168.1.5:8080")
    }

    func testEveryEngineEscapesTheQuery() {
        for engine in SearchEngine.allCases { XCTAssertTrue(engine.url(for: "c++ & go")!.absoluteString.hasSuffix("?q=c%2B%2B%20%26%20go"), engine.rawValue) }
        XCTAssertEqual(AddressParser.url(for: "react hooks", engine: .duckDuckGo)?.host, "duckduckgo.com")
    }

    func testSearches() {
        check("arc browser", "https://www.google.com/search?q=arc%20browser")
        check("c++", "https://www.google.com/search?q=c%2B%2B")
        check("theo", "https://www.google.com/search?q=theo")
        check("3.14", "https://www.google.com/search?q=3.14")
        check("a&b=c", "https://www.google.com/search?q=a%26b%3Dc")
        check("javascript:alert(1)", "https://www.google.com/search?q=javascript%3Aalert%281%29")
        check("   ", nil)
    }
}
