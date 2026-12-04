# Unfurl: design

Date: 2026-12-03. Status: approved by the user (short design, project-sized).

## Intent and why
A free, open-source macOS Quick Look app in the spirit of Unfold: press Space in Finder and get a good preview of Markdown, source code, folders, CSV/TSV and more. The user wants a FOSS clone, not a 1:1 copy, built on existing open-source projects (PeekX, QLMarkdown, SourceCodeSyntaxHighlight, quicklook-csv) where that makes sense.

## Goals
- Native macOS app plus a Quick Look Preview Extension, in Swift.
- First pass renderers: Markdown (GFM), source code (syntax highlighting), folders, CSV/TSV.
- A settings screen with a per-format on/off switch.
- An original landing page under its own name and design.
- Project generated with XcodeGen so it can be opened and built in Xcode on the user's Mac.

## Non-goals
- No reverse engineering of Unfold, and no copying of its binary, site text, icon, screenshots or branding.
- First pass does not include archives, EPUB, 3D models, subtitles or torrents (later pass).
- No App Store submission work.

## Anti-goals
- Anything that reads as a copy of Unfold's product or branding.
- Code whose licence conflicts with the project's licence.

## Constraints
- The authoring environment cannot compile or run Swift, so the code is untested until built in Xcode on macOS.
- Target: macOS 14+.
- Licence: GPL-3.0 (QLMarkdown and Highlight dependencies are GPL-compatible only under GPL; MIT and Apache code can be included).
- The SourceCodeSyntaxHighlight licence was not confirmed; check it before reusing any of its code. Prefer using the Highlight engine as a dependency.
- quicklook-csv (Apache-2.0, Objective-C, legacy plugin format) will not load on current macOS, so CSV/TSV is rewritten in SwiftUI.

## Approaches considered
1. PeekX-style skeleton plus cmark-gfm and Highlight as dependencies (chosen, user-approved recommendation). Cleanest; small amount of own code.
2. Fork QLMarkdown and Syntax Highlight and merge them. Fastest feature coverage, but two large, differently structured codebases.
3. Write everything from scratch. Cleanest licence story, most work, little gained.

## Design
- Layout: `Unfurl` app target (settings UI), `UnfurlPreview` Quick Look Preview Extension target, `UnfurlCore` shared Swift package for renderers.
- Renderers in `UnfurlCore`: `MarkdownRenderer` (cmark-gfm to HTML shown in a web view), `CodeRenderer` (Highlight), `FolderRenderer` (directory listing), `CSVRenderer` (SwiftUI table, delimiter sniffing).
- A `FormatRegistry` maps file types (UTIs) to renderers and reads per-format enabled state from a shared App Group `UserDefaults`; the extension and the settings screen both use it.
- Project file generated from `project.yml` (XcodeGen).
- Landing page: static HTML/CSS in `site/`, original name and design.

## Decisions made by the assistant (not yet confirmed by the user)
- Working name "Unfurl".
- Dependencies via Swift Package Manager where available, otherwise vendored.
- Web view for Markdown preview rather than native text rendering.

## Left to the builder
- Exact UTI list per format, App Group identifier and bundle IDs, icon, and landing page visual design.
