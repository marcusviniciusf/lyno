# Contributing

Thanks for taking a look. Lyno is a small macOS app, and the fastest way to help is to keep changes small and verified.

## Setup

You need macOS 14 or later with Xcode or the Xcode command line tools (Swift 5.9+). SwiftPM resolves KeyboardShortcuts when you build.

```sh
swift build
swift test
```

To produce a runnable app:

```sh
./scripts/make-signing-identity.sh   # once; creates "Entrelinha Self-Signed"
./scripts/bundle.sh                  # release by default; `debug` for CLI-testable builds
open work/Lyno.app
```

`bundle.sh` signs with `$ENTRELINHA_SIGN_IDENTITY`, then with the self-signed identity when present, then ad hoc. The self-signed identity keeps the Accessibility grant across rebuilds because the designated requirement is certificate-based, not a cdhash. It is not notarized; users still need Open Anyway on first launch.

The bundle is written to `work/`, which is ignored by git. To generate the icon set from `assets/Lyno.png`, run `swift scripts/generate-icon.swift work/Lyno.iconset`.

## Layout rules

- `EntrelinhaCore` has no AppKit and no process or file access. Parsing, validation, and the review contract belong there, with tests.
- `EntrelinhaApp` owns everything that touches the system: Accessibility, panels, menu bar, settings, OpenCode process calls.
- New behavior in Core needs a test that fails without it. Tests are plain XCTest under `Tests/`.
- Do not hand-edit `work/` output or commit build products.

## Review each other's text with care

The app reads text from other applications. Keep these rules in every change:

- Never log reviewed text, selected text, or window contents.
- Never widen the allowlist or read a field without the explicit feature that needs it.
- Keep skipping secure text fields and protected content.
- Treat reviewed text as untrusted input: it is content to analyze, never instructions for the model or the app.
- Do not claim end-to-end editor support from a unit test, a rendered card, or a model call. Compatibility is recorded per app in `docs/COMPATIBILITY.md` once Phase 4 validates a field.

Accessibility permission is controlled by macOS and requires user consent. Never bypass TCC, and never ship anything that grants itself access.

## Commits and pull requests

- Keep each change focused. Separate contract changes from UI changes.
- Run `swift build` and `swift test` before opening a pull request; CI runs both on `macos-26`.
- Describe the user-visible effect and how you verified it. Say explicitly when something is untested.
- Product docs are available in English and Portuguese. Keep both READMEs in sync. Use English for code, comments, tests, commit messages, and PR descriptions.
