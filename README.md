# Entrelinha

A writing assistant for macOS that checks **Brazilian Portuguese and English** right inside the app you are typing in. Mistakes get underlined in place, a small card shows the fix, and nothing in your text changes until you accept it.

> **Status:** early prototype. Tried in TextEdit, Chrome, and Slack. No signed release yet, so you build it from source.

<p align="center">
  <img src="docs/evidence/card-correction.png" alt="Correction card: teh to the, with Accept, Ignore and Fix all" width="420">
  <img src="docs/evidence/card-selection-fix.png" alt="Selection card fixing a whole phrase: wong text by default to wrong text by default" width="420">
</p>

## Features

- **Fixes in place.** Spelling and grammar issues are underlined in the field you are typing in. Accept one fix, ignore it, or fix them all at once. Undo is one click away.
- **Selection fixes.** Select a phrase to fix everything in it at once, or rewrite just that part.
- **Rewrites.** Get three alternatives (clear, concise, professional) for the whole text or a selection.
- **Local first.** macOS spelling and Entrelinha's own PT/EN rules run on your Mac first, so suggestions appear in milliseconds. The AI engine then confirms or improves them.
- **Your dictionary and ignore list.** Add words you use, or silence a suggestion for good.
- **Bilingual interface.** The app's interface is in Portuguese or English.

## Engines

Choose an engine in **Settings → Engine** (Motor). Local spelling and rules always run, whatever you choose.

| Engine | Where text goes | Notes |
|---|---|---|
| **Apple Intelligence** | Stays on this Mac | macOS 26 or later, with Apple Intelligence on. Fields up to 2,500 characters. Fastest in our tests. |
| **OpenCode** | The provider you set up in [OpenCode](https://opencode.ai) | Uses the model chosen in Settings. |
| **OpenAI-compatible API** | The server you set | Presets for OpenAI, OpenRouter, Groq, Ollama, and LM Studio, or a custom URL. Keys live in the macOS Keychain. |
| **Local only** | Stays on this Mac | Spelling and rules only, no AI. |

<img src="docs/evidence/settings-engine-choice.png" alt="Settings, Engine page" width="560">

On 2026-12-08 we timed 48 review calls on short synthetic texts. Apple Intelligence took a median of **0.7 s** to check text and **1.6 s** to rewrite it. OpenCode took **3.2 s** and **2.7 s**.

## Privacy

- Entrelinha reads text only from apps you turn on in Settings. It forgets the text when you leave those apps.
- It never reads password fields or protected content. Fields over 4,000 characters are skipped.
- Text leaves your Mac only through the engine you choose. "Apple Intelligence" and "Local only" keep everything on the device.
- There is no telemetry or analytics. Diagnostic logs record sizes and states, never your text.
- API keys are stored only in the macOS Keychain. Remote servers must use HTTPS; plain HTTP is allowed only for `localhost`. Redirects are refused, so a key is never sent to another host.
- You grant Accessibility access yourself in System Settings. The app cannot get around that.

## Getting started

**Requirements:** macOS 14 or later, and Xcode command line tools with Swift 5.9 or later. Apple Intelligence also needs macOS 26 or later.

```sh
git clone https://github.com/marcusviniciusf/entrelinha.git
cd entrelinha
./scripts/bundle.sh          # builds and signs work/Entrelinha.app (ad hoc)
open work/Entrelinha.app
```

Then grant access:

1. Open System Settings → Privacy & Security → Accessibility.
2. Turn on **Entrelinha**.
3. Pick your apps in Entrelinha's Settings → Apps.

> **After a rebuild:** ad-hoc signing changes the app's identity, so macOS may keep the old entry and ignore the new build. Remove the old entry, add the app again, and restart Entrelinha. The Keychain may also ask again for permission to read a saved key.

## Development

```sh
swift build
swift test
```

| Path | What it holds |
|---|---|
| `Sources/EntrelinhaCore` | The review contract, text anchors, local rules, word diff, prompts, engine choice, dictionary, and ignore list. It has no AppKit and is covered by unit tests. |
| `Sources/EntrelinhaApp` | The Accessibility integration, underlines, card, settings, menu bar, and the three engine clients. |
| `Tests/EntrelinhaCoreTests` | Unit tests for the core. |
| `scripts/` | Icon generation and app bundling. |
| `preview/` | A standalone HTML preview of the interface with fixed examples. It calls no model. |
| `docs/` | Roadmap, design, research, plans, and screenshots. |

CI runs `swift build` and `swift test` on every push to `main` and on every pull request.

## Documentation

- [Roadmap](docs/ROADMAP.md): architecture, phases, and known issues.
- [Product requirements](PRD.md): scope and interaction rules, in Portuguese.
- [Design](DESIGN.md): visual direction, in Portuguese.
- [Status](docs/STATUS.md): the latest verified state, in Portuguese.
- [Contributing](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
