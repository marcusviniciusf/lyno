# Backlog

Open items inherited from the pre-public backlog (`tasks/entrelinha/tasks.json`, ENT-001–ENT-029).
Completed items are in the git history. This file is a snapshot; the owner turns it into GitHub Issues.

| ID | Title | Outcome when done |
|---|---|---|
| ENT-002 | Observe Grammarly at runtime | Synthetic-text observations only, with REA evidence where applicable, no copied code or assets. Optional. |
| ENT-003 | Validate reading and replacing in macOS fields | Documented cursor, selection, accents, emoji, undo and limits in the chosen native app. |
| ENT-004 | Validate browser text fields | Underline, replacement, scroll, zoom and IME behavior recorded for input, textarea and contenteditable. |
| ENT-005 | Validate OpenCode as an isolated review engine | Measured latency, structured output, cancellation and real errors with no tools in context. |
| ENT-006 | Validate API-key providers and model selection | Capability table with structured-output support, errors, cost and latency for the chosen providers. |
| ENT-007 | Consolidate the architecture from the proofs | Aside/WhatsApp/ZapFast matrix, geometry and replacement limits, and a decision on whether a browser extension is needed. |
| ENT-008 | Consolidate and validate the suggestion core | Validated schema, Unicode ranges, ambiguous-original rejection and invalidation on text change, with tests. |
| ENT-009 | Harden the OpenCode adapter | Configurable model, isolated session, timeout, real error, cancellation and cleanup verified. |
| ENT-010 | Finish pause, exclusions and privacy for the first slice | Explicit enablement, global pause, per-app/site blocking, secure fields excluded, logs without text or secrets. |
| ENT-011 | Finish the OpenCode settings validation | Distinguish "service reachable" from "review succeeded"; surface real errors. |
| ENT-012 | Validate and tune review scheduling | No per-keystroke calls, bounded concurrency, cancellation after edits, IME respected, no loops. |
| ENT-013 | Harden the native integration after the first inline acceptance | Geometry, focus, scroll, selection, keyboard, clipboard, apply/ignore/undo and formatting validated in WhatsApp and ZapFast. |
| ENT-014 | Add an extension channel only if necessary | If ENT-007 proves the native adapter cannot cover Aside: authenticated transport, sized messages, unauthorized-client rejection. |
| ENT-015 | Add an extension only for proven gaps | Cover only the gaps from ENT-007/ENT-014, without duplicating native analysis. |
| ENT-016 | Evaluate PT/EN quality, latency and resource use | Synthetic corpus scoring (grammar, style, names, URLs, code, emoji, mixed text), plus latency, cost, RAM, CPU/GPU and energy. |
| ENT-017 | Validate the MVP end to end and document compatibility | PRD criteria met in Aside first, then WhatsApp/ZapFast individually, with per-editor compatibility recorded. |
| ENT-018 | Assess open-source readiness | License, dependencies, secrets, contribution docs and a reviewable distribution proposal. |
| ENT-022 | Deliver the first real review | Inline card next to the text with underline, correction/apply/ignore, rewrite and undo; no side panel. |
| ENT-023 | Evaluate lightweight local review and PT/EN models | Compare rules-only vs. small local models (e.g. quantized Qwen) for RAM, latency and quality. |
| ENT-024 | Implement an optional local model library | User-started download with size and disk-space checks, explicit local choice, no silent cloud fallback. |
