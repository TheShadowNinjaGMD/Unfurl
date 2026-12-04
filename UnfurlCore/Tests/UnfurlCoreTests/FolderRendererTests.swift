import XCTest
@testable import UnfurlCore

final class FolderRendererTests: XCTestCase {
    private func tempDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func touch(_ name: String, in dir: URL, contents: String = "x") throws {
        try Data(contents.utf8).write(to: dir.appendingPathComponent(name))
    }

    func testListsFoldersBeforeFiles() throws {
        let dir = try tempDir()
        try touch("a.txt", in: dir)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("zdir"), withIntermediateDirectories: false)
        let html = try FolderRenderer().render(url: dir)
        let folderIndex = try XCTUnwrap(html.range(of: "zdir/")).lowerBound
        let fileIndex = try XCTUnwrap(html.range(of: "a.txt")).lowerBound
        XCTAssertLessThan(folderIndex, fileIndex)
    }

    func testEmptyFolderMessage() throws {
        let html = try FolderRenderer().render(url: tempDir())
        XCTAssertTrue(html.contains("This folder is empty."))
    }

    func testSymlinkNotFollowed() throws {
        let dir = try tempDir()
        try touch("real.txt", in: dir)
        try FileManager.default.createSymbolicLink(
            at: dir.appendingPathComponent("loop"), withDestinationURL: dir)
        let html = try FolderRenderer().render(url: dir)
        XCTAssertTrue(html.contains("\u{2192}"))
        XCTAssertEqual(html.components(separatedBy: "real.txt").count - 1, 1)
    }

    func testTruncatesAtMaxEntries() throws {
        let dir = try tempDir()
        for i in 0..<10 { try touch("f\(i).txt", in: dir) }
        let html = try FolderRenderer(maxEntries: 3).render(url: dir)
        XCTAssertTrue(html.contains("Showing first 3 items."))
        XCTAssertTrue(html.contains("3 items"))
    }

    func testEscapesFileNames() throws {
        let dir = try tempDir()
        try touch("<b>.txt", in: dir)
        let html = try FolderRenderer().render(url: dir)
        XCTAssertFalse(html.contains("<b>.txt"))
        XCTAssertTrue(html.contains("&lt;b&gt;.txt"))
    }

    func testRespectsMaxDepth() throws {
        let dir = try tempDir()
        let deep = dir.appendingPathComponent("a/b", isDirectory: true)
        try FileManager.default.createDirectory(at: deep, withIntermediateDirectories: true)
        try touch("deep.txt", in: deep)
        let html = try FolderRenderer(maxDepth: 1).render(url: dir)
        XCTAssertTrue(html.contains("a/"))
        XCTAssertFalse(html.contains("deep.txt"))
    }

    func testUnreadableRootThrows() {
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        XCTAssertThrowsError(try FolderRenderer().render(url: missing))
    }

    func testHiddenItemsCanBeHidden() throws {
        let dir = try tempDir()
        try touch(".secret", in: dir)
        try touch("visible.txt", in: dir)
        XCTAssertTrue(try FolderRenderer(showHidden: true).render(url: dir).contains(".secret"))
        let html = try FolderRenderer(showHidden: false).render(url: dir)
        XCTAssertFalse(html.contains(".secret"))
        XCTAssertTrue(html.contains("visible.txt"))
    }
}
