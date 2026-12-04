import Foundation

/// Per-format on/off switches and appearance options, shared between the app and
/// the extension through an App Group UserDefaults suite. Everything has a default,
/// and out-of-range stored values are clamped when read.
public final class FormatSettings {
    public static let appGroupID = "group.dev.unfurl.shared"

    /// Shared instance backed by the App Group suite (falls back to standard defaults
    /// if the suite is unavailable, e.g. in unsigned debug builds).
    public static let shared = FormatSettings(
        defaults: UserDefaults(suiteName: appGroupID) ?? .standard
    )

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    // MARK: On/off per format

    private func key(_ format: Format) -> String { "enabled.\(format.rawValue)" }

    public func isEnabled(_ format: Format) -> Bool {
        defaults.object(forKey: key(format)) as? Bool ?? true
    }

    public func setEnabled(_ format: Format, _ on: Bool) {
        defaults.set(on, forKey: key(format))
    }

    // MARK: Appearance options

    private func bool(_ key: String, _ fallback: Bool) -> Bool {
        defaults.object(forKey: key) as? Bool ?? fallback
    }

    private func number(_ key: String, _ fallback: Double, _ range: ClosedRange<Double>) -> Double {
        let value = defaults.object(forKey: key) as? Double ?? fallback
        return min(max(value, range.lowerBound), range.upperBound)
    }

    public var codeOptions: CodeOptions {
        get {
            CodeOptions(fontSize: number("code.fontSize", 13, 9...32),
                        lineNumbers: bool("code.lineNumbers", true),
                        wrapLines: bool("code.wrapLines", false))
        }
        set {
            defaults.set(newValue.fontSize, forKey: "code.fontSize")
            defaults.set(newValue.lineNumbers, forKey: "code.lineNumbers")
            defaults.set(newValue.wrapLines, forKey: "code.wrapLines")
        }
    }

    public var markdownOptions: MarkdownOptions {
        get {
            MarkdownOptions(
                defaultView: defaults.string(forKey: "markdown.defaultView")
                    .flatMap(MarkdownDefaultView.init(rawValue:)) ?? .rendered,
                showContents: bool("markdown.showContents", true),
                zoomPercent: Int(number("markdown.zoomPercent", 100, 50...200)),
                wrapCodeBlocks: bool("markdown.wrapCodeBlocks", false))
        }
        set {
            defaults.set(newValue.defaultView.rawValue, forKey: "markdown.defaultView")
            defaults.set(newValue.showContents, forKey: "markdown.showContents")
            defaults.set(Double(newValue.zoomPercent), forKey: "markdown.zoomPercent")
            defaults.set(newValue.wrapCodeBlocks, forKey: "markdown.wrapCodeBlocks")
        }
    }

    public var folderOptions: FolderOptions {
        get {
            FolderOptions(scanSubfolders: bool("folder.scanSubfolders", true),
                          maxDepth: Int(number("folder.maxDepth", 3, 1...6)),
                          showHidden: bool("folder.showHidden", true))
        }
        set {
            defaults.set(newValue.scanSubfolders, forKey: "folder.scanSubfolders")
            defaults.set(Double(newValue.maxDepth), forKey: "folder.maxDepth")
            defaults.set(newValue.showHidden, forKey: "folder.showHidden")
        }
    }
}
