import Foundation

/// Text appearance shared by the source-code view and the Markdown source view.
public struct CodeOptions: Equatable {
    public var fontSize: Double
    public var lineNumbers: Bool
    public var wrapLines: Bool

    public init(fontSize: Double = 13, lineNumbers: Bool = true, wrapLines: Bool = false) {
        self.fontSize = fontSize
        self.lineNumbers = lineNumbers
        self.wrapLines = wrapLines
    }
}

public enum MarkdownDefaultView: String, CaseIterable {
    case rendered, source

    public var displayName: String {
        switch self {
        case .rendered: return "Rendered"
        case .source: return "Source"
        }
    }
}

public struct MarkdownOptions: Equatable {
    public var defaultView: MarkdownDefaultView
    public var showContents: Bool
    public var zoomPercent: Int
    public var wrapCodeBlocks: Bool

    public init(defaultView: MarkdownDefaultView = .rendered,
                showContents: Bool = true,
                zoomPercent: Int = 100,
                wrapCodeBlocks: Bool = false) {
        self.defaultView = defaultView
        self.showContents = showContents
        self.zoomPercent = zoomPercent
        self.wrapCodeBlocks = wrapCodeBlocks
    }
}

public struct FolderOptions: Equatable {
    public var scanSubfolders: Bool
    public var maxDepth: Int
    public var showHidden: Bool

    public init(scanSubfolders: Bool = true, maxDepth: Int = 3, showHidden: Bool = true) {
        self.scanSubfolders = scanSubfolders
        self.maxDepth = maxDepth
        self.showHidden = showHidden
    }

    /// Levels the folder renderer should show: 1 means the top level only.
    public var effectiveDepth: Int { scanSubfolders ? max(1, maxDepth) : 1 }
}
