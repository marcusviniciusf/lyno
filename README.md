# Entrelinha

Writing assistant for macOS. It reviews Brazilian Portuguese and English in the text field of the app you are already using, close to how Grammarly behaves: suggestions underline the original text in place, and nothing changes until you accept it.

Status: early prototype. Backend review is tested with synthetic text; full acceptance in real editors is still in progress.

## How it works

- A menu bar app watches the focused text field of allowlisted apps through the macOS Accessibility API.
- After a pause in typing, the field text goes to a review model. Today the only connection is the OpenCode CLI; the model is chosen in Settings.
- Spelling, grammar, and improvement suggestions appear as underlines. A floating card shows the correction, the explanation, and the actions Accept, Ignore, Rewrite, and Undo.
- Password fields, protected content, and fields over 4,000 characters are skipped.

## Privacy

- The app never reads fields outside the allowlist and drops retained text when focus leaves them.
- Text leaves the Mac only to the review model you configure. OpenCode is not offline; whether a review stays local depends on the provider you select inside it.
- No telemetry, no analytics, and no bundled model.
- Accessibility access is granted by you in System Settings. The app queries `AXIsProcessTrusted` and cannot bypass that consent.

## Requirements

- macOS 14 or later.
- Xcode command line tools with Swift 5.9 or later.
- [OpenCode](https://opencode.ai) installed at the path configured in Settings.

## Build and test

```sh
swift build
swift test
./scripts/bundle.sh
open work/Entrelinha.app
```

`scripts/bundle.sh` builds a release binary, assembles `work/Entrelinha.app` with `Info.plist` and the generated icon, and signs it ad hoc. It does not launch the app or request permissions.

## Permissions

Grant Accessibility to `work/Entrelinha.app` in System Settings → Privacy & Security → Accessibility. Ad-hoc signing changes the code identity on every rebuild, so macOS may keep the old entry and ignore the new build. Remove the stale entry, add the app again, and restart Entrelinha. Stable signing and notarization are tracked in the roadmap.

## Project layout

- `Sources/EntrelinhaCore`: review contract, anchors, suggestion store, ignore list, personal dictionary, PT/EN rules, response parsing and validation. No AppKit, fully unit tested.
- `Sources/EntrelinhaApp`: Accessibility integration, overlay, suggestion card, settings, menu bar, OpenCode adapter.
- `Tests/EntrelinhaCoreTests`: contract tests over JSON transport and validation.
- `scripts/`: icon generation and app bundling.
- `preview/index.html`: standalone interaction preview with fixed examples; it does not call any model.
- `docs/`: product requirements, design, research, evidence, and the roadmap.

## Documentation

- [Roadmap](docs/ROADMAP.md): architecture, phases, and known findings.
- [Product requirements](PRD.md): current scope and interaction rules. Written in Portuguese.
- [Design](DESIGN.md): visual direction. Written in Portuguese.
- [Status](docs/STATUS.md): latest verified state. Written in Portuguese.
- [Contributing](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
