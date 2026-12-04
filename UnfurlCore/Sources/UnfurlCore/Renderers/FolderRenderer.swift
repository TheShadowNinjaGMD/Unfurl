import Foundation

/// Renders a folder's contents as a nested tree. Never follows symlinks,
/// skips entries it cannot read, and stops at `maxEntries`.
public struct FolderRenderer: Renderer {
    public let maxEntries: Int
    public let maxDepth: Int
    public let showHidden: Bool

    public init(maxEntries: Int = 2000, maxDepth: Int = 3, showHidden: Bool = true) {
        self.maxEntries = maxEntries
        self.maxDepth = maxDepth
        self.showHidden = showHidden
    }

    private struct State {
        var count = 0
        var truncated = false
    }

    public func render(url: URL) throws -> String {
        let name = url.lastPathComponent
        var state = State()
        // Reading the top level may throw; the caller shows that error.
        let tree = try list(url, depth: 0, state: &state, throwing: true)
        if state.count == 0 {
            return HTMLPage.message(title: name, "This folder is empty.")
        }
        var body = "<p class=\"muted\">\(state.count) item\(state.count == 1 ? "" : "s")</p>\n" + tree
        if state.truncated {
            body += "<p class=\"note\">Showing first \(maxEntries) items.</p>\n"
        }
        return HTMLPage.wrap(title: name, body: body)
    }

    private func list(_ dir: URL, depth: Int, state: inout State, throwing: Bool = false) throws -> String {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isSymbolicLinkKey, .fileSizeKey]
        let entries: [URL]
        if throwing {
            entries = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: keys, options: [])
        } else if let found = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: keys, options: []) {
            entries = found
        } else {
            return ""
        }

        let visible = showHidden ? entries : entries.filter { !$0.lastPathComponent.hasPrefix(".") }
        let items: [(url: URL, isDir: Bool, isLink: Bool, size: Int?)] = visible.map { entry in
            let values = try? entry.resourceValues(forKeys: Set(keys))
            return (entry, values?.isDirectory ?? false, values?.isSymbolicLink ?? false, values?.fileSize)
        }
        let sorted = items.sorted {
            let aDir = $0.isDir && !$0.isLink, bDir = $1.isDir && !$1.isLink
            if aDir != bDir { return aDir }
            return $0.url.lastPathComponent.localizedStandardCompare($1.url.lastPathComponent) == .orderedAscending
        }

        var html = "<ul>\n"
        for item in sorted {
            if state.count >= maxEntries {
                state.truncated = true
                break
            }
            state.count += 1
            let fileName = item.url.lastPathComponent
            let hiddenClass = fileName.hasPrefix(".") ? " class=\"muted\"" : ""
            if item.isLink {
                let target = (try? FileManager.default.destinationOfSymbolicLink(atPath: item.url.path)) ?? "?"
                html += "<li\(hiddenClass)>\(HTMLPage.escape(fileName)) \u{2192} \(HTMLPage.escape(target))</li>\n"
            } else if item.isDir {
                html += "<li\(hiddenClass)>\u{1F4C1} \(HTMLPage.escape(fileName))/"
                if depth + 1 < maxDepth {
                    html += (try? list(item.url, depth: depth + 1, state: &state)) ?? ""
                }
                html += "</li>\n"
            } else {
                let size = item.size.map { " <span class=\"muted\">\(ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file))</span>" } ?? ""
                html += "<li\(hiddenClass)>\(HTMLPage.escape(fileName))\(size)</li>\n"
            }
        }
        html += "</ul>\n"
        return html
    }
}
