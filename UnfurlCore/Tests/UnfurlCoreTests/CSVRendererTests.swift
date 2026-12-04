import XCTest
@testable import UnfurlCore

final class CSVRendererTests: XCTestCase {
    private func tempFile(_ content: Data, ext: String = "csv") throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
        try content.write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func tempFile(_ text: String, ext: String = "csv") throws -> URL {
        try tempFile(Data(text.utf8), ext: ext)
    }

    func testParsesQuotedFieldWithDelimiter() {
        XCTAssertEqual(CSVRenderer.parse("a,\"b,c\",d", delimiter: ","), [["a", "b,c", "d"]])
    }

    func testParsesQuotedNewline() {
        XCTAssertEqual(CSVRenderer.parse("a,\"b\nc\"\nd,e", delimiter: ","), [["a", "b\nc"], ["d", "e"]])
    }

    func testParsesEscapedQuote() {
        XCTAssertEqual(CSVRenderer.parse("\"he said \"\"hi\"\"\"", delimiter: ","), [["he said \"hi\""]])
    }

    func testHandlesCRLF() {
        XCTAssertEqual(CSVRenderer.parse("a,b\r\nc,d\r\n", delimiter: ","), [["a", "b"], ["c", "d"]])
    }

    func testStripsBOM() throws {
        var data = Data([0xEF, 0xBB, 0xBF])
        data.append(Data("name,age\nAda,36\n".utf8))
        let html = try CSVRenderer().render(url: tempFile(data))
        XCTAssertTrue(html.contains("<th>name</th>"))
    }

    func testSniffsTabVersusComma() {
        XCTAssertEqual(CSVRenderer.sniffDelimiter("a\tb\tc\n1\t2\t3\n"), "\t")
        XCTAssertEqual(CSVRenderer.sniffDelimiter("a,b,c\n1,2,3\n"), ",")
        XCTAssertEqual(CSVRenderer.sniffDelimiter("just one column\n"), ",")
    }

    func testRaggedRowsDoNotCrash() throws {
        let html = try CSVRenderer().render(url: tempFile("a,b,c\n1\n1,2,3,4\n"))
        XCTAssertTrue(html.contains("<table>"))
        XCTAssertTrue(html.contains("4 columns"))
    }

    func testEmptyFileSaysEmpty() throws {
        let html = try CSVRenderer().render(url: tempFile(""))
        XCTAssertTrue(html.contains("This file is empty."))
    }

    func testTruncatesAtMaxRows() throws {
        let csv = "h\n" + (1...10).map(String.init).joined(separator: "\n")
        let html = try CSVRenderer(maxRows: 3).render(url: tempFile(csv))
        XCTAssertTrue(html.contains("Showing first 3 rows"))
        XCTAssertFalse(html.contains("<td>10</td>"))
        XCTAssertTrue(html.contains("<td>3</td>"))
    }

    func testEscapesHTMLInCells() throws {
        let html = try CSVRenderer().render(url: tempFile("h\n<script>alert(1)</script>\n"))
        XCTAssertFalse(html.contains("<script>"))
        XCTAssertTrue(html.contains("&lt;script&gt;"))
    }

    func testShowsRowAndColumnCounts() throws {
        let html = try CSVRenderer().render(url: tempFile("a,b\n1,2\n3,4\n"))
        XCTAssertTrue(html.contains("2 rows"))
        XCTAssertTrue(html.contains("2 columns"))
    }

    func testBinaryDataShowsMessage() throws {
        let html = try CSVRenderer().render(url: tempFile(Data([0x61, 0x00, 0x62])))
        XCTAssertTrue(html.contains("Binary file"))
    }

    func testCompleteFileEndingInInvalidUTF8KeepsEveryByte() {
        // Lone 0xE9 at the end is Latin-1 "é"; it must not be silently dropped.
        XCTAssertEqual(TextLoader.decode(Data([0x61, 0xE9]), truncated: false), "a\u{00E9}")
    }

    func testTruncatedFileMayDropSplitCharacter() {
        // "é" in UTF-8 is C3 A9; a cut after C3 leaves a dangling byte that is dropped.
        XCTAssertEqual(TextLoader.decode(Data([0x61, 0xC3]), truncated: true), "a")
    }

    func testLatin1FileDoesNotCrash() throws {
        let html = try CSVRenderer().render(url: tempFile(Data([0x61, 0x2C, 0xE9, 0x0A, 0x31, 0x2C, 0x32])))
        XCTAssertTrue(html.contains("<table>"))
    }
}
