import Foundation

/// Shared page shell and escaping used by every renderer.
public enum HTMLPage {
    /// Escapes text for safe inclusion in HTML element content or attribute values.
    public static func escape(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.count)
        for ch in text {
            switch ch {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            case "\"": out += "&quot;"
            case "'": out += "&#39;"
            default: out.append(ch)
            }
        }
        return out
    }

    /// Wraps `body` (already-safe HTML) in a full document with a strict
    /// Content-Security-Policy and light/dark styling. `title` is escaped here.
    public static func wrap(title: String, body: String) -> String {
        """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data:">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>\(escape(title))</title>
        <style>
        :root { color-scheme: light dark; --fg: #1d1d1f; --bg: #ffffff; --muted: #6e6e73; --line: #d2d2d7; --accent: #0a6cff; }
        @media (prefers-color-scheme: dark) {
          :root { --fg: #f5f5f7; --bg: #1c1c1e; --muted: #98989d; --line: #3a3a3c; --accent: #4d9bff; }
        }
        body { font: 14px/1.5 -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif; color: var(--fg); background: var(--bg); margin: 0; padding: 16px 20px; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid var(--line); padding: 4px 8px; text-align: left; vertical-align: top; }
        th { position: sticky; top: 0; background: var(--bg); }
        pre, code { font-family: ui-monospace, "SF Mono", Menlo, monospace; font-size: 12.5px; }
        pre { margin: 0; white-space: pre; overflow-x: auto; }
        .muted { color: var(--muted); }
        .note { color: var(--muted); font-style: italic; margin-top: 12px; }
        a { color: var(--accent); }
        </style>
        </head>
        <body>
        \(body)
        </body>
        </html>
        """
    }

    /// A page containing only a centered, muted message (empty file, binary file, etc.).
    public static func message(title: String, _ text: String) -> String {
        wrap(title: title, body: "<p class=\"muted\">\(escape(text))</p>")
    }
}
