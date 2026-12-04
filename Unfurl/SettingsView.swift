import SwiftUI
import UnfurlCore

private enum Pane: String, CaseIterable, Identifiable {
    case formats, text, markdown, folders, about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .formats: return "Formats"
        case .text: return "Text & Code"
        case .markdown: return "Markdown"
        case .folders: return "Folders"
        case .about: return "About"
        }
    }

    var symbol: String {
        switch self {
        case .formats: return "switch.2"
        case .text: return "textformat"
        case .markdown: return "doc.richtext"
        case .folders: return "folder"
        case .about: return "info.circle"
        }
    }
}

/// Sidebar of panes. Each pane edits the shared settings; panes with an appearance
/// preview render it with the same code the Quick Look extension uses.
struct SettingsView: View {
    @StateObject private var model = SettingsModel()
    @State private var selection: Pane? = .formats

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $selection) { pane in
                Label(pane.title, systemImage: pane.symbol).tag(pane)
            }
            .navigationSplitViewColumnWidth(min: 150, ideal: 170, max: 220)
        } detail: {
            switch selection ?? .formats {
            case .formats: FormatsPane(model: model)
            case .text: TextPane(model: model)
            case .markdown: MarkdownPane(model: model)
            case .folders: FoldersPane(model: model)
            case .about: AboutPane()
            }
        }
        .frame(minWidth: 720, minHeight: 480)
    }
}

// MARK: Panes

private struct FormatsPane: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        Form {
            Section("Preview formats") {
                ForEach(Format.allCases, id: \.self) { format in
                    Toggle(format.displayName, isOn: model.binding(for: format))
                }
                Text("Turning a format off makes Finder use its normal preview for those files.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Setup") {
                Text("Enable Unfurl under Login Items & Extensions, then Quick Look. If another Quick Look extension handles the same file types (Markdown in particular), turn the other one off so the two do not clash.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button("Open Extension Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Formats")
    }
}

private struct TextPane: View {
    @ObservedObject var model: SettingsModel

    private let sample = """
    // Unfurl sample: change a setting and watch this update.
    struct Greeting {
        let name: String

        func message() -> String {
            "Hello, \\(name)! This line is long on purpose, so you can see what wrapping does to it."
        }
    }
    """

    var body: some View {
        VStack(spacing: 0) {
            PreviewWebView(html: CodeRenderer(options: model.code)
                .renderSample(sample, name: "Sample.swift", language: "swift"))
                .frame(minHeight: 200)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(.quaternary))
                .padding([.horizontal, .top], 20)

            Form {
                Section {
                    LabeledContent("Size") {
                        HStack {
                            Slider(value: $model.code.fontSize, in: 10...24, step: 1)
                            Text("\(Int(model.code.fontSize)) pt")
                                .monospacedDigit()
                                .frame(width: 48, alignment: .trailing)
                        }
                    }
                    Toggle("Line numbers", isOn: $model.code.lineNumbers)
                    Toggle("Wrap long lines", isOn: $model.code.wrapLines)
                } footer: {
                    Text("Applies to source code and to the Markdown source view.")
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle("Text & Code")
    }
}

private struct MarkdownPane: View {
    @ObservedObject var model: SettingsModel

    private let sample = """
    # Sample document

    ## Highlights

    - Tables, strikethrough and task lists
    - [x] A finished item
    - [ ] An open item

    ## Code

    ```swift
    let greeting = "Hello, Unfurl"
    ```

    ### Details

    Plain paragraph text, so you can judge the zoom setting.
    """

    var body: some View {
        VStack(spacing: 0) {
            PreviewWebView(html: MarkdownRenderer(options: model.markdown, codeOptions: model.code)
                .renderSample(sample, name: "Sample.md"))
                .frame(minHeight: 220)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(.quaternary))
                .padding([.horizontal, .top], 20)

            Form {
                Section {
                    Picker("Default view", selection: $model.markdown.defaultView) {
                        ForEach(MarkdownDefaultView.allCases, id: \.self) { view in
                            Text(view.displayName).tag(view)
                        }
                    }
                    .pickerStyle(.segmented)
                    Toggle("Show contents list", isOn: $model.markdown.showContents)
                    Toggle("Wrap long lines in code blocks", isOn: $model.markdown.wrapCodeBlocks)
                    LabeledContent("Zoom") {
                        HStack {
                            Slider(value: zoomBinding, in: 70...150, step: 10)
                            Text("\(model.markdown.zoomPercent)%")
                                .monospacedDigit()
                                .frame(width: 48, alignment: .trailing)
                        }
                    }
                } footer: {
                    Text("The source view uses the text settings in Text & Code.")
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle("Markdown")
    }

    private var zoomBinding: Binding<Double> {
        Binding(
            get: { Double(model.markdown.zoomPercent) },
            set: { model.markdown.zoomPercent = Int($0) }
        )
    }
}

private struct FoldersPane: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        Form {
            Section("Contents") {
                Toggle("Show subfolders", isOn: $model.folder.scanSubfolders)
                Stepper("Levels deep: \(model.folder.maxDepth)", value: $model.folder.maxDepth, in: 1...6)
                    .disabled(!model.folder.scanSubfolders)
                Toggle("Show hidden items", isOn: $model.folder.showHidden)
                Text("Large folders are cut off after 2,000 items.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Folders")
    }
}

private struct AboutPane: View {
    var body: some View {
        Form {
            Section {
                LabeledContent("Unfurl", value: "Free, open-source Quick Look previews")
                LabeledContent("Licence", value: "GPL-3.0")
                Link("View on GitHub", destination: URL(string: "https://github.com/TheShadowNinjaGMD/Unfurl")!)
            }
            Section("Built with") {
                Text("swift-cmark (BSD-2-Clause) for Markdown, and highlight.js (BSD-3-Clause) for syntax highlighting.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("About")
    }
}
