# Redesign brief: Entrelinha

You are a senior product designer for native macOS apps. Redesign the UI of Entrelinha. The current UI works but looks odd: inconsistent spacing, pills and tags that feel web-like instead of native, weak hierarchy, and a suggestion popover that feels cramped. I want a design that feels like it shipped with macOS 26, as polished as Grammarly's in-context card and as calm as Apple's own Settings app.

## What the app is

Entrelinha is an open source (MIT) writing assistant for macOS, like Grammarly, for Portuguese (pt-BR) and English. It runs as a menu bar app. While you type in any supported app (TextEdit, Notes, Mail, Slack, WhatsApp, browsers…), it reads the focused text field through the macOS Accessibility API and draws underlines over mistakes. Clicking an underline opens a small floating card with the suggestion. Accepting replaces the text inside the other app.

Checks run in layers:
1. On device, instant (~0.5 s): macOS spelling and grammar checker plus a small set of PT/EN rules.
2. AI, a few seconds later: an LLM (Apple Foundation Models on device, OpenCode, Ollama, or an OpenAI-compatible API) adds grammar, clarity, and style suggestions.
3. Rewrites on demand: full alternative versions of the text, fetched only when the user opens the Rewrite tab.

Privacy is a core value: it never reads password fields, says clearly where text goes (on device vs. remote engine), and never switches to a remote engine without an explicit choice.

## Surfaces to redesign (priority order)

1. **Suggestion card (popover)**, the most important one. Floats next to the underlined word in someone else's app, non-activating (never steals focus). 420 pt wide today. Contents:
   - Tabs: Correct (count), Improve (count), Rewrite.
   - Category label (CORRECTION in red, IMPROVEMENT in orange).
   - Original text struck through, then the replacement.
   - One-line explanation (e.g. "“I” takes “have”.").
   - Actions: Accept (primary), Ignore, "Add to dictionary" for spelling.
   - Pager: 1/4 with previous and next.
   - Rewrite tab: loading state "Writing alternatives…", error state with "Try again", list of 3 full rewrites each with Use.
   - Undo after accepting.
2. **Underlines** drawn over the other app's text: correction vs. improvement colors, hover state. They must stay readable on light and dark backgrounds and must not hide the text.
3. **Floating badge**: a small pill near the text field showing the issue count, "…" while checking, "!" on error.
4. **Settings window** (720 × 650, sidebar plus content). Pages:
   - Overview: header with status chips ("Accessibility on", engine, language), a live preview card that shows a sample sentence with underlines, and a banner when Accessibility permission is missing ("Entrelinha can't see your text yet" + "Allow access…").
   - Apps: list of writing apps (validated, detected installed, user-added), each with an icon, name, and toggle; "Add app…" and Remove.
   - Engine: AI engine choice, model, status, and a missing-model state; where text is sent.
   - Rules: on-device rules with toggles; "On device" tag.
   - Dictionary: personal words, add and remove.
   - Permissions: On/Off tag; when off, 3 numbered steps, "Allow access…", "Check again", and the note that each new build needs the permission again.
   - Privacy.
5. **Menu bar menu**: Check while typing, Accessibility status (clickable when off), Settings…, Quit.

## Constraints

- Native AppKit, built in code (no SwiftUI, no web views). Design with standard macOS components and SF Symbols so it can be built with NSStackView, NSButton, NSSwitch, NSTableView, NSVisualEffectView.
- Light and dark mode, both first class. Respect system accent color where it makes sense; keep red and orange as semantic colors for corrections and improvements.
- System font (SF Pro) only, macOS type scale. 8 pt spacing grid.
- Bilingual: every string exists in Portuguese and English; Portuguese is about 20 to 30% longer, so layouts must not break.
- Accessible: VoiceOver labels, keyboard navigation in the card, contrast that passes WCAG AA, color is never the only signal (underline style or icon too).
- The card floats over arbitrary apps: it needs a clear edge (material, shadow, border) on any background.
- Use synthetic sample text only, e.g. "I has finished teh draft and we can discuss about it tomorow." and "A gente terminamos o relatório e agente conversa amanhã."

## Deliverables

1. Mockups (PNG) of each surface above, light and dark, at 1x and 2x. Card states: correction, improvement, rewrite loading, rewrite ready, rewrite error, after accept with undo, empty ("No issues").
2. Settings: every page, plus the permission-missing state.
3. A short spec I can hand to an engineer: colors (light and dark values), type sizes and weights, spacing, corner radii, shadow, SF Symbol names, and component behavior (hover, pressed, focus, disabled).
4. A one-paragraph rationale per surface: what changed and why.

## Current state (attached)

I'm attaching screenshots of the current UI so you can see what exists and what feels off:
- `review-popover.png`, `ent-022-popover-*.png`: the suggestion card (EN and PT, correction, improvement, rewrite).
- `review-local-first.png`, `review-textedit-e2e.png`: underlines over TextEdit.
- `settings-*-light.png`, `settings-*-dark.png`: Settings pages and states.
- `preview/modern.html`: the earlier approved HTML direction, for reference only. Feel free to depart from it.

Keep the information and features; change the visual design, layout, and hierarchy freely. Ask me before removing a feature.
