import Foundation
import cmark_gfm
import cmark_gfm_extensions

/// Renders GitHub-flavoured Markdown. Raw HTML and unsafe link schemes are
/// dropped by cmark (the library's default, because UNSAFE is not set), and the
/// page CSP blocks scripts as a second layer.
public struct MarkdownRenderer: Renderer {
    public let maxBytes: Int
    public let options: MarkdownOptions
    /// Used for the source view, which shares the text appearance settings.
    public let codeOptions: CodeOptions

    public init(maxBytes: Int = 2_000_000,
                options: MarkdownOptions = MarkdownOptions(),
                codeOptions: CodeOptions = CodeOptions()) {
        self.maxBytes = maxBytes
        self.options = options
        self.codeOptions = codeOptions
    }

    struct Heading {
        let level: Int
        let text: String
    }

    public func render(url: URL) throws -> String {
        let name = url.lastPathComponent
        let loaded = try TextLoader.load(url: url, maxBytes: maxBytes)
        if loaded.isEmpty { return HTMLPage.message(title: name, "This file is empty.") }
        if loaded.isBinary { return HTMLPage.message(title: name, "Binary file, no preview.") }
        return page(text: loaded.text, name: name, truncated: loaded.truncated)
    }

    /// Renders Markdown that was not read from disk (used by the settings preview).
    public func renderSample(_ markdown: String, name: String) -> String {
        page(text: markdown, name: name, truncated: false)
    }

    private func page(text: String, name: String, truncated: Bool) -> String {
        if options.defaultView == .source {
            return CodeRenderer(maxBytes: maxBytes, options: codeOptions)
                .renderSample(text, name: name, language: "markdown", truncated: truncated)
        }

        var (html, headings) = MarkdownRenderer.convert(text)
        var contents = ""
        if options.showContents, let anchored = MarkdownRenderer.addAnchors(to: html, expected: headings.count) {
            html = anchored
            let entries = headings.enumerated().filter { $0.element.level <= 3 }
            if entries.count > 1 {
                contents = "<details open class=\"toc\"><summary>Contents</summary>\n<ul>\n"
                for (index, heading) in entries {
                    contents += "<li style=\"margin-left:\((heading.level - 1) * 14)px\"><a href=\"#h-\(index)\">\(HTMLPage.escape(heading.text))</a></li>\n"
                }
                contents += "</ul></details>\n"
            }
        }

        var body = style + contents + "<article class=\"md\">\n" + html + "</article>\n"
        if truncated {
            body += "<p class=\"note\">File is large; only the start is shown.</p>\n"
        }
        return HTMLPage.wrap(title: name, body: body)
    }

    private var style: String {
        let zoom = String(format: "%.2f", Double(options.zoomPercent) / 100)
        let wrap = options.wrapCodeBlocks ? ".md pre { white-space: pre-wrap; overflow-wrap: anywhere; }\n    " : ""
        return """
        <style>
        .md { max-width: 860px; margin: 0 auto; zoom: \(zoom); }
        .md img { max-width: 100%; }
        .md pre { background: rgba(127,127,127,0.12); padding: 10px 12px; border-radius: 6px; }
        \(wrap).md code { background: rgba(127,127,127,0.12); padding: 1px 4px; border-radius: 4px; }
        .md pre code { background: none; padding: 0; }
        .md blockquote { margin: 0; padding-left: 12px; border-left: 3px solid var(--line); color: var(--muted); }
        .toc { max-width: 860px; margin: 0 auto 16px; font-size: 13px; }
        .toc ul { list-style: none; padding-left: 0; margin: 6px 0 0; }
        </style>

        """
    }

    // MARK: cmark-gfm

    static func convert(_ markdown: String) -> (html: String, headings: [Heading]) {
        cmark_gfm_core_extensions_ensure_registered()
        guard let parser = cmark_parser_new(CMARK_OPT_DEFAULT) else { return ("", []) }
        defer { cmark_parser_free(parser) }
        for name in ["table", "strikethrough", "tasklist", "autolink"] {
            if let ext = cmark_find_syntax_extension(name) {
                cmark_parser_attach_syntax_extension(parser, ext)
            }
        }
        markdown.withCString { cmark_parser_feed(parser, $0, strlen($0)) }
        guard let document = cmark_parser_finish(parser) else { return ("", []) }
        defer { cmark_node_free(document) }

        var headings: [Heading] = []
        if let iterator = cmark_iter_new(document) {
            while cmark_iter_next(iterator) != CMARK_EVENT_DONE {
                guard let node = cmark_iter_get_node(iterator) else { continue }
                let level = Int(cmark_node_get_heading_level(node))
                // Heading level is 0 for non-heading nodes; the exit event repeats the node.
                if level > 0, cmark_iter_get_event_type(iterator) == CMARK_EVENT_ENTER {
                    headings.append(Heading(level: level, text: plainText(of: node)))
                }
            }
            cmark_iter_free(iterator)
        }

        guard let cString = cmark_render_html(document, CMARK_OPT_DEFAULT, cmark_parser_get_syntax_extensions(parser)) else {
            return ("", headings)
        }
        defer { free(cString) }
        return (String(cString: cString), headings)
    }

    private static func plainText(of heading: UnsafeMutablePointer<cmark_node>) -> String {
        var text = ""
        guard let iterator = cmark_iter_new(heading) else { return text }
        defer { cmark_iter_free(iterator) }
        while cmark_iter_next(iterator) != CMARK_EVENT_DONE {
            if let node = cmark_iter_get_node(iterator), let literal = cmark_node_get_literal(node) {
                text += String(cString: literal)
            }
        }
        return text
    }

    /// Gives each `<hN>` an id of `h-<index>`. Returns nil if the count does not
    /// match the headings found in the tree, in which case no contents list is shown.
    static func addAnchors(to html: String, expected: Int) -> String? {
        guard let regex = try? NSRegularExpression(pattern: "<h([1-6])>") else { return nil }
        let range = NSRange(html.startIndex..., in: html)
        let matches = regex.matches(in: html, range: range)
        guard matches.count == expected else { return nil }
        var result = html
        for (index, match) in matches.enumerated().reversed() {
            guard let whole = Range(match.range, in: result),
                  let level = Range(match.range(at: 1), in: result) else { return nil }
            result.replaceSubrange(whole, with: "<h\(result[level]) id=\"h-\(index)\">")
        }
        return result
    }
}
