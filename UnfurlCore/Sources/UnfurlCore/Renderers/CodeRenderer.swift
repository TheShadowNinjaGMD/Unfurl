import Foundation
import JavaScriptCore

/// Runs the vendored highlight.js bundle inside JavaScriptCore. The JS context
/// is created once and guarded by a lock (JSContext is not thread-safe).
final class Highlighter {
    static let shared = Highlighter()

    private let context: JSContext?
    private let lock = NSLock()

    private init() {
        guard
            let url = Bundle.module.url(forResource: "highlight.min", withExtension: "js", subdirectory: "Resources"),
            let source = try? String(contentsOf: url, encoding: .utf8),
            let context = JSContext()
        else {
            self.context = nil
            return
        }
        context.evaluateScript(source)
        self.context = context
    }

    /// Returns highlighted HTML, or nil if the language is unknown or highlighting fails.
    func highlight(_ code: String, language: String) -> String? {
        lock.lock()
        defer { lock.unlock() }
        guard
            let hljs = context?.objectForKeyedSubscript("hljs"), !hljs.isUndefined,
            let known = hljs.invokeMethod("getLanguage", withArguments: [language]),
            !known.isUndefined, !known.isNull,
            let result = hljs.invokeMethod("highlight", withArguments: [code, ["language": language, "ignoreIllegals": true]]),
            let value = result.objectForKeyedSubscript("value"), value.isString
        else { return nil }
        return value.toString()
    }
}

/// Renders source code with syntax highlighting. Every line is its own table row,
/// so line numbers stay aligned even when long lines wrap.
public struct CodeRenderer: Renderer {
    public let maxBytes: Int
    public let options: CodeOptions
    /// Files larger than this are shown as plain text; highlighting a huge file would stall Quick Look.
    static let highlightLimit = 200_000

    public init(maxBytes: Int = 1_000_000, options: CodeOptions = CodeOptions()) {
        self.maxBytes = maxBytes
        self.options = options
    }

    static let languagesByExtension: [String: String] = [
        "swift": "swift", "py": "python", "pyw": "python", "js": "javascript", "mjs": "javascript",
        "cjs": "javascript", "jsx": "javascript", "ts": "typescript", "tsx": "typescript",
        "json": "json", "yml": "yaml", "yaml": "yaml", "rs": "rust", "go": "go",
        "c": "c", "h": "c", "cpp": "cpp", "cc": "cpp", "cxx": "cpp", "hpp": "cpp",
        "m": "objectivec", "mm": "objectivec", "java": "java", "kt": "kotlin", "kts": "kotlin",
        "cs": "csharp", "rb": "ruby", "php": "php", "sh": "bash", "bash": "bash", "zsh": "bash",
        "sql": "sql", "html": "xml", "htm": "xml", "xml": "xml", "plist": "xml", "svg": "xml",
        "css": "css", "scss": "scss", "less": "less", "lua": "lua", "pl": "perl", "r": "r",
        "toml": "ini", "ini": "ini", "cfg": "ini", "diff": "diff", "patch": "diff",
        "vb": "vbnet", "graphql": "graphql", "gql": "graphql", "mk": "makefile",
        "md": "markdown", "markdown": "markdown"
    ]

    static func language(for url: URL) -> String? {
        if url.lastPathComponent == "Makefile" { return "makefile" }
        return languagesByExtension[url.pathExtension.lowercased()]
    }

    public func render(url: URL) throws -> String {
        let name = url.lastPathComponent
        let loaded = try TextLoader.load(url: url, maxBytes: maxBytes)
        if loaded.isEmpty { return HTMLPage.message(title: name, "This file is empty.") }
        if loaded.isBinary { return HTMLPage.message(title: name, "Binary file, no preview.") }
        return page(text: loaded.text, name: name, language: CodeRenderer.language(for: url), truncated: loaded.truncated)
    }

    /// Renders text that was not read from disk (the settings preview, and the
    /// Markdown source view). `language` is a highlight.js language name, or nil for plain text.
    public func renderSample(_ text: String, name: String, language: String?, truncated: Bool = false) -> String {
        page(text: text, name: name, language: language, truncated: truncated)
    }

    private func page(text rawText: String, name: String, language: String?, truncated: Bool) -> String {
        // Swift treats CRLF as one Character, so normalise before splitting on "\n".
        let text = rawText.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")

        var highlighted: String?
        var skippedHighlight = false
        if let language {
            if text.utf8.count <= CodeRenderer.highlightLimit {
                highlighted = Highlighter.shared.highlight(text, language: language)
            } else {
                skippedHighlight = true
            }
        }

        var lines = CodeRenderer.splitLines(highlighted ?? HTMLPage.escape(text))
        if lines.count > 1, lines.last == "" { lines.removeLast() }

        var rows = ""
        for (index, line) in lines.enumerated() {
            rows += "<tr>"
            if options.lineNumbers { rows += "<td class=\"n\">\(index + 1)</td>" }
            rows += "<td class=\"l\">\(line)</td></tr>\n"
        }

        let size = String(format: "%g", options.fontSize)
        let wrapCSS = options.wrapLines
            ? "table.code { width: 100%; } td.l { white-space: pre-wrap; overflow-wrap: anywhere; }"
            : "td.l { white-space: pre; }"

        var body = """
        <style>
        table.code { border-collapse: collapse; font-family: ui-monospace, "SF Mono", Menlo, monospace; font-size: \(size)px; line-height: 1.55; }
        table.code td { border: none; padding: 0 10px; vertical-align: top; height: 1.55em; }
        td.n { text-align: right; color: var(--muted); user-select: none; -webkit-user-select: none; border-right: 1px solid var(--line); width: 1%; white-space: nowrap; }
        \(wrapCSS)
        .hljs-keyword, .hljs-built_in, .hljs-selector-tag { color: #ad3da4; }
        .hljs-string, .hljs-regexp { color: #d12f1b; }
        .hljs-number, .hljs-literal { color: #272ad8; }
        .hljs-comment, .hljs-quote { color: #707f8c; }
        .hljs-title, .hljs-section { color: #3e8087; }
        .hljs-attr, .hljs-attribute, .hljs-variable, .hljs-type { color: #4b21b0; }
        @media (prefers-color-scheme: dark) {
          .hljs-keyword, .hljs-built_in, .hljs-selector-tag { color: #fc5fa3; }
          .hljs-string, .hljs-regexp { color: #fc6a5d; }
          .hljs-number, .hljs-literal { color: #d0bf69; }
          .hljs-comment, .hljs-quote { color: #7f8c98; }
          .hljs-title, .hljs-section { color: #67b7a4; }
          .hljs-attr, .hljs-attribute, .hljs-variable, .hljs-type { color: #a167e6; }
        }
        </style>
        <table class="code">
        \(rows)</table>

        """
        if skippedHighlight {
            body += "<p class=\"note\">Syntax highlighting skipped for large files.</p>\n"
        }
        if truncated {
            body += "<p class=\"note\">File is large; only the start is shown.</p>\n"
        }
        return HTMLPage.wrap(title: name, body: body)
    }

    /// Splits highlighted HTML into lines. A highlight span can run across a newline
    /// (a block comment, say), so spans open at a line break are closed there and
    /// reopened at the start of the next line.
    static func splitLines(_ html: String) -> [String] {
        var lines: [String] = []
        var current = ""
        var open: [String] = []
        var index = html.startIndex
        while index < html.endIndex {
            let ch = html[index]
            if ch == "<", let close = html[index...].firstIndex(of: ">") {
                let tag = String(html[index...close])
                if tag.hasPrefix("</") {
                    if !open.isEmpty { open.removeLast() }
                } else {
                    open.append(tag)
                }
                current += tag
                index = html.index(after: close)
            } else if ch == "\n" {
                current += String(repeating: "</span>", count: open.count)
                lines.append(current)
                current = open.joined()
                index = html.index(after: index)
            } else {
                current.append(ch)
                index = html.index(after: index)
            }
        }
        lines.append(current)
        return lines
    }
}
