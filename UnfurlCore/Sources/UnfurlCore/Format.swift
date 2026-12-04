import Foundation
import UniformTypeIdentifiers

/// The preview formats Unfurl supports in its first pass.
public enum Format: String, CaseIterable {
    case markdown, code, folder, csv

    public var displayName: String {
        switch self {
        case .markdown: return "Markdown"
        case .code: return "Source code"
        case .folder: return "Folders"
        case .csv: return "CSV and TSV"
        }
    }

    /// Maps a content-type identifier (UTI) to a format, or nil if unsupported.
    public static func format(forUTI uti: String) -> Format? {
        switch uti {
        case "net.daringfireball.markdown", "public.markdown":
            return .markdown
        case "public.comma-separated-values-text", "public.tab-separated-values-text":
            return .csv
        case "public.folder":
            return .folder
        case "public.source-code", "public.json", "public.yaml":
            return .code
        default:
            if let type = UTType(uti), type.conforms(to: .sourceCode) {
                return .code
            }
            return nil
        }
    }
}
