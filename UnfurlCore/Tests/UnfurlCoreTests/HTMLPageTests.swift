import XCTest
@testable import UnfurlCore

final class HTMLPageTests: XCTestCase {
    func testEscapeReplacesAngleBracketsAmpersandAndQuotes() {
        XCTAssertEqual(HTMLPage.escape("<a href=\"x\">&"), "&lt;a href=&quot;x&quot;&gt;&amp;")
    }

    func testWrapIncludesTitleBodyAndCSP() {
        let html = HTMLPage.wrap(title: "T", body: "<p>hello</p>")
        XCTAssertTrue(html.contains("<title>T</title>"))
        XCTAssertTrue(html.contains("<p>hello</p>"))
        XCTAssertTrue(html.contains("default-src 'none'"))
    }

    func testWrapEscapesTitle() {
        XCTAssertTrue(HTMLPage.wrap(title: "<x>", body: "").contains("<title>&lt;x&gt;</title>"))
    }

    func testMessagePageEscapesText() {
        XCTAssertTrue(HTMLPage.message(title: "t", "a < b").contains("a &lt; b"))
    }
}
