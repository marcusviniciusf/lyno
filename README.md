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
- **Keyboard-first.** Global shortcuts (⌃⌥E open, ⌃⌥R rewrite, ⌃⌥P pause) with a recorder in Settings; Return, Esc and arrows work inside the card.
- **Pause and per-app control.** Pause for an hour or until tomorrow, disable the app in front, and switch apps on or off individually.
- **LanguageTool (optional).** Extra deterministic rules, local or self-hosted, working alongside any engine.
- **Clarity suggestions (optional).** Off by default; when enabled, the AI marks sentences that could read more clearly.
- **Onboarding and launch at login.** A three-step first run, plus a launch-at-login toggle and an opt-in update check (off by default, version only).
- **Bilingual interface.** The app's interface is in Portuguese or English.

## Engines

Choose an engine in **Settings → Engine** (Motor). Local spelling and rules always run, whatever you choose.

| Engine | Where text goes | Notes |
|---|---|---|
| **Apple Intelligence** | Stays on this Mac | macOS 26 or later, with Apple Intelligence on. Long fields are reviewed in chunks. Fastest in our tests. |
| **OpenCode** | The provider you set up in [OpenCode](https://opencode.ai) | Uses the model chosen in Settings. |
| **OpenAI-compatible API** | The server you set | Presets for OpenAI, Anthropic, Google Gemini, Mistral, DeepSeek, OpenRouter, Groq, Ollama and LM Studio, or a custom URL. Keys live in the macOS Keychain. |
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
- The update check is off by default and never sends text: it asks GitHub only for the latest release tag.

## Getting started

**Requirements:** macOS 14 or later. Apple Intelligence needs macOS 26 on a Mac that supports it.

### Install from Releases

1. Download the `.dmg` from [Releases](https://github.com/marcusviniciusf/entrelinha/releases) and drag Entrelinha to Applications.
2. The app is **not notarized** (there is no paid Apple Developer account). The first open is blocked: go to System Settings → Privacy & Security, find the Entrelinha notice, and click **Open Anyway**. On macOS 15 and later, Control-click → Open no longer bypasses this.
3. Terminal alternative: `xattr -dr com.apple.quarantine /Applications/Entrelinha.app`.
4. Grant Accessibility: System Settings → Privacy & Security → Accessibility → turn on **Entrelinha**.
5. Pick your apps and engine in Entrelinha → Settings.

Each release publishes SHA-256 checksums. The code is open, so you can build and inspect it yourself instead of trusting the binary.

### Build from source

```sh
git clone https://github.com/marcusviniciusf/entrelinha.git
cd entrelinha
./scripts/make-signing-identity.sh   # self-signed identity; keeps Accessibility across rebuilds
./scripts/bundle.sh release
open work/Entrelinha.app
```

Without the self-signed identity, `bundle.sh` falls back to ad hoc signing, and macOS may keep the old Accessibility entry after a rebuild: remove it, add the app again, and restart Entrelinha. The Keychain may also ask again for a saved API key.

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

CI runs a release build with warnings as errors, the tests, and a bundle signature check on `macos-26`, on every push to `main` and every pull request. Releases are built by the tag workflow and published as drafts.

## Documentation

- [Roadmap](docs/ROADMAP.md): architecture, phases, and known issues.
- [Product requirements](PRD.md): scope and interaction rules (Portuguese original: [PRD.pt-BR.md](PRD.pt-BR.md)).
- [Design](DESIGN.md): visual direction (Portuguese original: [DESIGN.pt-BR.md](DESIGN.pt-BR.md)).
- [Status](docs/STATUS.md): the latest verified state.
- [Backlog](docs/BACKLOG.md): open items inherited from the personal backlog.
- [Compatibility](docs/COMPATIBILITY.md): per-app verification status.
- [Contributing](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
