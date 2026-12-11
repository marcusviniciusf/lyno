# Security

## Threat model

- Entrelinha reads the focused text field through the macOS Accessibility API. Text is reviewed locally first; only the engine the user chose can receive it.
- Password fields and protected content are skipped before any read or engine call. Secure subroles and `AXProtectedContent` are checked on every poll.
- API keys are stored in the macOS Keychain. They are never written to UserDefaults, logs, traces or source, and never echoed back in Settings.
- Remote engines require HTTPS. Plain HTTP is accepted only for loopback hosts (`localhost`, `127.0.0.1`, `::1`). Redirects are refused so credentials cannot follow them to another host.
- Diagnostic logs contain only roles, lengths, counts, status codes and engine kinds. Reviewed text is never logged.

## Reporting a vulnerability

Use GitHub's private vulnerability reporting on this repository (Security → Report a vulnerability). Do not open a public issue for a vulnerability, and do not include personal text, API keys or screenshots of private conversations.

Expect an initial reply within a few days. There is no bug bounty.
