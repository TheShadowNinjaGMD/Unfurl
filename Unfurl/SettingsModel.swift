import SwiftUI
import UnfurlCore

/// Observable wrapper around `FormatSettings.shared`. Every change is written straight
/// to the shared App Group store, which the Quick Look extension reads on each preview.
final class SettingsModel: ObservableObject {
    private let store = FormatSettings.shared

    @Published var enabled: [Format: Bool]
    @Published var code: CodeOptions { didSet { store.codeOptions = code } }
    @Published var markdown: MarkdownOptions { didSet { store.markdownOptions = markdown } }
    @Published var folder: FolderOptions { didSet { store.folderOptions = folder } }

    init() {
        let store = FormatSettings.shared
        enabled = Dictionary(uniqueKeysWithValues: Format.allCases.map { ($0, store.isEnabled($0)) })
        code = store.codeOptions
        markdown = store.markdownOptions
        folder = store.folderOptions
    }

    func binding(for format: Format) -> Binding<Bool> {
        Binding(
            get: { self.enabled[format] ?? true },
            set: { newValue in
                self.enabled[format] = newValue
                self.store.setEnabled(format, newValue)
            }
        )
    }
}
