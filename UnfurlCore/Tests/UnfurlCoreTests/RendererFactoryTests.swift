import XCTest
@testable import UnfurlCore

final class RendererFactoryTests: XCTestCase {
    private func settings() -> FormatSettings {
        FormatSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
    }

    private func tempFile(_ text: String, ext: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
        try Data(text.utf8).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    func testReturnsNilWhenFormatDisabled() throws {
        let s = settings()
        s.setEnabled(.csv, false)
        let url = try tempFile("a,b\n1,2\n", ext: "csv")
        XCTAssertNil(try RendererFactory.html(for: url, uti: "public.comma-separated-values-text", settings: s))
    }

    func testReturnsNilForUnknownUTI() throws {
        let url = try tempFile("x", ext: "bin")
        XCTAssertNil(try RendererFactory.html(for: url, uti: "public.jpeg", settings: settings()))
    }

    func testPicksCSVRendererForCSVUTI() throws {
        let url = try tempFile("a,b\n1,2\n", ext: "csv")
        let html = try XCTUnwrap(RendererFactory.html(for: url, uti: "public.comma-separated-values-text", settings: settings()))
        XCTAssertTrue(html.contains("<table>"))
    }

    func testPicksMarkdownRendererForMarkdownUTI() throws {
        let url = try tempFile("# Title\n", ext: "md")
        let html = try XCTUnwrap(RendererFactory.html(for: url, uti: "net.daringfireball.markdown", settings: settings()))
        XCTAssertTrue(html.contains("<h1"))
    }

    func testJSONMapsToCodeRenderer() throws {
        let url = try tempFile("{\"a\": 1}\n", ext: "json")
        let html = try XCTUnwrap(RendererFactory.html(for: url, uti: "public.json", settings: settings()))
        XCTAssertTrue(html.contains("class=\"code\""))
    }

    func testFactoryAppliesSavedCodeOptions() throws {
        let s = settings()
        s.codeOptions = CodeOptions(lineNumbers: false)
        let url = try tempFile("let a = 1\n", ext: "swift")
        let html = try XCTUnwrap(RendererFactory.html(for: url, uti: "public.swift-source", settings: s))
        XCTAssertFalse(html.contains("class=\"n\""))
    }

    func testFactoryAppliesSavedMarkdownDefaultView() throws {
        let s = settings()
        s.markdownOptions = MarkdownOptions(defaultView: .source)
        let url = try tempFile("# Title\n", ext: "md")
        let html = try XCTUnwrap(RendererFactory.html(for: url, uti: "net.daringfireball.markdown", settings: s))
        XCTAssertFalse(html.contains("<h1"))
    }
}
