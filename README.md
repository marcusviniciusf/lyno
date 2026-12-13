<p align="center">
  <img src="assets/Lyno.png" width="104" alt="">
</p>
<h1 align="center">Lyno</h1>
<p align="center">
  <strong>Check your writing in English and Brazilian Portuguese, right where you type.</strong><br>
  A native Mac menu bar app with local spelling and grammar checks and optional AI rewrites.
</p>
<p align="center">
  <a href="https://github.com/marcusviniciusf/lyno/releases/tag/preview-0.1.0"><img alt="Public preview 0.1.0" src="https://img.shields.io/badge/preview-0.1.0-7655eb"></a>
  <a href="#install"><img alt="macOS 14 or later" src="https://img.shields.io/badge/macOS-14%2B-252537?logo=apple&amp;logoColor=white"></a>
  <a href="https://github.com/marcusviniciusf/homebrew-tap/blob/main/Casks/lyno.rb"><img alt="Homebrew cask" src="https://img.shields.io/badge/Homebrew-cask-fbb040?logo=homebrew&amp;logoColor=white"></a>
  <a href="https://github.com/marcusviniciusf/lyno/actions/workflows/ci.yml"><img alt="Build and tests" src="https://github.com/marcusviniciusf/lyno/actions/workflows/ci.yml/badge.svg?branch=main"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-21866c"></a>
</p>
<p align="center">
  <a href="#install">Install</a> · <a href="#choose-an-engine">Choose an engine</a> · <a href="docs/COMPATIBILITY.md">Editor support</a> · <a href="#contribute">Contribute</a> · <a href="README.pt-BR.md">Português do Brasil</a>
</p>

<p align="center">
  <img src="docs/images/correction.png" width="47%" alt="Lyno suggests replacing teh with the. Accept, ignore or fix all three issues.">
  <img src="docs/images/rewrite.png" width="47%" alt="Three ways to say the draft is ready, with a Use button beside each option.">
</p>

Lyno underlines mistakes in supported text fields. Open a suggestion to **accept or ignore** it. If you change your mind, use **Undo**. Select a sentence to compare clear, concise and professional rewrites. You decide what goes back into the editor.

## Install

**macOS 14+** · Apple Silicon and Intel · [Public preview 0.1.0](https://github.com/marcusviniciusf/lyno/releases/tag/preview-0.1.0)

```sh
brew install --cask marcusviniciusf/tap/lyno
```

Prefer a manual install? [Download Lyno-0.1.0.zip](https://github.com/marcusviniciusf/lyno/releases/download/preview-0.1.0/Lyno-0.1.0.zip), compare its SHA-256 with the [published checksum](https://github.com/marcusviniciusf/lyno/releases/download/preview-0.1.0/checksums.txt), unzip it and move **Lyno.app** to Applications.

> [!IMPORTANT]
> This preview is ad hoc signed and **not notarized**. If macOS blocks the first launch, verify the download and review the notice in **System Settings → Privacy & Security** before choosing **Open Anyway**. The universal build includes Intel support, but testing has been on Apple Silicon.

### Try it in TextEdit

1. Open Lyno and grant **Accessibility** access when prompted. Lyno uses this permission to read the focused field and apply changes you accept.
2. Enable **TextEdit** under **Settings → Apps**. Choose **Local only** under **Settings → Engine** to try it without an account.
3. In a new TextEdit document, type `I has finished the draft.` Open the suggestion and replace **has** with **have**. Try `A gente terminamos o rascunho.` in Portuguese.

TextEdit and a Chrome test page have been exercised end to end. Slack support is limited. Check the [editor compatibility table](docs/COMPATIBILITY.md) before relying on Lyno in another app.

| Default shortcut | Action |
| --- | --- |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>E</kbd> | Open suggestions |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>R</kbd> | Rewrite the selection with the configured AI engine |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>P</kbd> | Pause or resume review |

Change shortcuts in **Settings → Shortcuts**. You can also add names to your dictionary, disable individual rules or pause review from the menu bar.

## Choose an engine

Local spelling and rules run first. **You don't need OpenCode or an API key for basic corrections.** For rewrites, choose an AI engine in **Settings → Engine**.

| Choose | Best for | Where the text goes |
| --- | --- | --- |
| **Local only** | Spelling and grammar rules without AI | Your Mac |
| **Apple Intelligence** | On-device AI on a supported Mac with Apple Intelligence enabled and macOS 26+ | Your Mac |
| **OpenAI-compatible API** | Your own provider key or a local server such as Ollama or LM Studio | The endpoint you configure |
| **OpenCode** | An existing OpenCode setup | The provider and model selected in OpenCode |

### Bring your own API key

1. Select **OpenAI-compatible API**. Choose a preset such as OpenRouter or Groq, or enter a base URL that supports Chat Completions.
2. Enter a model ID available to your account and the key for that provider. Confirm the host before testing.
3. Click **Check** to send a sample sentence. If it succeeds, click **Save**. Your provider may charge for requests.

<details>
<summary>See the API settings with an example endpoint</summary>

<img src="docs/images/engine.png" alt="Lyno settings showing a custom API base URL, model, empty key field, Check and Save" width="640">

</details>

## Privacy

- Lyno checks the focused field in apps you enable. It skips password fields, protected content and fields longer than 4,000 UTF-16 units. Enabling a browser enables review across sites in that browser.
- A remote engine can receive text **while you type**. For local checks only, select **Local only** and leave the optional LanguageTool integration off. LanguageTool uses its own server setting.
- API keys are stored in the macOS Keychain. The API client requires HTTPS for remote hosts and refuses redirects. A local server may forward requests depending on its configuration.
- Lyno has no analytics. Update checks are opt-in. See the [security policy](SECURITY.md) to report a vulnerability privately.

## Contribute

A reproducible editor issue is especially helpful. Include the macOS and app versions, a short **fictional** sentence, what you expected and what happened. Please leave real messages and API keys out of reports.

[Report a bug](https://github.com/marcusviniciusf/lyno/issues/new?template=bug.yml) · [Share an editor test](https://github.com/marcusviniciusf/lyno/issues/new?template=app-compatibility.yml) · [Request a feature](https://github.com/marcusviniciusf/lyno/issues/new?template=feature.yml)

### Build from source

On macOS with Xcode or Command Line Tools installed, run

```sh
git clone https://github.com/marcusviniciusf/lyno.git
cd lyno
swift test
./scripts/bundle.sh release
open work/Lyno.app
```

SwiftPM resolves KeyboardShortcuts. An ad hoc rebuild may require renewed Accessibility access. See [Contributing](CONTRIBUTING.md) for local signing and pull request guidelines.

The native interface and editor integration live in [EntrelinhaApp](Sources/EntrelinhaApp). The [core library](Sources/EntrelinhaCore) contains the review contract and language rules, with [tests](Tests/EntrelinhaCoreTests). The module names predate the Lyno rename.

[Roadmap](docs/ROADMAP.md) · [Product requirements](PRD.md) · [Design](DESIGN.md) · [Project status](docs/STATUS.md) · [MIT license](LICENSE)
