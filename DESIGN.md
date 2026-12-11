# Entrelinha — visual direction

Mode: operation. Refinement of existing AppKit. Keep native macOS controls and semantic colors, with themes inherited from the system.

## Settings window — current

Fixed 720 × 650 window, content under a transparent titlebar, 18 pt margins, 10–16 pt radii. Appearance follows the system by default, with a persisted Light/Dark override.

Hierarchy: sidebar with Overview, Apps, Engine, Rules, Dictionary, Permissions and Privacy; each page has a title, sections and white rounded groups. Text on the left, values and switches on the right; systems switches, native popups and text fields.

- Overview: permission status, AI engine, language, appearance and a live underline preview.
- Apps: validated, detected and user-added apps, each with a switch.
- Engine: OpenCode, Apple Intelligence, an OpenAI-compatible endpoint or local only; availability and credentials live here. Keys are stored in the Keychain.
- Rules: the six PT/EN rules with switches, plus the macOS spelling check and the LanguageTool toggle.
- Dictionary: personal words and ignored suggestions (stored as hashes).
- Permissions: status, three steps when off, and actions.
- Privacy: where text goes, remote-engine rules, update-check toggle.

Typography: system font, body 12–13, titles 24, section labels 13 semibold, monospaced paths at 11.5. Spacing on an 8 pt grid.

Colors: `windowBackgroundColor`, `textBackgroundColor`, `separatorColor`, `labelColor` and `secondaryLabelColor`. Brand indigo/purple; semantic underlines in red (correction) and blue (clarity, when enabled).

Evidence: `docs/evidence/`, generated with `Entrelinha --render-settings <png> --page <p> [--dark|--light]` in debug builds.

## Review card — current

A 420 pt contextual card anchored next to the underlined text, following the approved direction: correction label, struck-through original, corrected text, short explanation, Accept/Ignore, pager, and a footer with destination or dictionary action. Tabs: Correct, Rewrite, and Clarity when the setting is on. Buttons are drawn with the accent fill because the panel never becomes key.

Underlines are wavy for corrections and dashed for tentative local guesses; the badge is a 20 pt circle (red count, green check, spinner, or `!`).

A selection opens a selection card: the whole selected phrase struck through, the fully corrected phrase below, "Apply all" and "Rewrite".

## Interactive previews

`preview/index.html` and `preview/modern.html` remain deterministic design surfaces: fixed PT/EN examples, no model calls and no access to other apps. Modern.html consolidated the "quiet assistance" direction used by the card and the first pipeline Settings draft. The pipeline layout lives only in the preview; the shipped Settings uses the sidebar above.

## History

The original 2026-10/11 Portuguese design notes are kept in [DESIGN.pt-BR.md](DESIGN.pt-BR.md). Superseded directions: side panel, orange "Improve" category, icon tiles drawn from SVG and the five-step Settings pipeline.
