# Entrelinha — status

Updated: 2026-12-10

## Current work

- Open-source readiness work in progress (plan: `docs/plans/2026-12-10-open-source-readiness.md`). No Developer ID: releases are self-signed or ad hoc, and users open them with Open Anyway.
- Latest main: `bf99cfb`; this readiness work is uncommitted.
- 150 Core tests pass; release build has no warnings; bundle signs with the self-signed identity and passes `codesign --verify --strict`.
- Engines: OpenCode, Apple Intelligence (macOS 26+, on device), OpenAI-compatible endpoints (OpenAI, Anthropic, Gemini, Mistral, DeepSeek, OpenRouter, Groq, Ollama, LM Studio), and local only.
- Measured earlier: Apple Intelligence ~0.7 s per check and ~1.6 s per rewrite; OpenCode ~3.2 s and ~2.7 s. Bench script added (`scripts/bench-engines.sh`).

## Added in the readiness work

- English PRD, design and status; Portuguese originals kept as `*.pt-BR.md`.
- Security policy, code of conduct, issue forms, PR template and changelog.
- Self-signed signing identity, universal release workflow (zip/dmg/checksums, draft release) and README install steps.
- Debug-only test hooks; default apps TextEdit, Notes and Slack; one default model constant; state enums; tested poll scheduler.
- Onboarding, launch at login, global shortcuts, pause controls, keyboard-driven card, optional Clarity tab, optional LanguageTool layer, chunked Apple reviews and compatibility matrix.

## Validation

- `swift build` — no warnings; release build with `-warnings-as-errors` passes.
- `swift test` — 150 tests, 0 failures.
- `scripts/bundle.sh release` — signed with `Entrelinha Self-Signed`; designated requirement is certificate-based; `codesign --verify --strict` passes.
- Universal build (`ARCHS="arm64 x86_64"`) verified locally.
- Debug CLI: Apple Intelligence and OpenCode both returned three correct fixes for `wrng messag tody` (2.35 s and 5.32 s, cold runs).
- Not verified: Slack after the latest changes, real OpenAI/OpenRouter/Anthropic keys, Settings "Check" against a real provider, Keychain prompts after rebuilds, onboarding and shortcuts with real clicks.

## Next step

- Reviewer validates the phases with `docs/plans/2026-12-10-test-plan.md`, then the owner publishes the repository and turns `docs/BACKLOG.md` into issues.
