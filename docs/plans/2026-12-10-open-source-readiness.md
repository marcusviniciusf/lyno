# Plan: open-source readiness, distribution without Developer ID, Grammarly-style usability

Executor: follow phases in order. Each phase ends green before the next starts, then stop and hand
back (format at the end). The reviewer validates each phase with
[2026-12-10-test-plan.md](2026-12-10-test-plan.md) before you continue. Repo: `~/Documents/entrelinha`.

Constraint from the owner: **no Apple Developer ID for now.** No notarization and no paid Apple account.

## Ground rules

- Never commit, push, or touch the git index (`git add`, `git restore --staged`). The owner stages.
- Never post to GitHub (issues, releases, settings). Write files only; the owner publishes.
- Code, comments, docs, UI strings in English. Every user-facing string goes through `L.t(pt, en)`.
- Comments only for a non-obvious WHY, max 2 lines. No tombstone comments.
- `Trace.log` must never contain user text. Only roles, lengths, counts, engine kind, status, error codes.
- Never read secure fields. Keep the `poll()` guards: secure subrole, `AXProtectedContent`, the 4000 cap.
- Test text is synthetic (`wrng messag tody`, `wong text by default`, `Ele vai na casa dela amanha`).
- Check current API signatures with `ctx7` (`ctx7 library <name>`, then `ctx7 docs <id> <query>`) before using
  FoundationModels, ServiceManagement, KeyboardShortcuts, or any provider API. Do not trust memory.
- Do not drive the GUI and do not take screenshots. The reviewer runs end-to-end tests.
- Gates for every phase:
  - `swift build 2>&1 | grep -E "warning:|error:"` prints nothing.
  - `swift test` passes.
  - `scripts/bundle.sh release` succeeds and `codesign --verify --strict work/Entrelinha.app` passes.
- Only one new third-party dependency is allowed: `sindresorhus/KeyboardShortcuts` (Phase D). Ask before any other.

## Phase A: repository hygiene (open-source ready)

A1. Remove internal material.
- Delete `docs/archive/CONTINUAR-EM-OUTRO-HARNESS.md` (agent handoff notes).
- Convert the open items of `tasks/entrelinha/tasks.json` into `docs/BACKLOG.md`. Write one line per item: id, title, one-sentence outcome. Then delete `tasks/`. The owner turns the backlog into GitHub Issues later.
- In `Tests/EntrelinhaCoreTests/IgnoreListTests.swift`, replace the employer name and its variants with `Acme`.

A2. Update `AGENTS.md` to the current state.
- Engines: OpenCode, Apple Intelligence, OpenAI-compatible, and local only.
- Keys live in the Keychain.
- Public release is now in scope.
- `tasks/` is gone; point to `docs/BACKLOG.md`.
- Keep every safety constraint.

A3. Make the docs readable in English.
- Rename `PRD.md` to `PRD.pt-BR.md`, `DESIGN.md` to `DESIGN.pt-BR.md`, and `docs/STATUS.md` to `docs/STATUS.pt-BR.md`.
- Write English versions in the original paths. Each is a faithful translation; drop anything that is no longer true (the "Improve" category, "OpenCode is the only engine").
- Fix every link in `README.md`, `AGENTS.md`, `CONTRIBUTING.md`, and `docs/ROADMAP.md`.

A4. Add community files.
- `SECURITY.md`:
  - The threat model in 5 bullets. The app reads text from other apps; it skips secure fields; keys live in the Keychain; remote engines require HTTPS; redirects are blocked.
  - How to report a vulnerability: GitHub private vulnerability reporting.
- `CODE_OF_CONDUCT.md`: Contributor Covenant 2.1. Write a short adoption note with a link to the full text and a contact line `TODO(owner): contact email`.
- `.github/ISSUE_TEMPLATE/` (YAML forms) and `PULL_REQUEST_TEMPLATE.md`:
  - `bug.yml`: macOS version, engine, app, steps, expected, actual.
  - `app-compatibility.yml`: app name, bundle id, which works or not (underline, card, apply, selection).
  - `feature.yml`.
  - `config.yml`: blank issues off.
  - `PULL_REQUEST_TEMPLATE.md`: what, why, how tested, screenshots, checklist.
- `CHANGELOG.md` in Keep a Changelog format:
  - `## [Unreleased]` summarizing everything since `a677c1e`.
  - `## [0.1.0]` left for the first tag.

A5. Trim `docs/evidence/` (7 MB).
- Move outdated images into `docs/archive/evidence/`. That covers every image showing the removed "Melhorar/Improve" tab: `ent-022-*`, `redesign-card-*`, `redesign-settings-*`, and `settings-*` older than the current Settings layout.
- Keep `card-correction.png`, `card-selection-fix.png`, `settings-engine-choice.png`, and anything the README or docs link to.
- Run `grep -rn "docs/evidence/" --include=*.md .` and make sure every remaining link resolves.

A6. CI.
- Find the newest macOS runner label in GitHub's runner-images docs. Use `macos-26` if it exists, so `FoundationModels` compiles; otherwise use `macos-15` and note why.
- Steps:
  - `swift build -c release -Xswiftc -warnings-as-errors`
  - `swift test`
  - a bundle smoke run: `scripts/bundle.sh release` then `codesign --verify --strict`.
- Add `concurrency: { group: ci-${{ github.ref }}, cancel-in-progress: true }`.
- Note for the owner: runs were cancelled with no runner because private repos pay 10x for macOS minutes. Making the repo public fixes that.

## Phase B: safety and correctness

B1. Test hooks only in debug builds.
- Wrap these in `#if DEBUG` in `main.swift`: `--review-once`, `--select-fix`, `--select-fix-apply`, `--probe`, `--render-popover`, `--render-settings`, `--engine`, and `--trace`.
- Wrap the matching test-only properties in `NativeReview` too: `autoAccept`, `autoOpenPopover`, `autoSelectionFix`.
- A release binary must ignore these flags.
- Make `scripts/bundle.sh debug` produce a working bundle; the reviewer tests with it.

B2. Sensible default apps.
- `NativeReview.validatedApps` becomes `["com.apple.TextEdit", "com.apple.Notes", "com.tinyspeck.slackmacgap"]`. These are the apps tested end to end.
- Move `at.studio.AsideBrowser`, `net.whatsapp.WhatsApp`, and `me.paolino.fastsapp` into `knownApps`.
- Check that the user's saved `enabled` and `disabled` sets still win over the defaults (`AppList` tests).

B3. One default model constant.
- `opencode-go/glm-5.3-flash` appears in `NativeReview.swift` (2x) and `Settings.swift`.
- Add `static let defaultModel` to the OpenCode code and use it everywhere.

B4. Replace state strings with enums.
- `rewritesState` becomes `enum RewritesState { idle, loading, ready, failed, unavailable }`.
- `popoverTab` becomes `enum CardTab { correction, rewrite, selection }`.
- `state` becomes `enum ReviewState`, keeping the raw strings for diagnostics and Trace.
- No behavior change.

B5. Extract the poll decision into Core so the bug fixed in `028d9b6` is covered by a test.
- `ReviewScheduler.next(...)` is a pure function. Inputs: `hasResponse`, `requestInFlight`, `attemptedCurrentText`, `hasLocal`, `stableSeconds`. Output: `.render`, `.showBadge`, `.wait`, or `.analyze`.
- Tests must cover: local suggestions present still lead to `.analyze` after 1.2 s; in flight leads to `.render` or `.showBadge`; already attempted never re-analyzes.

## Phase C: distribution without Developer ID

C1. Stable self-signed identity, so Accessibility survives rebuilds and updates.
- `scripts/make-signing-identity.sh` creates a self-signed code-signing certificate `Entrelinha Self-Signed` in the login keychain.
  - Use `openssl` with `extendedKeyUsage = codeSigning`, then `security import`.
  - Running it again is a no-op.
- `scripts/bundle.sh` signs with `$ENTRELINHA_SIGN_IDENTITY`, else with `Entrelinha Self-Signed` when present, else ad hoc. Print which one it used.
- The designated requirement must then be certificate-based. Check with `codesign -d -r- work/Entrelinha.app`: it must not be a `cdhash` requirement.
- Document this in `CONTRIBUTING.md`.

C2. Release workflow `.github/workflows/release.yml`, triggered on tags `v*`.
- Build a universal binary (`swift build -c release --arch arm64 --arch x86_64`) and bundle it.
- If the secrets `SIGNING_P12` and `SIGNING_P12_PASSWORD` exist, import them into a temporary keychain and sign with that identity; otherwise sign ad hoc.
- Package two artifacts:
  - `Entrelinha-<version>.zip` with `ditto -c -k --keepParent`.
  - `Entrelinha-<version>.dmg` with `hdiutil create -volname Entrelinha -srcfolder <dir with app + /Applications symlink> -ov -format UDZO`.
- Write SHA-256 checksums to `checksums.txt`.
- Create a draft release with `gh release create --draft` using `GITHUB_TOKEN`. The owner publishes it.
- Set the version from the tag into `CFBundleShortVersionString` in `bundle.sh` (`VERSION` env, default `0.0.0-dev`).

C3. README install section, written for people without a terminal:
1. Download the `.dmg` from Releases and drag the app to Applications.
2. First open: macOS blocks it because the app is not notarized. Open System Settings → Privacy & Security, scroll to "Entrelinha was blocked", and click Open Anyway. On macOS 15 and later, Control-click → Open no longer bypasses this.
3. Terminal alternative: `xattr -dr com.apple.quarantine /Applications/Entrelinha.app`.
4. Grant Accessibility.

Also add one honest sentence on why: no paid Apple account; the code is open, and checksums are published.

C4. In-app update check (no Sparkle).
- Sparkle can install updates without Apple signing (its EdDSA keys are separate). But each install can re-trigger Gatekeeper, so a notify-only check is safer for now.
- Once a day, `GET https://api.github.com/repos/marcusviniciusf/entrelinha/releases/latest`:
  - ephemeral `URLSession`, no cookies, 10 s timeout
  - compare `tag_name` with the bundle version using a tested semver compare in Core
- When newer: a menu item "Update available: vX.Y.Z" that opens the release page.
- Opt-in toggle in Privacy, default **off**, so the "no network unless you choose" claim stays true. Offer it in onboarding (D1).
- Trace logs only `update status=<code> newer=<bool>`.

C5. Homebrew (optional, owner decides).
- Draft `docs/distribution/homebrew-cask.rb` for a personal tap (`marcusviniciusf/homebrew-tap`). Do not publish.
- Note in the file: Homebrew removed `--no-quarantine` and is phasing out casks that fail Gatekeeper. The owner must check current Homebrew policy before publishing.

## Phase D: usability (Grammarly-style)

D1. First-run onboarding window, shown when `onboarding.completed` is not set. Steps:
1. Accessibility: live status using the existing `PermissionMonitor`, plus an "Open System Settings" button.
2. Apps: checkboxes for the validated and installed known apps.
3. Engine: the same choices as the Engine settings page, with availability shown. Apple Intelligence is preselected when available.
4. Options: launch at login (D2) and the update check (C4), both off by default.

Reuse `SettingsComponents.swift`. Add a "Show welcome again" link on the Overview page.

D2. Launch at login with `SMAppService.mainApp` (native; no library).
- A toggle on the Overview page.
- Show the error state if the system refuses.

D3. Global shortcuts with `sindresorhus/KeyboardShortcuts`. Add it to `Package.swift` and the `EntrelinhaApp` target only.

| Shortcut | Action |
|---|---|
| `⌃⌥E` | Open the card for the focused field: first issue, or the selection card |
| `⌃⌥R` | Rewrite the selection, or the whole field |
| `⌃⌥P` | Pause or resume |

- Add a recorder row for each shortcut on a new "Shortcuts" settings page, or in Overview.
- Shortcuts do nothing outside enabled apps.

D4. Pause controls in the menu bar menu:
- "Pause for 1 hour"
- "Pause until tomorrow"
- "Disable in <frontmost app name>" (writes the `AppList` disabled set)
- "Resume"

Show the paused state in the menu bar icon (dimmed) and in the badge.

D5. Keyboard control of the card (`PopoverPanel`): Return accepts, Esc closes, ←/→ moves to the previous or next issue, ⌘⇧A applies all.
- Make sure focus returns to the target app after each action. That is the existing nonactivating behavior; do not regress it.

D6. "Clarity" category, behind a setting. This brings back a clearer form of the removed Improve category.
- Default **off** until the owner approves.
- Use `ReviewCategory.improvement`, labelled `L.t("Clareza", "Clarity")`, with a blue underline (`ReviewStyle`).
- Show it in its own tab only when the setting is on.
- Only AI engines produce it. Local rules stay corrections.
- Toggle on the Rules page: "Suggest clearer wording".
- Prompt change only when the toggle is on. Never mix clarity into the selection "Apply all".

D7. Compatibility matrix.
- `docs/COMPATIBILITY.md` with a table: app, bundle id, underline, card, apply, selection, notes, last verified date.
- Fill it from verified facts only: TextEdit, Chrome contenteditable, and Slack (verified by the owner). Everything else is "not verified".
- Link it from the README.
- In Settings → Apps, mark the validated apps "Tested" and the rest "Experimental".

## Phase E: engines

E1. Provider presets in the OpenAI-compatible group.
- Add Google Gemini, Anthropic, Mistral, and DeepSeek to the existing OpenAI, OpenRouter, Groq, Ollama, and LM Studio.
- Look up each base URL and auth header in the provider's current docs with `ctx7` or the official docs page. Do not guess.
- If a provider's OpenAI-compatible endpoint rejects `response_format`, the existing one retry without it must handle it.
- Pre-fill a small, cheap default model per preset, also taken from current docs.

E2. LanguageTool as an optional rules layer. It is not an AI engine and works with any engine.
- Core: `LanguageToolParser.parse(data:source:) -> [ResolvedSuggestion]` maps `matches[].offset/length/replacements[0]/message`. Convert offsets from Unicode code points to UTF-16; test with an accented word before the match. Results are confident, not tentative.
- App: `LanguageToolClient` with `POST /v2/check` (`text`, `language=auto`, `preferredVariants=pt-BR,en-US`), same session rules as the OpenAI client.
- Settings → Rules: "LanguageTool server" toggle and URL. Default `http://localhost:8081`. Hint: `brew install languagetool` or Docker.
- The public `https://api.languagetool.org` is allowed but labelled "text leaves this Mac".
- Merge order: rules, then LanguageTool, then macOS spelling, then AI. LanguageTool is not tentative.

E3. Long text for Apple Intelligence.
- Above 2,500 characters, split by paragraph (then sentence) into chunks of 2,000 characters or less.
- Review the chunks one after another, then offset the issues back.
- Core helper `TextChunker.chunks(_:limit:) -> [(range, text)]`, tested with PT accents and emoji.
- Keep the 4,000-character field cap.

E4. `scripts/bench-engines.sh` (debug bundle). Runs `--review-once` per engine × part × synthetic text × 3 and writes a CSV plus a median table. Commit the script, not the results.

E5. OpenCode stays, but its Settings label gains "Advanced". No code removal.

## Phase F: code health (only after A–E are accepted)

F1. Split `NativeReview.swift` (about 1,100 lines) without changing behavior:

| New file | Holds |
|---|---|
| `FieldReader` | AX focus, value, selection, bounds |
| `UnderlineRenderer` | underline windows and layout |
| `CardController` | showing the popover and building `makeCard` actions |
| `ReviewCoordinator` | the poll, the local and AI pipeline, and merge |

Move one piece at a time and run the gates after each move.

F2. Apple pipeline tests.
- Put the model behind `protocol CorrectionModel { func correct(_ text: String, flagged: [String]) async throws -> String }`.
- Test the flagged-word second pass and the "only flagged words are kept" filter with a fake model. The logic moves to Core; FoundationModels stays in the App target.

F3. Swift 6 language mode. Try `swift-tools-version: 6.0`. Fix the concurrency diagnostics or list them in the hand-back if they are too large.

## Hand back (after every phase)

```
Phase: <letter>
Files changed: <list>
Gates: build <ok/fail + first error>, tests <N passed / M failed>, bundle+codesign <ok/fail>
Decisions: <anything not specified above, one line each>
Not done: <items skipped and why>
For the reviewer: <what to look at first>
```
