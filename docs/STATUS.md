# Lyno — status

Updated: 2026-12-13 13:25 — America/Sao_Paulo

## Current work

- [ENT-042](../tasks/entrelinha/tasks.json) — Lyno name, app icon, menu glyph, previews, build and distribution paths. Private GitHub repo renamed to `marcusviniciusf/lyno`, SSH origin updated on main. Bundle ID and Keychain service retained.

## Code and validation

- Brand-only snapshot on main based on 1df3e72. Existing local onboarding and engine edits excluded. No release or deployment. External services not checked.
- Isolated snapshot: `swift test` 153 passed and `./scripts/bundle.sh release` passed. See ENT-042 for local evidence.

## Next step

- Confirm Accessibility on the new ad hoc build before editor testing. Follow [the test plan](plans/2026-12-10-test-plan.md).
