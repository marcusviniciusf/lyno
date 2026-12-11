## What

## Why

## How tested

- [ ] `swift build` (no warnings)
- [ ] `swift test`
- [ ] `scripts/bundle.sh release` + `codesign --verify --strict`
- [ ] Device/editor check, if user-visible

## Screenshots

Only Entrelinha windows or synthetic test pages. Never private conversations.

## Checklist

- [ ] User-facing strings go through `L.t(pt, en)`
- [ ] No text, secrets or API keys in logs
- [ ] Secure fields and the 4,000-character cap untouched
- [ ] Docs updated when behavior or distribution changes
