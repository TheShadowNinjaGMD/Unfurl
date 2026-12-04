import XCTest
@testable import UnfurlCore

final class CodeRendererTests: XCTestCase {
    private func tempFile(_ content: Data, ext: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
        try content.write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func render(_ text: String, ext: String, maxBytes: Int = 1_000_000,
                        options: CodeOptions = CodeOptions()) throws -> String {
        try CodeRenderer(maxBytes: maxBytes, options: options).render(url: tempFile(Data(text.utf8), ext: ext))
    }

    func testHighlightsSwiftKeyword() throws {
        let html = try render("let x = 1\n", ext: "swift")
        // The page CSS also names this class, so assert on an actual span.
        XCTAssertTrue(html.contains("<span class=\"hljs-keyword\">let</span>"))
    }

    func testUnknownExtensionIsPlainEscapedText() throws {
        let html = try render("a < b\n", ext: "zzz")
        XCTAssertTrue(html.contains("a &lt; b"))
        XCTAssertFalse(html.contains("hljs-keyword\">"))
    }

    func testBinaryFileMessage() throws {
        let html = try CodeRenderer().render(url: tempFile(Data([0x61, 0x00, 0x62]), ext: "swift"))
        XCTAssertTrue(html.contains("Binary file"))
    }

    func testEmptyFile() throws {
        XCTAssertTrue(try render("", ext: "swift").contains("This file is empty."))
    }

    func testTruncatesLargeFile() throws {
        let html = try render(String(repeating: "x\n", count: 500), ext: "txt", maxBytes: 100)
        XCTAssertTrue(html.contains("only the start is shown"))
    }

    func testEscapesHTMLInSource() throws {
        let html = try render("<script>alert(1)</script>\n", ext: "txt")
        XCTAssertFalse(html.contains("<script>alert"))
        XCTAssertTrue(html.contains("&lt;script&gt;"))
    }

    func testEscapesHTMLInHighlightedSource() throws {
        let html = try render("let s = \"<script>\"\n", ext: "swift")
        XCTAssertFalse(html.contains("<script>"))
    }

    func testShowsLineNumbers() throws {
        let html = try render("a\nb\nc\n", ext: "txt")
        XCTAssertTrue(html.contains("<td class=\"n\">1</td>"))
        XCTAssertTrue(html.contains("<td class=\"n\">3</td>"))
        XCTAssertFalse(html.contains("<td class=\"n\">4</td>"))
    }

    func testLargeFileSkipsHighlighting() throws {
        let big = String(repeating: "let x = 1\n", count: 30_000)
        let html = try render(big, ext: "swift")
        XCTAssertTrue(html.contains("Syntax highlighting skipped"))
        XCTAssertFalse(html.contains("<span class=\"hljs-keyword\">"))
    }

    func testMakefileByName() {
        XCTAssertEqual(CodeRenderer.language(for: URL(fileURLWithPath: "/tmp/Makefile")), "makefile")
    }

    func testLineNumbersCanBeHidden() throws {
        let html = try render("a\nb\n", ext: "txt", options: CodeOptions(lineNumbers: false))
        XCTAssertFalse(html.contains("class=\"n\""))
        XCTAssertTrue(html.contains("<td class=\"l\">a</td>"))
    }

    func testWrapLongLinesTogglesPreWrap() throws {
        XCTAssertTrue(try render("a\n", ext: "txt", options: CodeOptions(wrapLines: true)).contains("pre-wrap"))
        XCTAssertFalse(try render("a\n", ext: "txt", options: CodeOptions(wrapLines: false)).contains("pre-wrap"))
    }

    func testFontSizeIsApplied() throws {
        XCTAssertTrue(try render("a\n", ext: "txt", options: CodeOptions(fontSize: 18)).contains("font-size: 18px"))
    }

    func testSplitLinesReopensSpansAcrossNewlines() {
        let lines = CodeRenderer.splitLines("<span class=\"c\">a\nb</span>")
        XCTAssertEqual(lines, ["<span class=\"c\">a</span>", "<span class=\"c\">b</span>"])
    }

    func testCRLFSourceHasNoCarriageReturns() throws {
        let html = try render("a\r\nb\r\n", ext: "txt")
        XCTAssertFalse(html.contains("\r"))
        XCTAssertTrue(html.contains("<td class=\"n\">2</td>"))
        XCTAssertFalse(html.contains("<td class=\"n\">3</td>"))
    }

    func testMultilineCommentStaysBalanced() throws {
        let html = try render("/* one\ntwo */\nlet x = 1\n", ext: "swift")
        let opens = html.components(separatedBy: "<span").count - 1
        let closes = html.components(separatedBy: "</span>").count - 1
        XCTAssertEqual(opens, closes)
    }

    func testRenderSampleWorksWithoutAFile() {
        let html = CodeRenderer().renderSample("let y = 2", name: "Sample.swift", language: "swift")
        XCTAssertTrue(html.contains("<span class=\"hljs-keyword\">let</span>"))
    }
}
