import Foundation

/// Chooses the renderer for a format and applies the per-format on/off switches.
public enum RendererFactory {
    public static func renderer(for format: Format, settings: FormatSettings = .shared) -> Renderer {
        switch format {
        case .markdown:
            return MarkdownRenderer(options: settings.markdownOptions, codeOptions: settings.codeOptions)
        case .code:
            return CodeRenderer(options: settings.codeOptions)
        case .folder:
            let options = settings.folderOptions
            return FolderRenderer(maxDepth: options.effectiveDepth, showHidden: options.showHidden)
        case .csv:
            return CSVRenderer()
        }
    }

    /// Returns the preview HTML, or nil when the content type is unsupported
    /// or the user has switched that format off (so Finder falls back to its own preview).
    public static func html(for url: URL, uti: String, settings: FormatSettings) throws -> String? {
        guard let format = Format.format(forUTI: uti), settings.isEnabled(format) else { return nil }
        return try renderer(for: format, settings: settings).render(url: url)
    }
}
