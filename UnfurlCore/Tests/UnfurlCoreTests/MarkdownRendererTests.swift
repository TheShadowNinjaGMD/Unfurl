import XCTest
@testable import UnfurlCore

final class MarkdownRendererTests: XCTestCase {
    private func render(_ markdown: String, maxBytes: Int = 2_000_000,
                        options: MarkdownOptions = MarkdownOptions()) throws -> String {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathExtension("md")
        try Data(markdown.utf8).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return try MarkdownRenderer(maxBytes: maxBytes, options: options).render(url: url)
    }

    func testRendersHeading() throws {
        XCTAssertTrue(try render("# Hi").contains("<h1"))
    }

    func testRendersTable() throws {
        let html = try render("| a | b |\n|---|---|\n| 1 | 2 |\n")
        XCTAssertTrue(html.contains("<table>"))
    }

    func testRendersTaskList() throws {
        XCTAssertTrue(try render("- [x] done\n- [ ] todo\n").contains("type=\"checkbox\""))
    }

    func testRendersStrikethrough() throws {
        XCTAssertTrue(try render("~~gone~~").contains("<del>"))
    }

    func testStripsScriptTag() throws {
        let html = try render("hello\n\n<script>alert(1)</script>\n")
        XCTAssertFalse(html.contains("<script>alert"))
    }

    func testStripsJavascriptLink() throws {
        let html = try render("[x](javascript:alert(1))")
        XCTAssertFalse(html.contains("javascript:"))
    }

    func testEmptyFile() throws {
        XCTAssertTrue(try render("").contains("This file is empty."))
    }

    func testTruncatesLargeInput() throws {
        let html = try render(String(repeating: "word ", count: 1000), maxBytes: 100)
        XCTAssertTrue(html.contains("only the start is shown"))
    }

    func testBuildsContentsListWithAnchors() throws {
        let html = try render("# A\n\n## B\n\ntext\n")
        XCTAssertTrue(html.contains("id=\"h-0\""))
        XCTAssertTrue(html.contains("href=\"#h-1\""))
    }

    func testSingleHeadingHasNoContentsList() throws {
        XCTAssertFalse(try render("# Only\n").contains("Contents"))
    }

    func testHeadingTextIsEscaped() throws {
        let html = try render("# A & B\n\n## C\n")
        XCTAssertTrue(html.contains("A &amp; B"))
    }

    func testContentsListCanBeHidden() throws {
        let html = try render("# A\n\n## B\n", options: MarkdownOptions(showContents: false))
        XCTAssertFalse(html.contains("Contents"))
    }

    func testZoomIsApplied() throws {
        XCTAssertTrue(try render("# A\n", options: MarkdownOptions(zoomPercent: 150)).contains("zoom: 1.50"))
    }

    func testCodeBlockWrappingIsOptIn() throws {
        XCTAssertFalse(try render("# A\n").contains("pre-wrap"))
        XCTAssertTrue(try render("# A\n", options: MarkdownOptions(wrapCodeBlocks: true)).contains("pre-wrap"))
    }

    func testSourceViewShowsRawMarkdownWithLineNumbers() throws {
        let html = try render("# Hi\n", options: MarkdownOptions(defaultView: .source))
        XCTAssertTrue(html.contains("<td class=\"n\">1</td>"))
        XCTAssertFalse(html.contains("<h1"))
    }

    func testRenderSampleWorksWithoutAFile() {
        XCTAssertTrue(MarkdownRenderer().renderSample("# Sample\n", name: "Sample.md").contains("<h1"))
    }
}
