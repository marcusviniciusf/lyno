# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- SwiftPM package with `EntrelinhaCore` (no AppKit) and `EntrelinhaApp`.
- Core suggestion contract with prefix/original/suffix anchors, offset rebasing, sentence-scoped ignore hashes and a personal dictionary.
- PT/EN rule engine with six tested rules.
- Apple Intelligence engine (guided generation, greedy sampling, flagged-word pass) and OpenAI-compatible engine (HTTPS or loopback, Keychain keys, blocked redirects, `response_format` retry).
- Selection card: fix the whole selection with "Apply all", or rewrite it.
- Local-first pipeline: macOS spelling and rules render before the AI answer; tentative guesses are replaced by AI fixes.
- Redesigned Settings window, onboarding, launch at login and global shortcuts.
- Self-signed signing identity script and a tag-triggered release workflow (zip, dmg, checksums, draft release).
- English documentation, security policy, contribution templates and compatibility matrix.

### Changed

- Review card now uses two tabs (Correct, Rewrite); the optional Clarity tab is off by default.
- Default apps for new installs are TextEdit, Notes and Slack.
- Test hooks only compile in debug builds.

### Removed

- The "Improve" category, the old HTML-only settings preview and internal agent notes.

## [0.1.0]

First tagged release. Reserved.
