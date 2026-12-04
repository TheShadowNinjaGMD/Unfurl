import Foundation

/// Renders CSV and TSV files as an HTML table with row and column counts.
public struct CSVRenderer: Renderer {
    public let maxRows: Int
    private let maxBytes = 10_000_000

    public init(maxRows: Int = 5000) {
        self.maxRows = maxRows
    }

    // MARK: Parsing

    /// Single-pass state machine. Handles quoted fields containing delimiters
    /// and newlines, doubled quotes, and LF / CRLF / CR line endings.
    public static func parse(_ text: String, delimiter: Character) -> [[String]] {
        let chars = Array(text)
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" {
                    if i + 1 < chars.count, chars[i + 1] == "\"" {
                        field.append("\"")
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(ch)
                }
            } else if ch == "\"" && field.isEmpty {
                inQuotes = true
            } else if ch == delimiter {
                row.append(field)
                field = ""
            } else if ch == "\n" || ch == "\r\n" || ch == "\r" {
                // Swift treats CRLF as a single Character, hence the explicit case.
                if !(row.isEmpty && field.isEmpty) {
                    row.append(field)
                    rows.append(row)
                }
                row = []
                field = ""
            } else {
                field.append(ch)
            }
            i += 1
        }
        if !row.isEmpty || !field.isEmpty {
            row.append(field)
            rows.append(row)
        }
        return rows
    }

    /// Picks the delimiter that splits the first five lines into a consistent
    /// number of columns; defaults to a comma.
    public static func sniffDelimiter(_ text: String) -> Character {
        let candidates: [Character] = [",", "\t", ";", "|"]
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: { $0.isNewline }).prefix(5)
        guard !lines.isEmpty else { return "," }
        var best: (delimiter: Character, count: Int)?
        for candidate in candidates {
            let counts = lines.map { $0.filter { $0 == candidate }.count }
            guard let first = counts.first, first > 0, counts.allSatisfy({ $0 == first }) else { continue }
            if best == nil || first > best!.count { best = (candidate, first) }
        }
        if let best { return best.delimiter }
        var total: (delimiter: Character, count: Int)?
        for candidate in candidates {
            let count = lines.reduce(0) { $0 + $1.filter { $0 == candidate }.count }
            if count > 0, total == nil || count > total!.count { total = (candidate, count) }
        }
        return total?.delimiter ?? ","
    }

    // MARK: Rendering

    public func render(url: URL) throws -> String {
        let name = url.lastPathComponent
        let loaded = try TextLoader.load(url: url, maxBytes: maxBytes)
        if loaded.isEmpty { return HTMLPage.message(title: name, "This file is empty.") }
        if loaded.isBinary { return HTMLPage.message(title: name, "Binary file, no preview.") }

        let delimiter = CSVRenderer.sniffDelimiter(loaded.text)
        var rows = CSVRenderer.parse(loaded.text, delimiter: delimiter)
        if rows.isEmpty { return HTMLPage.message(title: name, "This file is empty.") }

        let columnCount = rows.map(\.count).max() ?? 0
        let totalDataRows = max(rows.count - 1, 0)
        var rowTruncated = false
        if rows.count > maxRows + 1 {
            rows = Array(rows.prefix(maxRows + 1))
            rowTruncated = true
        }

        var body = "<p class=\"muted\">\(totalDataRows) rows \u{00D7} \(columnCount) columns</p>\n<table>\n"
        for (index, row) in rows.enumerated() {
            let tag = index == 0 ? "th" : "td"
            body += "<tr>"
            for column in 0..<columnCount {
                let cell = column < row.count ? row[column] : ""
                body += "<\(tag)>\(HTMLPage.escape(cell))</\(tag)>"
            }
            body += "</tr>\n"
        }
        body += "</table>\n"
        if rowTruncated {
            body += "<p class=\"note\">Showing first \(maxRows) rows.</p>\n"
        }
        if loaded.truncated {
            body += "<p class=\"note\">File is large; only the start was read.</p>\n"
        }
        return HTMLPage.wrap(title: name, body: body)
    }
}
