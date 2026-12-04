import Foundation

/// A renderer turns the file at `url` into a complete HTML document.
public protocol Renderer {
    func render(url: URL) throws -> String
}

/// Text read from disk with a size cap and tolerant decoding.
public struct LoadedText {
    public let text: String
    /// True when the file was larger than the cap and only the start was read.
    public let truncated: Bool
    /// True when the file has zero bytes.
    public let isEmpty: Bool
    /// True when the bytes contain NUL, i.e. it is almost certainly not text.
    public let isBinary: Bool
}

public enum TextLoader {
    /// Reads at most `maxBytes` from `url`. Strips a UTF-8 BOM and decodes as
    /// UTF-8, falling back to ISO-8859-1 so odd encodings never crash a preview.
    public static func load(url: URL, maxBytes: Int) throws -> LoadedText {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        // Read one byte past the cap so we can tell the file was cut.
        let data = try handle.read(upToCount: maxBytes + 1) ?? Data()
        if data.isEmpty {
            return LoadedText(text: "", truncated: false, isEmpty: true, isBinary: false)
        }
        let truncated = data.count > maxBytes
        var bytes = truncated ? data.prefix(maxBytes) : data[...]
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { bytes = bytes.dropFirst(3) }
        let isBinary = bytes.contains(0)
        return LoadedText(text: decode(bytes, truncated: truncated), truncated: truncated, isEmpty: false, isBinary: isBinary)
    }

    /// UTF-8 first, then ISO-8859-1. Only a file we cut ourselves may lose trailing bytes
    /// (the cut can land mid-character); a complete file that is not valid UTF-8 is Latin-1.
    static func decode(_ bytes: Data, truncated: Bool) -> String {
        var slice = bytes
        for _ in 0...(truncated ? 3 : 0) {
            if let s = String(data: slice, encoding: .utf8) { return s }
            if slice.isEmpty { break }
            slice = slice.dropLast()
        }
        return String(data: bytes, encoding: .isoLatin1) ?? ""
    }
}
