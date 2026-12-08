# Unfurl

<!-- badges:begin -->
![Top language](https://img.shields.io/github/languages/top/TheShadowNinjaGMD/Unfurl)
[![Stars](https://img.shields.io/github/stars/TheShadowNinjaGMD/Unfurl?style=flat)](https://github.com/TheShadowNinjaGMD/Unfurl/stargazers)
<!-- badges:end -->

A free, open-source macOS Quick Look extension: press Space in Finder to preview Markdown, source code, folders and CSV/TSV.

Unfurl is an original project. It is inspired by the idea of a "many formats in Quick Look" app, but shares no code, text, icon or assets with any commercial app.

Status: first pass in progress. The code has not yet been built or tested on a Mac.

## Settings

The `Unfurl` app is a settings window with a sidebar. Formats switches each format on or off. Text & Code sets font size, line numbers and line wrapping. Markdown sets the default view (rendered or source), the contents list, zoom and code-block wrapping. Folders sets subfolders, depth and hidden items. The Text & Code and Markdown panes show a live preview made by the same code Quick Look uses. Settings are shared with the extension through an App Group.

## Build

Requires macOS 14+ and Xcode 15+.

```sh
cd UnfurlCore && swift test      # run the renderer tests
cd .. && brew install xcodegen
xcodegen                         # generates Unfurl.xcodeproj from project.yml
open Unfurl.xcodeproj
```

In Xcode, set your own Development Team on both targets (Signing & Capabilities); the shared App Group `group.dev.unfurl.shared` needs a signed build, so change the bundle ID prefix and group ID in `project.yml` and `FormatSettings.swift` if they clash with your account.

Build and run the `Unfurl` scheme once, then enable the extension in System Settings > General > Login Items & Extensions > Quick Look.

## Licence

GPL-3.0 (see `LICENSE`).

## Landing page

`site/index.html` is a single self-contained file (inline CSS, embedded SVG favicon, SEO tags). Publish it to GitHub Pages with `scripts/publish-site.sh` after adding a GitHub remote.

## Dependencies and their licences

- swift-cmark (cmark-gfm), BSD-2-Clause: Markdown rendering
- highlight.js 11.12.0, BSD-3-Clause, vendored in `UnfurlCore/Sources/UnfurlCore/Resources/`: syntax highlighting

<!-- more-projects:begin -->
## Check Out My Other Projects

| Project | Type |
|---|---|
| [SwiftNote](https://github.com/TheShadowNinjaGMD/SwiftNote) | macOS app |
| [Timely.app](https://github.com/TheShadowNinjaGMD/Timely.app) | Web app |
| [cobra-chess](https://github.com/TheShadowNinjaGMD/cobra-chess) | Chess tool |
| [Focus-Shade](https://github.com/TheShadowNinjaGMD/Focus-Shade) | macOS app |
| [remindersmenubar](https://github.com/TheShadowNinjaGMD/remindersmenubar) | macOS app |
| [All projects](https://theshadowninjagmd.github.io/) | Portfolio |
<!-- more-projects:end -->
