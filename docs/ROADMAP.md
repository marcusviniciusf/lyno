# Entrelinha — Grammarly-like open source roadmap

Date: 2026-11-30 · Source: full code review of `spikes/macos-accessibility/` at commit `c65611b`.

## Decisions

- License: **MIT**.
- No LanguageTool, no Harper. Engines: native macOS `NSSpellChecker` (spelling) + a small hand-written PT/EN rule set in Core (common grammar errors) + LLM (grammar, style, rewrites).
- LLM access: Apple Foundation Models (on-device), OpenCode (current), and one OpenAI-compatible adapter (covers Ollama, LM Studio, llama.cpp server, OpenRouter, direct API keys). No model is bundled.
- Name and bundle id are final: Entrelinha, `dev.entrelinha.app`.
- Default LLM engine: Apple Foundation Models when `availability == .available` (free, on-device, no setup). Otherwise no LLM (spelling + rules only) until the user picks Ollama, OpenCode, or an API key. Never switch to a remote engine automatically. Gate: it becomes the shipped default only after passing the Phase 5 corpus; the naive-prompt test below did not.
- Fallback when Apple Intelligence is unavailable: keep reviewing with spelling + rules only, no prompt and no setting. The only automatic switch is back to Apple Foundation Models when `availability` becomes `.available` (stays on device). The "AI review is off" card offers "Use Ollama" (shown only when a local Ollama answers) and "Choose another engine…"; the user's pick is saved as the fallback and the header shows where text goes. A remote engine is used only after an explicit choice. A configurable fallback list is deferred until someone asks for it.

## Reference apps: Hex and Handy

Both are open source macOS dictation apps with the same shape as Entrelinha: Accessibility permission, text pasted into the focused app, local-first models.

| | Hex (`anomalyco/hex`, Rust; legacy Swift `kitlangton/Hex` archived) | Handy (`cjpais/Handy`, Rust/Tauri) |
|---|---|---|
| Core model | Speech model downloaded on first run, then fully local; user can add own GGUF | Whisper or Parakeet, downloaded in-app; manual install documented for proxies |
| LLM step | Optional "OpenCode rewrite" in a per-app/site processing pipeline | Optional post-processing; providers list: OpenAI, Z.AI, OpenRouter, Anthropic, Groq, Cerebras, Bedrock, **Apple Intelligence** (Apple silicon), **custom** (default `http://localhost:11434/v1`, Ollama) |
| LLM wire format | OpenCode | One client speaking OpenAI Chat Completions and Anthropic Messages, JSON schema output |
| Extensibility | Own scripts per app/site; local authenticated API + TS SDK | `hooks/transcription` executable: text on stdin, stdout pasted, 30 s timeout falls back to original |
| Paste | Paste into focused app; re-paste last result hotkey | Clipboard paste with fixed restore delay; known bug #502 (old clipboard pasted under load), "Reliable Paste (Beta)" waits for clipboard read notifications |

Takeaways for Entrelinha:

1. Pattern to copy: the deterministic local core always works; the LLM is an optional, swappable step with a provider list and a `custom` OpenAI-compatible entry pre-filled for Ollama.
2. Apple Foundation Models gives a free, on-device, zero-download LLM for a Swift app (Handy reaches it through a Swift bridge). Tested on this Mac (2026-11-30):
   - `availability: available`, `supportsLocale` true for `pt_BR` and `en_US`.
   - Latency: 3,672 ms cold, 822 ms warm, with `@Generable` structured output.
   - Quality with a naive prompt is weak: EN `I has finished … discuss about` → 0 issues; PT `A gente terminamos … agente conversa` → only `A gente -> Nós` (a style change, missed `terminamos` and `agente`). Needs prompt work and the eval corpus before it can be a default.
3. Paste fallback: Handy hit the exact race in F10. Prefer `AXSelectedText`; when pasting, restore the clipboard only after the target read it, never on a fixed timer.
4. Per-app pipelines (Hex) map to per-app enable/blocklist and per-app engine choice.
5. A stdin/stdout hook (Handy) is a cheap extension point: user scripts can post-filter suggestions without forking.
- This file is the planning source for the items below; `tasks/entrelinha/tasks.json` keeps the historical ENT backlog.

## Findings from the review

Verified by running code:

| # | Finding | Evidence |
|---|---|---|
| F1 | `ReviewResponse.validated` drops any issue whose `original` appears more than once (`ReviewCore.swift:19-21`). Short repeated errors vanish. | `"has"` in `"I has a dog and I has a cat."` → 0 kept; `"fui no"` in `"Eu fui no mercado. Eu fui no banco."` → 0 kept |
| F2 | `NSSpellChecker` catches spelling fast but almost no grammar. | EN 29 ms: `teh`, `tomorow`; PT 2 ms: `versao`. Missed `I has`, `A gente terminamos`. |
| F3 | Build typechecks with one warning: `activateIgnoringOtherApps` has no effect on macOS 14+ (`NativeReview.swift:467`). | `swiftc -typecheck` |

From reading the code (not run):

| # | Finding | Location |
|---|---|---|
| F4 | Ignored suggestions reset on every keystroke: `invalidate()` clears `ignored`. | `NativeReview.swift:98` |
| F5 | Accepting one suggestion discards all others and re-sends the whole text to the LLM (~7 s). | `NativeReview.swift:476`, `:497` |
| F6 | While idle, `poll` recreates every underline `NSPanel` every 0.5 s and issues up to 160 AX calls per issue. | `NativeReview.swift:138`, `:195-224` |
| F7 | Underline panels are clickable and sit over the text; clicks meant to place the caret can hit the overlay. | `NativeReview.swift:216-222` |
| F8 | Each review spawns 4 `opencode` processes (create, run, interrupt, delete). One measured run: 7.2 s. | `OpenCodeReview.swift:51-71` |
| F9 | Field tracking is a 0.5 s timer, no `AXObserver`; scroll and window moves lag. | `NativeReview.swift:83-86` |
| F10 | Paste fallback posts ⌘V via `CGEvent` and restores the clipboard after a fixed 0.3 s; races with other clipboard writers. | `NativeReview.swift:479-498` |
| F11 | Tests exist only under ignored `work/review-tests/`; nothing is versioned. | `.gitignore` |
| F12 | `NativeReview` is a 500-line god object; states and categories are strings. | `NativeReview.swift` |

Open source blockers (Phase 0 status):

- `build.py` shelled out through `rtk proxy`: **resolved**, replaced by `swift build` and `scripts/bundle.sh`.
- No `LICENSE`, no SwiftPM/Xcode project, code lived in `spikes/`: **resolved**, added MIT `LICENSE` and a SwiftPM package under `Sources/`.
- `PRD.md` contained absolute personal paths; `CONTINUAR-EM-OUTRO-HARNESS.md` was harness-specific and in the repo root: **resolved**, paths made relative and the harness note moved to `docs/archive/`.
- Docs are Portuguese only; bundle id was `dev.entrelinha.accessibility-probe`: **bundle id resolved** (`dev.entrelinha.app`); README and CONTRIBUTING are now English, product docs stay Portuguese.
- Ad hoc signing forces a new Accessibility grant after each build: **open**, Developer ID signing and notarization are Phase 5.

## Target architecture

```
FieldMonitor (AXObserver)  ->  ReviewScheduler  ->  Engines
      |                             |               ├─ SpellingEngine   (NSSpellChecker, <50 ms, every short pause)
      |                             |               └─ LLMEngine        (OpenCode HTTP | OpenAI-compatible)
      v                             v
OverlayRenderer (1 window/field) <- SuggestionStore (anchors, ignore list, sentence cache)
      |
SuggestionCard  ->  TextApplier (AXSelectedText, paste fallback, undo)
```

Rules:

- `EntrelinhaCore` (SwiftPM target, no AppKit): contract, anchors, sentence diff/cache, offset rebasing, prompt building, response parsing. Fully unit tested.
- `EntrelinhaApp`: AX, overlay, card, settings, menu bar.
- One suggestion model for every engine: `id`, `range` (UTF-16), `anchor` (`prefix`, `original`, `suffix`), `replacement`, `category` (`spelling | grammar | style`), `explanation`, `source` (`native | llm`).

## Phases

### Phase 0 — Open source foundation

Status: done (2026-11-30). `swift build`, `swift test` (17 tests), and `./scripts/bundle.sh` pass locally; the CI workflow is configured but has not run on GitHub yet.

1. Add MIT `LICENSE`.
2. Move code to SwiftPM: `Package.swift`, `Sources/EntrelinhaCore`, `Sources/EntrelinhaApp`, `Tests/EntrelinhaCoreTests`.
3. Replace `build.py` with `swift build` + a plain `scripts/bundle.sh` (Info.plist, icon, codesign). No `rtk`.
4. Bring the `work/review-tests` cases into `Tests/` (JSON transport, missing/repeated substring, Unicode offsets, provider error).
5. Bundle id `dev.entrelinha.app`. Fix the F3 deprecation.
6. English `README.md` (what it is, privacy model, build, permissions) and `CONTRIBUTING.md`. Strip absolute paths from `PRD.md`; move harness notes out of the repo root.
7. GitHub Actions on `macos-latest`: `swift build`, `swift test`.

Done when: fresh clone builds and tests pass with only Xcode tools; CI green.

### Phase 1 — Correct suggestion contract (F1, F4, F5)

Status: core done (2026-11-30). 61 tests pass. `ReviewResponse.resolve` uses `prefix`/`original`/`suffix` anchors and rejects ambiguous repeats; `SuggestionStore` rebases after accept and local edits; `IgnoreList` persists sentence + original hashes; `PersonalDictionary` and `RuleEngine` (6 PT/EN rules) are in Core; categories are enums and the OpenCode prompt asks for anchors. The app underlines and applies by resolved range and keeps ignores across edits. Still open: accepting still triggers a full re-review (F5), the store is not wired into the accept flow, and the dictionary has no UI.

1. Anchor-based matching: LLM returns `prefix`/`original`/`suffix`; Core resolves to a range, handles repeats, rejects ambiguous anchors.
2. Offset rebasing: after an accept or local edit, shift remaining suggestions instead of re-reviewing.
3. Ignore list keyed by `hash(sentence) + original`, kept across edits; persisted in `UserDefaults` without storing text.
4. Personal dictionary (word list) applied to both engines.
5. Replace string states/categories with enums.
6. `RuleEngine` in Core: small, tested PT/EN rules for frequent grammar errors, instant and offline. Start list: `a gente` + 1st-person plural verb, `agente` vs `a gente`, `I has`/`he have`, `its`/`it's`, `discuss about`, `mais bem`/`mais mal` edge cases, crase before masculine nouns. Each rule ships with positive and negative test sentences; a rule with false positives in the corpus is disabled.

Done when: unit tests cover repeated errors, accept-then-rebase, ignore surviving edits, emoji/accents offsets.

### Phase 2 — Fast native layer + rendering (F2, F6, F7, F9)

1. `SpellingEngine` on `NSSpellChecker` with language from `NSOrthography` / `NSLinguisticTagger` per paragraph (PT/EN mixed text).
2. Spelling underlines appear on a short pause (~300 ms) without waiting for the LLM.
3. `FieldMonitor` on `AXObserver` (`kAXValueChanged`, `kAXSelectedTextChanged`, `kAXMoved`, `kAXResized`); timer only as fallback.
4. `OverlayRenderer`: one transparent panel per field, `ignoresMouseEvents = true`, redraw only on change; cache line rects per range, recompute on scroll/move.
5. Hit testing via global mouse monitor against cached rects; global hotkey opens the card for the suggestion at the caret; card navigable by keyboard.

Done when: idle CPU near zero with underlines visible (Activity Monitor), clicks on text reach the editor, spelling underline < 500 ms after pause.

### Phase 3 — LLM layer (F8)

1. `LLMEngine` protocol; adapters: `AppleFoundationEngine` (`FoundationModels`, `@Generable` output, prewarm the session on field focus to avoid the ~3.7 s cold start, hide when `availability` is not `available`), `OpenCodeHTTPEngine` (talk to the running server, one session reused per app run, deny-all, cleanup on quit) and `OpenAICompatibleEngine` (base URL, model, key in Keychain).
2. Sentence cache: hash per sentence; send only changed sentences plus minimal context.
3. Grammar/style automatically on longer pause; rewrites only on demand (card tab or hotkey).
4. Concurrency limit 1, cancel on edit, timeout, clear error state in the badge.
5. Settings: engine picker, test connection, show where text is sent.
6. Availability state machine for `AppleFoundationEngine`: map `.appleIntelligenceNotEnabled` and `.deviceNotEligible` to "AI review is off" (card with "Use Ollama" when `GET localhost:11434/api/tags` answers, plus "Choose another engine…"), `.modelNotReady` to "getting ready" (no action, re-check on field focus). Re-check `availability` on field focus and on app activation; switch back to Apple automatically only when no fallback was picked or the fallback is local. Never switch to a remote engine without a saved user choice.

Done when: typing an edit in one sentence of a 10-sentence field sends one sentence; local Ollama works offline end to end; with Apple Intelligence turned off the app keeps spelling + rules, shows the card once, and returns to Apple when it is turned back on.

### Phase 4 — Real-field acceptance (ENT-022, ENT-017)

1. Aside synthetic page: underline, card, accept, ignore, undo, scroll, multi-line, IME.
2. WhatsApp and ZapFast separately; record validated / limited / incompatible per editor in `docs/COMPATIBILITY.md`.
3. Harden `TextApplier`: prefer `AXSelectedText`; paste fallback waits on `changeCount`/value change instead of fixed 0.3 s (F10).
4. Per-app/site pause and blocklist in the menu.

### Phase 5 — Quality and release

1. Eval corpus `Tests/Corpus/{pt,en}.json` (input, expected fixes, must-not-touch: names, URLs, code). CLI target `entrelinha-eval` reports precision, recall, latency per engine/model.
2. Developer ID signing + notarization (stable Accessibility grant), GitHub Releases, Homebrew cask, optional Sparkle updates.
3. Make the repo public after Phase 0–2 are done and no personal data remains in history (check `git log -p` for paths and test text).

## Open questions

None.
