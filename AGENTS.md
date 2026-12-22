# AGENTS.md

Guidance for AI coding agents working in this repository.

## Project

Unfurl: A quicklook plugin to do everything for you.

Licence: GNU GPL v3.0 (see `LICENSE`).

## Layout

- `docs/`
- `scripts/`
- `site/`
- `Unfurl/`
- `UnfurlCore/`
- `UnfurlPreview/`
- `LICENSE`
- `project.yml`
- `README.md`

## Build and run

- macOS app: generate the Xcode project with `xcodegen generate --spec project.yml`, then open it in Xcode and run (Cmd+R).

## Conventions

- Keep changes small and focused, and match the existing style and file structure.
- Do not reformat or rewrite files you are not changing.
- Do not delete or overwrite existing files, the README or the licence unless asked to.
- Do not commit build output, `.DS_Store` files or secrets.
