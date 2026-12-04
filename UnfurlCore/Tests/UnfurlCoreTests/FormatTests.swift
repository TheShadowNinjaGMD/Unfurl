import XCTest
@testable import UnfurlCore

final class FormatTests: XCTestCase {
    private func freshSettings() -> FormatSettings {
        FormatSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
    }

    func testMarkdownUTIMapsToMarkdown() {
        XCTAssertEqual(Format.format(forUTI: "net.daringfireball.markdown"), .markdown)
    }

    func testUnknownUTIReturnsNil() {
        XCTAssertNil(Format.format(forUTI: "public.jpeg"))
    }

    func testTSVMapsToCSV() {
        XCTAssertEqual(Format.format(forUTI: "public.tab-separated-values-text"), .csv)
        XCTAssertEqual(Format.format(forUTI: "public.comma-separated-values-text"), .csv)
    }

    func testFolderAndSourceCodeMap() {
        XCTAssertEqual(Format.format(forUTI: "public.folder"), .folder)
        XCTAssertEqual(Format.format(forUTI: "public.swift-source"), .code)
        XCTAssertEqual(Format.format(forUTI: "public.json"), .code)
        XCTAssertEqual(Format.format(forUTI: "public.yaml"), .code)
    }

    func testDefaultsAreEnabled() {
        let settings = freshSettings()
        for format in Format.allCases {
            XCTAssertTrue(settings.isEnabled(format))
        }
    }

    func testDisablingPersists() {
        let suite = UUID().uuidString
        let a = FormatSettings(defaults: UserDefaults(suiteName: suite)!)
        a.setEnabled(.markdown, false)
        let b = FormatSettings(defaults: UserDefaults(suiteName: suite)!)
        XCTAssertFalse(b.isEnabled(.markdown))
        XCTAssertTrue(b.isEnabled(.csv))
    }

    func testOptionDefaults() {
        let s = freshSettings()
        XCTAssertEqual(s.codeOptions, CodeOptions())
        XCTAssertEqual(s.markdownOptions, MarkdownOptions())
        XCTAssertEqual(s.folderOptions, FolderOptions())
    }

    func testOptionsPersist() {
        let suite = UUID().uuidString
        let a = FormatSettings(defaults: UserDefaults(suiteName: suite)!)
        a.codeOptions = CodeOptions(fontSize: 18, lineNumbers: false, wrapLines: true)
        a.markdownOptions = MarkdownOptions(defaultView: .source, showContents: false, zoomPercent: 130, wrapCodeBlocks: true)
        a.folderOptions = FolderOptions(scanSubfolders: false, maxDepth: 5, showHidden: false)
        let b = FormatSettings(defaults: UserDefaults(suiteName: suite)!)
        XCTAssertEqual(b.codeOptions, CodeOptions(fontSize: 18, lineNumbers: false, wrapLines: true))
        XCTAssertEqual(b.markdownOptions.defaultView, .source)
        XCTAssertEqual(b.markdownOptions.zoomPercent, 130)
        XCTAssertEqual(b.folderOptions, FolderOptions(scanSubfolders: false, maxDepth: 5, showHidden: false))
    }

    func testOutOfRangeOptionsAreClamped() {
        let s = freshSettings()
        s.codeOptions = CodeOptions(fontSize: 500)
        s.markdownOptions = MarkdownOptions(zoomPercent: 5)
        s.folderOptions = FolderOptions(maxDepth: 99)
        XCTAssertEqual(s.codeOptions.fontSize, 32)
        XCTAssertEqual(s.markdownOptions.zoomPercent, 50)
        XCTAssertEqual(s.folderOptions.maxDepth, 6)
    }

    func testTurningOffSubfoldersMeansTopLevelOnly() {
        XCTAssertEqual(FolderOptions(scanSubfolders: false, maxDepth: 4).effectiveDepth, 1)
        XCTAssertEqual(FolderOptions(scanSubfolders: true, maxDepth: 4).effectiveDepth, 4)
    }
}
