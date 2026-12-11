# Entrelinha — AppKit design handoff

**Design direction: Quiet assistance** · macOS 26 · EN / pt-BR · light / dark

## 1. Delivery and scope

The PNG matrix contains 22 states × 2 appearances × 2 languages × 2 scales = **176 PNGs**, plus 8 review sheets. `manifest.csv` lists all 88 state/appearance/locale combinations; each has an `@1x.png` and an `@2x.png`. Settings is 720 × 650 pt; the suggestion panel is 420 pt wide (PNG includes 24 pt left/right shadow allowance and 20/28 pt top/bottom). Overlay and menu exports include a synthetic surrounding context. These are static design mockups, not captures from a running macOS app. No feature removal is proposed. Original screenshots and HTML reference were not accessible; the provided brief informed the design. Font/icon artwork in PNGs uses Inter and simplified vector placeholders because SF Pro and the SF Symbols runtime are unavailable in the rendering environment. **The shipping app must use system SF Pro, system SF Symbols, and real app icons.** No font assets are distributed.

## 2. Visual tokens

All values below are proposed sRGB static reference colors, not replacements for AppKit's dynamic colors. Prefer `.labelColor`, `.secondaryLabelColor`, `.separatorColor`, `.windowBackgroundColor`, `.controlBackgroundColor`, `.controlAccentColor`, `.selectedControlColor`, and semantic appearance-resolved custom colors for issue types. Accent blue is a reference only; honor the current user accent. Use actual `NSVisualEffectView` materials instead of painting mockup fills when possible. Resolve colors under the host/overlay effective appearance, including increased contrast.

| Token | Light | Dark | Use |
|---|---|---|---|
| Window background | #F6F6F8 | #242529 | Settings canvas |
| Panel fallback | #FCFCFD | #2B2C31 | Suggestion card, badge, menus |
| Sidebar fallback | #EDEDF1 | #202126 | Native source list material |
| Group background | #FFFFFF | #303137 | Settings grouped rows |
| Separator | #D9D9DF | #474950 | Decorative dividers and edges |
| Primary label | #202126 | #F5F5F7 | Text / suggestions |
| Secondary label | #5C6069 | #BFC1CA | Explanations / metadata |
| Tertiary label | #656972 | #A9ACB7 | Counts / placeholder |
| Segment track | #E9E9EE | #202126 | Segmented control reference |
| Selected segment | #FFFFFF | #484A51 | Selected tab / selected dark row |
| Reference accent | #0067D7 | #7BB5FF | Primary action, links, focus |
| On-reference-accent | #FFFFFF | #142438 | Primary button label |
| Correction | #AB263B | #FF8292 | Wave underline, correction symbol |
| Improvement | #955000 | #FFC078 | Dashed underline, improvement symbol |
| Success / local | #207446 | #82D6A6 | Success/check/lock |
| Hover neutral | #F0F1F4 | #3B3D44 | Neutral rollover |
| Correction hover | #FCE6EA | #45323A | Very subtle range highlight |
| Improvement hover | #FFF0D9 | #493B30 | Very subtle range highlight |
| Switch off reference | #BFC0C7 | #585B64 | Use native NSSwitch |

Contrast calculated on the flat reference fills: light primary/secondary/correction/improvement on panel = 15.67/6.15/6.67/5.98:1; dark = 12.80/7.76/5.88/8.67:1. Reference accent button labels = 5.36:1 light and 7.39:1 dark. These meet AA normal-text targets. This is not a blanket compliance claim for live material, arbitrary host backgrounds, disabled controls, or every user accent. Check all final appearances with Accessibility Inspector and actual composite colors. Use at least 4.5:1 for ordinary text and 3:1 for meaningful nontext controls/graphics. Separators are decorative; meaningful controls have native shapes, labels, and state. Don't depend on the low-contrast separator as the only identifying boundary.

### Typography

Use `NSFont.systemFont(ofSize:weight:)` and `NSFont.monospacedDigitSystemFont` for numeric counts and pager; no bundled typeface. Point values:

| Role | Size | Weight |
|---|---:|---|
| Settings page title | 24 | semibold |
| Suggested replacement | 20 | semibold |
| Original (strikethrough) | 17 | medium |
| Card status title | 15–16 | semibold |
| Settings section/row title | 13 | semibold / medium |
| Card explanation / body | 13 | regular |
| Sidebar item | 13 | medium |
| Segments, buttons, category label | 12–13 | medium / semibold |
| Secondary descriptions | 11–12 | regular |
| Badge count | 14 | semibold, monospaced digits |

Body line heights: use intrinsic font metrics with ~18–20 pt baseline spacing for multiline text. Original text is struck through with `NSAttributedString` (not red alone); replacement stays normal primary label color. Use sentence-case labels rather than uppercase tags. Strings in `Localizable.xcstrings` with proper localized plural forms and count interpolation; never concatenate a sentence from fragments. Test expansion +30%, text direction, and long replacement strings independently of language. Wrap explanation and replacement; never truncate a proposed change silently. If an original/replacement pair cannot fit horizontally, use a vertical arrangement. Attributed content must preserve punctuation and whitespace. Minimum 24–28 pt controls and 32 pt segmented area; increase target height where space allows.

### Layout, radii, elevation

Use 8 pt logical spacing grid (4 pt optical offsets permitted for icon alignment and small native control gaps): 8 / 16 / 24 / 32. Suggestion card: 16 pt outer segment margin; 24 pt content inset; 8 pt between related controls; 16 pt between content sections. Panel radius 16; native segmented track radius approximately 9; settings group radius 10–12; native control bezel ~7; badge radius 15 at 30 pt height. Native controls own their geometry and can differ by OS. Window 720 × 650, source list ~205 pt, detail 515 pt including 24 pt margins; allow window resize and scroll content. Sidebar rows ~32 pt with 4–8 pt separation; group rows ~44–52 pt (grow for multiline descriptions). Use `NSStackView` plus compression resistance and hugging priorities; never fix the height of a localized label. The reference shadow is black at 22% light / 43% dark with y offset 5 pt and blur ~10 pt plus 1 pt outline. Prefer native window shadow (`hasShadow = true`) and avoid doubling it with an extra layer shadow. Material `.popover` or equivalent solid fallback on reduce transparency; apply edge stroke where necessary.

## 3. Surfaces and behavior

### Suggestion card

**Rationale.** The redesign keeps a single compact panel whose visual center is the actual edit. A native segmented control groups Correct/Improve/Rewrite and their counts, a small symbol plus category label establishes issue type, and the replacement is larger than the original. Explanation, actions, and paging are separate regions, preventing the clutter of stacked badges and counters. Rewrite results are a single vertically divided list rather than a pile of nested cards. The local-destination line is visible for AI suggestions without competing with the edit.

- Use an `NSPanel` with `.nonactivatingPanel` and an appropriate title-bar-containing style mask (hide title/toolbar chrome), floating behavior, and `becomesKeyOnlyIfNeeded = true`. Prefer `NSVisualEffectView(material: .popover, blendingMode: .behindWindow)` and a nontransparent fallback. Confirm compositing on third-party apps and multiple displays. Do not call app activation on pointer open or accept. `NSPopover` may be unsuitable when the anchor is in another process; panel positioning is app-owned.
- Width 420 pt, adaptive height. PNG heights are references, not fixed constraints: 246 correction, 238/258 improvement, 224 loading/undo, 366 rewrite ready, 240 error, 204 empty. Anchor 8 pt from range; try below, then above, then lateral if needed. Clamp to screen visibleFrame using AX/Quartz coordinate conversion and preserve target association. Don't cover the edited range if a viable position exists.
- `NSSegmentedControl` (select one, regular control size) with localized labels, numeric counts, and accessible names such as “Correct, 4 suggestions”. Rewrite has no count before request. Opening Rewrite triggers generation only then; cache by text revision/engine, cancel or mark stale when target text changes. Don't send a rewrite just because another tab is visible.
- Category symbol + name; optional secondary subtype (Spelling, Grammar, Clarity, Style). Original, arrow, replacement, explanation. Use an inline horizontal pair only when it fits; otherwise two lines, replacement at 20 pt. Correction/Improvement each has independent pager and count. Previous and next are symbol-only buttons with VoiceOver descriptions, disabled at boundaries. No silent wraparound; after accepting, remove the resolved item and adjust current position.
- Accept (`NSButton`, default accent, regular rounded bezel) and Ignore (secondary) are the primary row. Add to dictionary is a tertiary button/link, visible only for spelling, localized and not hidden in a menu. After successful AX replacement, display confirmation and Undo in the panel; preserve the previous tab context, allow navigation to remaining issues, and validate the target text and range again before undoing. Undo available until invalidated by a conflicting edit or field change. Never show success if replacement fails. If no issues remain, render the empty state; checking is not the same as empty.
- Rewrite loading: native spinning `NSProgressIndicator` plus destination text, not a disabled screen; other segments remain accessible. Ready: 3 ordered full alternatives, each with a labeled Use button; adapt to long text, scroll list only when screen height demands it; don't truncate. Error: plain-language error and Try again, keep original text untouched. If engine is unavailable, explain the missing model/settings action; no automatic remote fallback.
- For AI-derived correction or improvement and rewrites, display effective destination (on this Mac, configured remote provider/host, or unknown pending explicit confirmation). A remote choice must be explicit; unknown/changed endpoint must not silently transmit. Apple Foundation Models means on-device; OpenCode and Ollama destinations depend on actual config, not product name.
- Input: pointer opens without taking source focus. Tab traversal and arrow-key selection require an explicit keyboard interaction mode or a keyboard shortcut invoked by the user. AppKit key-window focus and a strict “never takes keyboard focus” rule are not simultaneously guaranteed by a panel. For fully non-key operation, route explicit app-configured accessible shortcuts to card actions without intercepting ordinary typing; for opt-in keyboard mode, preserve the source AX element/selection, allow panel key handling only on request, and return focus on Escape/accept. Do not introduce involuntary focus stealing. Engineering must validate this design on the actual host apps before release. Suggested order: segment, Accept, Ignore, dictionary (if present), Previous, Next; rewrite Use buttons in order; Escape dismisses; Enter accepts only in explicit interaction mode; arrow navigation is scoped to card/segment, not host typing.

### Underlines

**Rationale.** Corrections use a red wave, improvements a warm dashed line. These communicate categories by shape as well as color, with a restrained hover highlight that never obscures letterforms. They read as proofreading marks rather than decorative emphasis and remain compatible with the host app's typography.

- Use transparent, mouse-transparent overlay outside hit areas and range-aware drawing (e.g., layer-backed `NSView`, `CAShapeLayer`). Wave 1.7–2 pt stroke, ~6 pt wavelength, ~2 pt total amplitude. Improvement dash 3 on / 3 off, stroke 1.7–2 pt. Baseline offset ~2–4 pt below glyph bounds; derive from actual AX text range/line metrics, split multi-line ranges; avoid clipping descenders. Hover: subtle tint behind range only when safe, or thicken underline; never paint an opaque rectangle over glyphs. Hit region may extend ~4 pt vertically, but forward normal editing clicks outside actual intended hit behavior.
- Resolve host light/dark (not merely Entrelinha window mode). For arbitrary colors/patterns, use tested adaptive contrast or a contrasting thin halo/keyline under stroke if background cannot be established reliably; high-contrast mode increase stroke width. Don't claim universal 3:1 for every host without measuring. Where overlapping issues occur, prefer correction wave and expose both suggestions in the card. Invalidate on AX range, scroll, window geometry, DPI, or content change; never draw over secure text fields. Honor Reduce Motion; no pulsing marks.
- VoiceOver: overlays themselves should not steal focus or duplicate host text; expose an accessible badge and a review action/shortcut that enumerates issues with their category and range context. Verify with VoiceOver in each supported host.

### Floating badge

**Rationale.** Unlike the settings tags, the badge genuinely benefits from a pill silhouette because it is a compact floating affordance. A quiet neutral material, symbol and count/state mark provide a distinct shape and avoid an attention-grabbing red bubble for every mistake. The same component handles checking, error and success without reflowing.

- Reference 66 × 30 pt, material `.popover`, 15 pt radius, thin edge and native shadow. May grow with count (e.g. 99+); never clip digits. Anchor near focused field's lower trailing edge, outside text where possible, 8 pt gap; clamp within display and avoid floating card. Hide when field loses eligibility, secure input is active, or checking disabled. Count = current unresolved issue count, never double-count a range across layers without distinct issue identity. While checking, show ellipsis and small progress symbol; error uses `!` plus alert icon. Zero uses check + 0. Click opens issue review or error details, not necessarily Settings. Accessible label example: “Entrelinha, 4 issues. Open suggestions”; checking/error/no-issues labels are explicit. Announce status transition without announcing every keystroke.

### Settings

**Rationale.** A source list and grouped form rows make the window feel like Settings rather than a dashboard. The overview uses three readable status rows instead of web-style chips; content stays left-aligned and options are right-aligned. Permission and engine problems are localized to their relevant context. The preview uses the same underline renderer as the actual overlay, making the app's behavior easy to understand.

- Window: native `NSWindow` with full-height sidebar via `NSSplitViewController`, `NSOutlineView`/`NSTableView` source list; detail `NSScrollView` + stack. Use system sidebar and toolbar styling on macOS 26, do not layer a redundant `NSVisualEffectView` on top of the automatic sidebar material. `NSGlassEffectView` is optional for isolated floating controls, not a reason to make every group translucent. Standard titlebar traffic lights, resize, focus order; no custom macOS window chrome. Build with Xcode 26 SDK and test deployment fallback as appropriate.
- Overview: accessibility status, configured engine/destination, language(s) in status rows; live editable synthetic sample with marks and legend; permission missing callout and Allow access…; preview can still demonstrate synthetic content without access. Permission alert has a title, explanation and a single primary action.
- Apps: grouped validated, detected installed and user-added lists. Use `NSWorkspace.shared.icon(forFile:)` on installed app URL, 24–28 pt; placeholders only if unavailable. App name, `NSSwitch`, removal for user-added entries; use existing removal semantics if supported for other entries, and do not silently remove existing capability. Add app… opens app picker; selected app resolved to bundle identifier and verified for accessibility compatibility. Unvalidated app should be identified clearly; never imply that detected means validated. Use `NSTableView` if list grows.
- Engine: radio selection for Apple Foundation Models, OpenCode, Ollama and OpenAI-compatible API; model picker/configuration, actual connection status, missing-model callout and retry. Settings reflect actual model/engine names and endpoint, never invented defaults from the mockup. Use `NSPopUpButton`, `NSTextField`, `NSSecureTextField` for credentials if existing, and native sheet for explicit remote destination confirmation. Endpoint and model configuration must retain existing capabilities. Keep local checks available regardless of AI configuration. Remote endpoint preview must show actual host/provider; remote illustration is a configured example, not approval by itself.
- Rules: grouped local rule toggles using `NSSwitch` and inline lock + On device status. Sample rule labels illustrate layout; populate from actual rule inventory, keeping every existing rule and its per-language behavior.
- Dictionary: text entry and Add button; saved words list with row-level Remove. Validate empty/duplicates according to current behavior; no automatic data loss. Keyboard: Return adds only when entry is valid; Delete/Backspace removes only when list has focus and selection (if existing behavior permits).
- Permissions: status On/Off plus icon and label; off state contains three numbered steps, Allow access… and Check again; note that each new build needs permission again as described in brief (actual reauthorization behavior depends on build signing/identity). On state retains allow/check actions. Use `AXIsProcessTrustedWithOptions` or existing permission flow and recheck on Settings return; do not claim granted until verified. Off never triggers text reading.
- Privacy: explicit instant local checks, AI selected destination, secure text field exclusion, and remote confirmation rule; Review engine settings navigates to Engine. Actual privacy and retention statements must match the implementation/provider; no unsupported promise that all data stays local when a remote engine is configured.

### Menu bar

**Rationale.** This is an operating-system menu, not another app surface. Native menu items, a checkmark for checking while typing, a status row, separators and the standard Settings and Quit shortcuts make the app predictable and keep frequently used actions accessible. Permission status becomes actionable when off, rather than an ornamental tag.

- `NSStatusItem` with template monochrome icon, `NSMenu`, `NSMenuItem` state `.on` for Check while typing; Accessibility status disabled/informational when on, enabled when off and navigates to permission flow. Settings… with Cmd-, and Quit Entrelinha with Cmd-Q. No custom menu view, no custom-colored pills. System menu renders hover, pressed, separators and disabled states. Accessible status item label “Entrelinha writing assistant”.

## 4. Symbol mapping (shipping app)

Use `NSImage(systemSymbolName:accessibilityDescription:)`, symbol configurations for size/weight, and template tint from semantic NSColor. Vector icons in the PNGs are visual placeholders; verify symbol availability at deployment target and provide a familiar fallback.

| Use | SF Symbol name |
|---|---|
| Menu bar / badge | `text.badge.checkmark` (fallback `checkmark.bubble`) |
| Correction / error | `exclamationmark.circle` |
| Improvement / AI | `sparkles` |
| Local destination / privacy | `lock` / `shield.lefthalf.filled` |
| Remote destination | `globe` |
| Accept / success | `checkmark.circle` |
| Pager | `chevron.left`, `chevron.right` |
| Original to replacement | `arrow.right` |
| Undo | `arrow.uturn.backward` |
| Overview | `house` |
| Apps | `square.grid.2x2` |
| Engine | `cpu` |
| Rules | `checklist` |
| Dictionary | `book` |
| Permissions | `accessibility` |
| Add / remove | `plus`, `minus` |
| Close (when needed) | `xmark` |
| Loading | Native `NSProgressIndicator`, not a static symbol |

## 5. Control state matrix

| State | Behavior |
|---|---|
| Rest | Native bezel/material; primary action accent; secondary neutral. Do not add decoration to every label. |
| Hover | Native rollover where available, neutral subtle fill for custom pager/badge; underline hover treatment only. No layout shift. |
| Pressed | Native highlighted state; custom controls darken slightly without changing size. Trigger mutation on validated activation, not mouse-down. |
| Focus | Native focus ring via `focusRingType` or appropriate custom `drawFocusRingMask`; 2–3 pt visible accent perimeter where custom, 3:1 target against adjacent surfaces. Only card keyboard mode shows ring. |
| Disabled | Native disabled state, `isEnabled = false`, accessible state announced. Pager disabled at boundary, Add disabled for invalid input, accept/use disabled when stale or applying. |
| Selected | Native selected segment/source list/radio/check state; color not only cue (shape/check/selected trait). |
| Loading | Use indeterminate progress; never signal “no issues” before work finishes. Cancel/ignore stale asynchronous responses. |
| Error | Symbol plus concise reason and recovery action. Preserve source text, don't switch engines automatically. |
| Reduced motion/transparency | No unnecessary transition; solid material fallback with edge and contrast. Honor system settings. |

## 6. Implementation acceptance checklist

- [ ] Compile under AppKit only; no SwiftUI or web views. Replace static references with native dynamic colors, SF Pro, actual SF Symbols, real app icons and materials.
- [ ] Verify EN and pt-BR, +30% pseudo-localization, longest engine/provider labels, full multiline suggestions and rewrite scrolling.
- [ ] Test panel positioning at display edges, external displays, 1x/2x, full-screen apps, text scrolling, host light/dark and reduced transparency.
- [ ] Test Accessibility permission on/off/revoked and recheck; secure fields must never be read, marked or transmitted.
- [ ] Confirm pointer review/accept does not activate Entrelinha or move source caret except intended replacement; test explicit keyboard review, Escape and source focus restoration. VoiceOver labels, counts and disabled state must be meaningful.
- [ ] Verify no text transmission before explicit remote-engine choice and confirmation; engine changes cancel or invalidate existing responses; rewrite is on demand only.
- [ ] Verify original-target validation, accepting, ignoring, dictionary add/remove, pager, undo after success, stale/failure handling, empty state, error/retry and full alternatives.
- [ ] Measure normal-text 4.5:1 and relevant nontext 3:1 using live composited material; run Accessibility Inspector and keyboard-only flows.
- [ ] Compare native screens against static mockups for hierarchy and spacing, not pixel-identical materials or glyphs.

## 7. Apple engineering references

- [Build an AppKit app with the new design (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/310/) — native materials, source list and controls in macOS 26.
- [NSPanel](https://developer.apple.com/documentation/appkit/nspanel) — panel behavior.
- [becomesKeyOnlyIfNeeded](https://developer.apple.com/documentation/appkit/nspanel/becomeskeyonlyifneeded) and [needsPanelToBecomeKey](https://developer.apple.com/documentation/appkit/nsview/needspaneltobecomekey) — explicit keyboard focus behavior.
- [NSVisualEffectView](https://developer.apple.com/documentation/appkit/nsvisualeffectview) — material and blending.
