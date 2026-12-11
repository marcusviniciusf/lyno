# Compatibility

Per-editor verification. "Tested" means a real field was exercised with synthetic text; "Not verified" means no end-to-end run yet.

| App / editor | Bundle id | Underline | Card | Apply | Selection | Verdict | Last verified |
|---|---|---|---|---|---|---|---|
| TextEdit | `com.apple.TextEdit` | Yes | Yes | Yes | Yes (test Chrome only) | Tested | 2026-12-08 |
| Chrome contenteditable (test page) | `com.google.Chrome` | Yes (text-run fallback) | Yes | Yes | Yes | Tested | 2026-12-08 |
| Slack | `com.tinyspeck.slackmacgap` | Reported working by the owner; not re-verified | Yes (older build) | Yes (older build) | Not verified | Limited | 2026-12-04 |
| Notes | `com.apple.Notes` | Not verified | Not verified | Not verified | Not verified | Not verified | — |
| WhatsApp | `net.whatsapp.WhatsApp` | Not verified | Not verified | Not verified | Not verified | Not verified | — |
| Aside | `at.studio.AsideBrowser` | Not verified | Not verified | Not verified | Not verified | Not verified | — |
| ZapFast | `me.paolino.fastsapp` | Not verified | Not verified | Not verified | Not verified | Not verified | — |
| VS Code and other Electron editors | various | Not verified | Not verified | Not verified | Not verified | Not verified | — |

Notes:

- Chromium/Electron editors often return an empty rect for the editor itself; Entrelinha falls back to measuring the AXStaticText runs. That fallback is what makes Chrome work.
- Firefox is not verified; it exposes a different accessibility tree.
- Password and protected fields are always skipped, regardless of app.
- Report a new result with the App compatibility issue template.
