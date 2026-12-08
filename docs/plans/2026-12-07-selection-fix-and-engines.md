# Plan: selection-aware fixes, drop "Improve", pluggable AI engines

Executor: follow phases in order. Each phase ends green (`swift build` with no warnings,
`swift test`) before the next starts. Repo: `~/Documents/entrelinha`.

## Ground rules

- Never commit, push, or touch the git index (`git add`, `git restore --staged`). The owner stages.
- Code, comments, docs, UI strings in English; every user-facing string goes through `L.t(pt, en)`.
- Comments only for a non-obvious WHY, max 2 lines. No tombstone comments.
- `Trace.log` must never contain user text. Only roles, lengths, counts, engine kind, error codes.
- Never read secure fields. Do not change `poll()` guards (secure subrole, `AXProtectedContent`, 4000 cap, marked text).
- Test text is synthetic (`wrng messag tody`, `Ele vai na casa dela amanha`).
- Check current API signatures with `ctx7` (`ctx7 library foundationmodels`, then `ctx7 docs <id> <query>`) before writing FoundationModels code. Do not trust memory.
- Do not drive the GUI or take screenshots. The owner's reviewer runs the end-to-end tests after you hand back.
- Build: `swift build 2>&1 | grep -E "warning|error"` must print nothing. Tests: `swift test`. Bundle: `scripts/bundle.sh release`.

## Phase 1: selection-aware fix and "Fix all"

Problem: when the user selects the whole sentence `wrng messag tody` and opens the card, it shows
fixes one word at a time (1/3). With a selection, the card must offer the whole selection fixed in
one step. Without a selection, the Correct tab gains a "Fix all (N)" button.

### Core (`Sources/EntrelinhaCore/LocalSuggestions.swift`, tested)

Add:

```swift
// Applies non-overlapping suggestions inside `range` (whole text when nil), last to first so earlier
// ranges stay valid. Overlapping suggestions keep the first by location.
public static func applying(_ suggestions: [ResolvedSuggestion], to text: String, within range: NSRange?)
    -> (text: String, applied: Int)
```

- Only suggestions whose range is fully inside `range` count.
- Return the substring of `range` with the fixes applied (or the whole fixed text when `range` is nil), plus how many were applied.
- Tests in `Tests/EntrelinhaCoreTests/LocalSuggestionsTests.swift`:
  - three fixes inside a full selection, all applied
  - a fix outside the selection is skipped
  - overlapping fixes, only the first is applied
  - an empty list returns the input unchanged with `applied == 0`
  - UTF-16 offsets with an accented word before the fix (`ação wrng`)

### App

`Sources/EntrelinhaApp/ReviewCard.swift`:
- Add `case selectionFix(original: String, fixed: String, count: Int)` to `ReviewCardModel.Body`.
- Render it like `.issue`: the original struck through, an arrow, the fixed text in bold. Wrap long text, max 4 lines then ellipsis.
- Primary button `L.t("Aplicar tudo", "Apply all")`, secondary button `L.t("Reescrever", "Rewrite")`.
- Add `applyAll: (() -> Void)?` and `rewriteInstead: (() -> Void)?` to `ReviewCardActions`.
- In the `.issue` body, when `total >= 2`, add a secondary button `L.t("Corrigir tudo (\(total))", "Fix all (\(total))")` wired to a new `fixAll` action.
- Add a `"selection"` case to `renderSample` (`NativeReview.swift`, search `renderSample`) so the new body can be rendered for evidence.

`Sources/EntrelinhaApp/NativeReview.swift`:
- `SelectionButton`: label becomes `L.t("Corrigir", "Fix")` with a count when the selection holds at least one visible correction, else `L.t("Reescrever", "Rewrite")`. Recompute in `updateSelection()`.
- New handler for the selection button and for the badge (`showSuggestions`, wired at `showBadge`):
  - If `selection != nil` and `LocalSuggestions.applying(visibleSuggestions().filter { $0.issue.category == .correction }, to: text, within: selection).applied > 0`, set `rewriteRange = selection` and `popoverTab = "selection"`, then call `showPopover(issue: nil)`.
  - Else keep today's behavior: `rewriteSelection()` for the pill, the correction tab for the badge.
- `makeCard`: for `kind == "selection"`, build `.selectionFix` from the `applying` result. The segmented control shows no tab selected, or Correct; pick whichever is simpler.
  - `applyAll`: `replace(rewriteRange, with: fixed)`.
  - `rewriteInstead`: `popoverTab = "rewrite"`; keep `rewriteRange`, then `showPopover`.
- `fixAll` on the Correct tab: `applying(..., within: nil)`, then `replace(NSRange(location: 0, length: (text as NSString).length), with: fixed)`.
- Anchor: the existing `selectionAnchor` in `showPopover` must also apply when `popoverTab == "selection"`.
- `replace` already records undo, so "Undo" in the toast must restore the original selection. Do not change `replace`.
- Trace: `Trace.log("selectionFix count=\(n)")`, with no text.

Done when: build is clean, the new tests pass, all old tests pass.

## Phase 2: remove the "Improve" category

Decision: AI improvement suggestions are noise for short chat text, and the user cannot tell them apart from Correct. Rewrite on demand covers "make it better".

- `OpenCodeReview.swift` (and the shared prompt from Phase 3): the issues prompt asks for corrections only.
  - Remove "Offer optional clarity improvements separately as improvement."
  - Set the `category` hint to `"correction"`.
- Keep `ReviewCategory.improvement` in Core so old JSON still decodes, but `visibleSuggestions()` drops `.improvement`.
- Card: `segmentedControl` keys become `["correction", "rewrite"]`.
  - Remove `improvements` from `ReviewCardModel` and from every call site.
  - The `.issue` body no longer branches on improvement.
- Badge: remove `BadgeButton.Tone.improvement` and the `badgeTone` computation; the count is always red. Keep the "!" orange status.
- Underlines: `UnderlineButton.improvement` and `ReviewStyle.drawMark(improvement:)` lose the improvement branch.
- Settings: remove the "Melhoria/Improvement" swatch from the legend (`Settings.swift`, search `MarkSwatch(improvement: true)`).
- `renderSample`: drop the `"improvement"` tab sample.
- Update any test that asserts on improvement output.

Done when: `grep -rn "improvement" Sources` shows only the `ReviewCategory` case and its decode, and `ReviewStyle.improvement` where that color is reused for warnings. Build is clean, tests pass.

## Phase 3: pluggable engines (Apple Intelligence + OpenAI-compatible)

Goal: OpenCode stops being required. Engines:
- `opencode`: current behavior.
- `apple`: on-device FoundationModels, macOS 26+.
- `openai`: any OpenAI-compatible `/chat/completions` endpoint. One client covers OpenAI, OpenRouter, Groq, Ollama and LM Studio.

### Core (tested)

1. New `Sources/EntrelinhaCore/ReviewPrompt.swift`:
   - `public enum ReviewPart { case issues, rewrites }`. Delete `OpenCodeReview.Part` and use this.
   - `public enum ReviewPrompt { public static func build(source: String, language: String, part: ReviewPart) throws -> String }`. Move the prompt text out of `OpenCodeReview.review` unchanged, plus the Phase 2 edit.
2. `ReviewCore.swift`:
   - Split `ReviewResponse.parse(events:source:)` so the fence-stripping and decode become `public static func parse(text: String, source: String) throws -> ReviewResponse`.
   - `parse(events:)` concatenates the text events and calls it.
3. New `Sources/EntrelinhaCore/EngineChoice.swift`:
   - `public enum EngineKind: String { case opencode, apple, openai, none }`
   - `public static func resolve(saved: String?, openCodeInstalled: Bool, appleAvailable: Bool) -> EngineKind`. A saved valid value wins. Otherwise use `opencode` if installed, else `apple` if available, else `none`.
   - `public static func isAllowedBaseURL(_ url: URL) -> Bool`. True for `https`. True for `http` only when the host is `localhost`, `127.0.0.1` or `::1`.
4. Tests:
   - `ReviewPromptTests`: both parts contain the JSON shape. The language line switches for `pt`/`en`. The input is JSON-escaped.
   - `parse(text:)`: plain JSON, a fenced block, garbage throws `.response`.
   - `EngineChoice.resolve`: every branch.
   - `isAllowedBaseURL`: https ok, http localhost ok, http remote rejected, `file://` rejected.

### App

1. New `Sources/EntrelinhaApp/ReviewEngine.swift`:
   ```swift
   protocol ReviewEngine: AnyObject {
       func review(_ source: String, language: String, part: ReviewPart) throws -> ReviewResponse  // blocking, called off main
       func cancel()
   }
   ```
   `OpenCodeReview` conforms. Its `review` builds the prompt with `ReviewPrompt.build`.
2. New `Sources/EntrelinhaApp/AppleIntelligenceReview.swift`:
   - Wrap in `#if canImport(FoundationModels)` and `@available(macOS 26, *)`. `Package.swift` stays at `.macOS(.v14)`.
   - `static var isAvailable: Bool`: `SystemLanguageModel.default.availability == .available`. Expose the unavailable reason for Settings.
   - `review`:
     - create a fresh `LanguageModelSession` with the instructions part of the prompt
     - `respond(to:)` with the input part
     - bridge async to sync with a `DispatchSemaphore` and a stored `Task`
     - time out after 30 s by cancelling the task and throwing `.timeout`
   - Then `ReviewResponse.parse(text:source:)`.
   - `cancel()` cancels the stored task.
   - Context window is small (about 4k tokens). If `source.utf16.count > 2500`, throw `.provider` so the local results stay.
   - Map FoundationModels errors (guardrail, context size, unavailable) to `.provider`. Never log their messages, because they can echo text.
3. New `Sources/EntrelinhaApp/OpenAICompatibleReview.swift`:
   - Init with `baseURL: URL, model: String, apiKey: String?`. Reject URLs failing `EngineChoice.isAllowedBaseURL` with `.isolation`.
   - POST `baseURL/chat/completions` using a `URLSession` ephemeral configuration, timeout 45 s, no cookies, no cache.
   - Body: `model`, `temperature: 0.2`, `response_format: {"type":"json_object"}`, and `messages` holding the system prompt and the user input.
   - On HTTP 400 that mentions `response_format`, retry once without it.
   - `Authorization: Bearer <key>` only when the key is non-empty.
   - Parse `choices[0].message.content` with `ReviewResponse.parse(text:source:)`.
   - Non-2xx throws `.provider`. Trace only the status code.
   - `cancel()` cancels the data task.
4. New `Sources/EntrelinhaApp/Keychain.swift`:
   - Generic password, service `dev.entrelinha.app.apikey`, account = base URL host.
   - `read(host:)`, `save(_:host:)`, `delete(host:)`.
   - The key never goes to UserDefaults, logs, or Trace.
5. `NativeReview.swift`:
   - Change `client` and `rewriteClient` to `ReviewEngine?`.
   - `makeClient()` returns `ReviewEngine?` and switches on `EngineChoice.resolve(saved: UserDefaults engine.kind, …)`.
   - `analyze()`: when `makeClient()` is nil (`none`), set `attempted = text` and `setState("ready")` without an AI call. Local underlines still show.
   - `requestRewrites()`: when nil, set `rewritesState = "unavailable"`. In the card, map it to a new body `.rewritesUnavailable` with the text `L.t("Configure um motor de IA em Ajustes para reescrever.", "Set up an AI engine in Settings to rewrite.")` and a button that opens Settings on the Engine page.
   - `engineDestination` / `ReviewStyle.engine(model:)`: `apple` and `openai` with a localhost base URL are `onDevice`. Otherwise the destination name is the base URL host.
6. `Settings.swift` `enginePage`:
   - Make the radios real and enabled: OpenCode / Apple Intelligence / `L.t("API compatível com OpenAI", "OpenAI-compatible API")`. Drop the separate Ollama row; it becomes a preset.
   - Selecting a radio saves `engine.kind`.
   - Apple row accessory: `L.t("Neste Mac", "On this Mac")` when available. Otherwise show the reason, e.g. `L.t("Ative a Apple Intelligence em Ajustes do Sistema", "Turn on Apple Intelligence in System Settings")`, and disable the radio.
   - OpenAI-compatible configuration group, shown when that radio is on:
     - preset popup: OpenAI `https://api.openai.com/v1`, OpenRouter `https://openrouter.ai/api/v1`, Groq `https://api.groq.com/openai/v1`, Ollama `http://localhost:11434/v1`, LM Studio `http://localhost:1234/v1`, Custom
     - base URL field
     - model field
     - secure API key field that saves to Keychain and is never echoed back (show "••••" when stored)
     - a "Check" button that sends a tiny synthetic review (`"wrng word"`) and shows OK or the HTTP status
   - The OpenCode configuration group shows only when OpenCode is selected.
   - Update the bottom note: credentials stay in OpenCode or in the macOS Keychain.
7. `main.swift`: add `--engine <kind>`, which overrides `engine.kind` for this launch only. It is a test hook.

Done when: build is clean, tests pass, the bundle builds, and `rg -n "apiKey|Bearer" Sources` shows no logging of the key.

## Hand back

Reply with:
- the changed and new files
- the output tail of `swift build` and `swift test` (counts)
- anything skipped or unsure, especially FoundationModels API differences found via ctx7

The reviewer then runs the end-to-end checks in Slack, Chrome and TextEdit for each phase.
