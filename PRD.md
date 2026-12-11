# PRD — Entrelinha

Version: 0.5 · 2026-10-26 (English translation, 2026-12-10)
Status: consolidated requirements; native prototype in validation
Product name: Entrelinha

## 1. Vision

Build a personal writing assistant for macOS that corrects English and Brazilian Portuguese directly in the fields of apps and the browser. The experience should be close to Grammarly: underline the text, show suggestions next to it, and apply changes under the user's control.

The first version runs on any of the supported engines: Apple Intelligence on device, an OpenAI-compatible endpoint, OpenCode, or local rules only. Direct API keys and local models are supported evolutions, not blockers for the first release.

The product starts as personal use and the code is open under the MIT license. Publishing the repository happens once no personal data remains in the history.

## 2. Problem

Correcting text in a separate tool means copying, pasting and returning to the original app. The goal is to review writing where it happens, preserving context, tone and flow.

## 3. User and context

- Initial user: the project author.
- Initial system: macOS.
- Desired environments: Mac apps and browser pages.
- Languages: English and Brazilian Portuguese, including switching between them.
- Priority environments: TextEdit, Slack and Chrome contenteditable; individual acceptance per field/editor.

## 4. Confirmed decisions

- The experience should be close to Grammarly in apps and the browser.
- The main interaction happens on the real writing field.
- The user can choose an engine, provider and model; API keys live in the Keychain.
- Engines: OpenCode, Apple Intelligence (on-device) and any OpenAI-compatible endpoint.
- Local-only mode exists when no engine is configured: spelling and rules keep working.
- Personal use first; open source now in scope.
- A native prototype exists and has passed backend and integration checks; full acceptance in the field remains task-specific.

## 5. Desired experience

1. The user types normally in a supported field.
2. After a brief pause, the tool analyzes the changed text.
3. Possible errors appear underlined without shifting the text.
4. Clicking the text, hovering, or using keyboard navigation shows the correction and a short explanation.
5. The user applies or ignores the suggestion.
6. The change keeps formatting and can be undone.
7. While typing continues, stale suggestions are discarded.

The reference shows underlined text in the field itself. A separate editor may serve for tests but does not represent the main product experience.

## 6. Proposed functional scope

### Correction

- Identify spelling, grammar, agreement and punctuation in English and Brazilian Portuguese.
- Preserve meaning and tone; avoid unnecessary rewriting.
- Keep clarity and style as optional suggestions, separate from corrections.
- Allow manual language selection when automatic detection fails.
- Handle names, technical terms, URLs and code without unwanted changes.
- Represent suggestions with original text, replacement, category and a short explanation.

### Interaction

- Underline text and open a compact card next to the issue.
- Apply or ignore each suggestion.
- Undo a correction.
- Show analysis in progress, unavailability and no suggestions.
- Never present an analysis failure as correct text.
- Allow pausing review and disabling review per app or site.
- Offer keyboard operation, visible focus and information beyond color.

### Field integration

- Read only the necessary context of the active, allowed field.
- Preserve cursor, selection, line breaks and formatting when correcting.
- Track scrolling, resizing and line wrapping when placing underlines.
- Suspend analysis during character composition and resume after it.
- Do not intercept essential app shortcuts.
- Recognize incompatible fields and report the limitation.

## 7. Candidate architecture — not validated

### macOS app

Component responsible for preferences, permissions, native field integration and suggestion presentation. Investigate accessibility APIs and their real ability to read, locate and replace text in each editor. Do not assume universal compatibility.

### Browser extension

Conditional component for page fields and editors. Shares the suggestion format and preferences with the app when feasible. A browser extension is a technical alternative conditioned on demonstrated limitations of the native integration; it is not a requirement by itself.

### Provider adapters and OpenCode

Common layer between interfaces and review engines. Supports direct providers, compatible endpoints and OpenCode, validating responses in one suggestion contract. The corrector must run in an isolated context, without executing commands or modifying files from reviewed text. Field content is data for review, never an operational instruction.

### Suggestion control

Each analysis is tied to the exact text version sent. Before applying a correction, confirm that the original text is still at the expected position. Discard old responses, use a consistent convention for text positions, and test accents and emoji.

## 8. Privacy and control

- Never read or analyze password fields.
- Allow blocking apps, sites and sensitive fields.
- Do not store text or review history by default.
- Avoid personal text in diagnostic logs.
- Explain which provider and model receive the text.
- OpenCode running locally does not mean local processing: a remote model can send content off the Mac.
- Never send text unless the integration is enabled by the user.

## 9. Performance and quality

Numeric limits are defined after measurement with each engine.

- Typing stays fluid during analysis.
- Batch changes after a pause; never one call per keystroke.
- Cancel or discard stale analyses.
- Bound concurrency, context size and repeated calls.
- Measure latency, cost, response validity and inappropriate-suggestion rate in both languages.
- Keep the interface responsive when the engine is unavailable.

## 10. Proposed first usable slice

Validate the complete flow in a synthetic field first. Deliver PT/EN inline suggestions, up to three rewrite alternatives, apply, ignore and undo. Record each environment as validated, limited or incompatible; do not extend a browser result to the apps.

The slice is an initial delivery proposal. The final goal still includes apps and browser. Rich editors enter as compatibility tests allow, with no promise of general coverage.

## 11. Out of the first slice

- Windows, Linux and mobile.
- Cross-device sync, accounts and collaboration.
- Monetization, extension store and public distribution*.
- Plagiarism and AI-generated-text detection.
- Translation and automatic long-form generation.
- Automatic changes without user acceptance.
- Copying Grammarly code, visual assets or proprietary services.

\* The open-source release is now in scope; commercial distribution remains out.

## 12. Current state and evidence

The repository contains a working native macOS app: menu bar, Accessibility integration, inline underline overlay, contextual card, settings window, onboarding and an engine layer with OpenCode, Apple Intelligence and OpenAI-compatible clients. Backend and integration checks are documented in the repository; per-editor acceptance remains tracked in `docs/COMPATIBILITY.md`.

The interactive HTML previews (`preview/`) remain deterministic design surfaces: they do not call models and do not act on other apps.

An earlier static inspection of the installed Grammarly Desktop 1.203.0 package (REA 6.5.0) recorded components and services but did not establish how the app captures text, draws underlines or applies corrections at runtime. No Grammarly code or assets were incorporated.

## 13. Proposed acceptance criteria

1. In explicitly supported environments, PT/EN example errors appear underlined in the real field.
2. Clicking or keyboard navigation opens the corresponding suggestion without losing text.
3. Apply changes only the chosen text, preserves formatting and can be undone.
4. Ignore removes the suggestion without changing the text.
5. Editing during analysis prevents an old response from being applied to the wrong text.
6. Connection or engine failures have a clear state and do not interrupt typing.
7. Disabling an app or site stops its analysis.
8. Password fields produce no read and no engine call.
9. A battery of PT/EN texts with names, accents, emoji and technical terms is reviewed manually before considering the corrector usable.
10. Compatibility and limitations are recorded per app and editor, without extending results from a simple field.

## 14. Risks and investigation questions

| Question | How to investigate |
| --- | --- |
| Do native fields allow reading, locating and replacing text? | Technical proof in the chosen apps and accessibility inspection. |
| Do underlines follow text, zoom and scrolling? | Multi-line scenarios, different scales and window movement. |
| Do rich editors preserve formatting and history? | Editor-specific tests. |
| Do engines answer quickly in a stable format? | Measurements with PT/EN text and a defined model. |
| Does the model correct without changing intent? | Example set with expected results and human review. |
| Are costs acceptable for continuous use? | Measure calls and usage in a real session; do not assume free. |
| Can the solution be distributed as open source? | Choose a license and review dependencies and distribution requirements before publishing. |

## 15. Open decisions for the next review

- Which extra direct providers to support and which model offers the best quality/latency/cost.
- Automatic or command-based activation; current proposal: automatic after a pause, with a pause option.
- Preference for suggestions on click, hover or both.
- American/British English setting and mixed-text handling.
- Personal dictionary and ignored-suggestion persistence.
- Whether an extension is needed after measuring native adapter limits.
- Acceptable latency and cost limits.
- Name availability, license and eventual distribution.

## 16. Revised execution order — 2026-10-26

1. Demonstrate correction in the real field with synthetic text.
2. Finish the contract, engine isolation, cancellation/discard and privacy controls.
3. Validate reading, geometry, application and undo in the validated apps; document limits per editor.
4. Consolidate the architecture from those proofs. Extensions enter only if necessary.
5. Measure PT/EN quality, memory, CPU/energy, latency and cost; fix failures and complete end-to-end acceptance.
6. Later evolutions: local models and broader distribution.

## 17. Provider and model configuration

Confirmed requirement: the user can integrate models by API key and choose the model. OpenCode remains an alternative.

Proposal:

- Choose the connection: direct provider, OpenAI-compatible endpoint or OpenCode.
- Enter the API key and select the model; allow a manual identifier when listing is unavailable.
- Test the connection and show credential, endpoint, model, limit and unavailability errors.
- Store credentials in the macOS Keychain; never expose secrets to pages, configuration files or logs.
- Show where text goes; never switch providers automatically without an explicit choice.
- Use the same model for PT/EN initially, subject to quality validation.

These storage and communication details are architecture proposals; they require technical proof.

## 18. Backlog

Source of truth: [`docs/BACKLOG.md`](docs/BACKLOG.md). Creating the backlog does not authorize executing implementation tasks.

## 19. Scope confirmed on 2026-10-24

- Priority browser: Aside (at.studio.AsideBrowser).
- Priority apps: WhatsApp (net.whatsapp.WhatsApp) and ZapFast (me.paolino.fastsapp), plus TextEdit, Notes and Slack as current validated surfaces.
- First version connection: OpenCode; API keys and direct providers became available later.
- Activation after a pause is a hypothesis to validate; threshold and cost are measured.
- Grammarly is kept off by the user to isolate tests. Runtime investigation of Grammarly remains postponed.
- Use only synthetic fields and text in proofs, without sending messages or reading personal conversations.

Feasibility criteria: demonstrate access to a synthetic field, document access, replacement and geometry, obtain PT/EN review with restricted permissions, and record limitations before consolidating the architecture.

## 20. Settings and language — 2026-10-24

Confirmed requirement: configurable language, following the system by default. Implemented for Portuguese and English in the interface; review language is a separate dimension. Models load automatically when Settings opens. Permission status reflects the current process and updates when returning from System Settings.

The Settings window now uses a sidebar with Overview, Apps, Engine, Rules, Dictionary, Permissions and Privacy. Ad-hoc or self-signed builds may require granting Accessibility again after a rebuild; stable signing is addressed by the self-signed identity script, and notarization remains future work.

## 21. Real review and rewriting — 2026-10-24 requirement

The user asked that the version stop being only settings: correct real fields, use a thicker underline and offer rewrites close to the Grammarly flow.

Implementation slice in validation: read only the active editable field in allowed apps, pause before analyzing, initial 4,000 UTF-16 limit, red corrections with a 3-point stroke, a card with apply/ignore and up to three rewrites (clear, concise, professional). Every change requires the user's choice.

Automatic review has explicit activation and starts paused on each launch unless enabled. Text goes to the chosen engine; the provider may be remote. The review session is isolated, with tools denied and interruption/removal attempted afterwards. Removal failures can leave the session in OpenCode; do not promise total absence of retention by the service.

The app checks the version and original text before replacing. Replacement uses selected text or paste into the target editor, without pressing Enter. Undo and formatting preservation must be accepted per editor; results from one app are not extended to another.

Compiled build and tested backend do not equal inline acceptance: record real tests separately.

## 22. Lightweight app and optional local model — 2026-10-24 decision

Confirmed priority: keep Entrelinha light. No language model is bundled or downloaded mandatorily. A locally installed engine does not mean offline inference: the destination depends on the chosen model/provider.

### Later evolution

- Evaluate basic corrections through a lightweight mechanism, separate from generative AI.
- Offer a local model as an optional, app-managed download after a feasibility study.
- Show download size, required disk space, languages, requirements and measured memory use; disk size is not RAM.
- Allow explicit Local or remote engine choice. Never switch to the cloud automatically when local mode fails.
- In local mode, review without internet after download, without an API key and without sending text to external services.
- Load the model on demand and release memory after inactivity; offer removal of downloaded files.
- Evaluate improvements and rewrites on command to reduce continuous work.

Quantized Qwen 3.5 4B and llama.cpp are candidates for proof, not approved choices. Compare smaller alternatives before defining model or runtime. Check license and distribution rights before bundling files.

### Conditions to adopt

Measure idle, loading, peak and post-unload RAM; CPU/GPU, energy, initial and warm latency. Compare PT/EN quality, false positives and meaning preservation against the reference. Define numeric limits and minimum hardware from measurements before promoting local mode as usable.

## 23. Goal and definition of delivery — 2026-10-26 review

The goal is to write better inside the app in use, without copying and pasting to a separate editor. The personal product should appear in the menu bar and offer PT/EN corrections, visible 3-point underlines, short explanations and optional rewrites. The interface follows the system language, with a PT/EN override; interface language does not force the text language.

Initial delivery requires: engine settings with listed/manual model and real failures; Accessibility with correct status; explicitly enabled review; pause and per-environment blocking; password exclusion before reading; no change without the user's choice; discard of old results; safe application and undo in accepted fields. Automatic correction means analyzing after a pause, not applying changes automatically. Incompatible fields must be identified.

Lightness is an acceptance criterion: do not block typing, do not call the model per keystroke, bound context/concurrency, and measure app and review-process usage. Quantitative limits still need evidence. No large model is mandatory.

Consolidated state: AppKit code, menu, settings, contract, engine integrations and overlay/card exist. Build and real engine responses have evidence; end-to-end acceptance of overlay, application and undo remains per editor. Completing a task requires the corresponding evidence, not only existing code.

## 24. Confirmed visual direction — 2026-10-27

The reference requires a contextual floating card next to the text instead of a side panel. Show original and correction, quick acceptance and access to rewrite. The preview demonstrates this direction; the native card implements it. Translation of the reference is not automatically in scope.
