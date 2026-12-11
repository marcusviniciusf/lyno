# Handoff: open-source readiness validation

Date: 2026-12-11. Pick this up in any harness. Read this file, then
`docs/plans/2026-12-10-test-plan.md` (what to check) and
`docs/plans/2026-12-10-open-source-readiness.md` (what was built and why).

## Where things stand

Phases A–E of the readiness plan are implemented and committed on `main`.
Phase F (code health) was left out on purpose. An Opus validation pass found
and fixed 14 bugs; everything below "Verified" was run, nothing else was.

### Verified (run and read)

- `swift build`, `swift build -c release -Xswiftc -warnings-as-errors`: clean.
- `swift test`: 153 tests, 0 failures.
- Release binary: no `--probe` or test-hook strings; `codesign --verify --strict` passes.
- Self-signed identity gives a certificate-based designated requirement
  (`certificate leaf = H"d3f92c…"`), not ad hoc.
- Universal (`x86_64 arm64`) zip (1.4M) and dmg (1.8M) build, with the
  `KeyboardShortcuts_KeyboardShortcuts.bundle` inside `Contents/Resources`.
- Regression R1–R6 (debug bundle, Apple Intelligence and OpenCode engines):
  "wrng messag tody" gets 3 fixes, "wong" becomes "wrong", "amanha" becomes
  "amanhã" with Thiago untouched, "This is fine." gets no fix, PT rewrites stay PT.
- Long text (2,952 chars, 5 typos): 3 found, no destructive edits, about 10 s.
- Phase A hygiene checks (backlog count, no personal paths or secrets, English
  docs, community files). Settings pages Overview, Rules, Shortcuts render.

### Fixed during validation

1. Shortcuts page crashed: KeyboardShortcuts resource bundle was not copied into the app.
2. Long text could produce destructive "fixes": chunking (`TextChunker`) plus
   `CorrectionDiff.maxBlock = 4`, per-chunk diff anchored in the whole source.
3. LanguageTool offsets treated as code points; they are UTF-16 (checked against api.languagetool.org).
4. `--probe` reachable in release builds; now `#if DEBUG`.
5. LanguageTool client accepted plain `http` to remote hosts and followed redirects.
6. Return applied the wrong suggestion on the Selection and Rewrite tabs.
7. Badge showed "e" while a check was running; now "…".
8. Global shortcuts ⌃⌥E / ⌃⌥R fired in every app; now scoped to enabled apps.
9. Clarity toggle was a no-op for OpenCode and OpenAI-compatible engines.
10. Onboarding saved the engine just by showing the step.
11. Anthropic preset defaulted to Opus; now `claude-haiku-5-5`.
12. `bundle.sh` picked an "Apple Development" identity before the self-signed one.
13. Release workflow passed with `SIGNING_P12` set but no `SIGNING_IDENTITY`.
14. Shortcuts copy contradicted the behavior.

## Blocker: Accessibility with the self-signed build

After switching from ad hoc to the self-signed certificate, the old TCC entry
looked enabled but no longer matched. `tccutil reset Accessibility dev.entrelinha.app`
cleared it, the prompt appeared, but `--ax-status` still printed
`accessibility: not trusted` after 15 minutes. Not yet known whether macOS
refuses to grant Accessibility to an untrusted self-signed cert (`spctl` says
`rejected`) or the entry simply was not re-enabled.

Do this first:

1. System Settings → Privacy & Security → Accessibility (macOS 27 may call the
   pane "Device Control and Data Access"; confirm the name). Remove Entrelinha,
   add `work/Entrelinha.app` with +, switch it on.
2. `work/Entrelinha.app/Contents/MacOS/Entrelinha --ax-status` must print `trusted`.
3. If it does not stick: mark the cert as trusted for code signing in Keychain
   Access and retry. If that also fails, Phase C's "permission survives rebuilds"
   claim is false; record it and decide between ad hoc + re-grant per build or
   another approach. This matters for every user, not just for testing.
4. If it sticks: rebuild with `scripts/bundle.sh`, relaunch, and confirm it is
   still `trusted` (the persistence test).
5. If the pane was renamed, update README, onboarding copy, and the
   `Privacy_Accessibility` URL in `Sources/EntrelinhaApp/Permission.swift`.

## Not verified yet (needs Accessibility)

From the test plan's regression suite and phase sections:

- R7: Chrome `wong.html` selection card. R8: `--select-fix-apply`.
- R9: TextEdit Accept, then Undo restores the text.
- R10: UI language follows the system. R11: Trace log contains no user text.
- R12: password field is never read.
- Shortcuts ⌃⌥E and ⌃⌥R in an enabled app, and no effect in a disabled one.
- Card keyboard: arrows, Return per tab, Escape.
- Pause from the menu and its shortcut, in any app.
- Onboarding end to end on a clean defaults domain.
- LanguageTool engine live in the app; real cloud providers (need keys in Keychain).
- The `macos-26` GitHub runner label in `.github/workflows/ci.yml`.
- The Gemini preset model id `gemini-3.8-flash` is a guess; check it.

## Design notes for the next person

- Local first: `NSSpellChecker` gives instant suggestions. A guess without a
  confident `correction` is `tentative`; an AI issue on the same range replaces
  it (`LocalSuggestions.merge`). Tentative words go to the engine as JSON data
  (`"flagged"`), never in the instructions.
- Apple Intelligence runs greedy. A second plain-text pass (`fixFlagged`) handles
  unresolved flagged words; JSON plus "untrusted" wording trips the guardrail.
- Texts over 2,500 chars are split into chunks of at most 2,000; engines refuse
  over 4,000.
- `ReviewScheduler` (Core, tested) decides when to call the AI; local
  suggestions must never block it.
- Engines: Apple Intelligence (default when available), OpenCode, any
  OpenAI-compatible API (presets in Settings), LanguageTool (HTTPS, or HTTP on
  localhost only, no redirects). API keys live only in the Keychain.
- Distribution has no Developer ID: users get "Open Anyway" or
  `xattr -dr com.apple.quarantine`. Update check uses GitHub Releases, off by default.
- Visual design: `DESIGN.md`, `docs/design/`, evidence in `docs/evidence/`.

## Before going public

- The employer name still exists in git history (commits `f51de62`, `e51ace5`).
  Files are clean, history is not. Rewriting history is the owner's call.
- Clean up local test state: remove `com.google.Chrome` from
  `defaults read dev.entrelinha.app review.enabledApps`, delete `/tmp/entrelinha-e2e`.

## Ground rules that applied here

Synthetic text only. Never read password fields. Screenshots only of Entrelinha
or the test browser window, by window id. Claims only for what was run.
Trace logs never contain user text.
