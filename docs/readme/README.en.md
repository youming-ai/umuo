# umuo

<div align="center">

**An open-source macOS translator: translate in place, select-to-translate, screenshot OCR and voice input — with your own API key.**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Shared Rust core · BYOK only · GPL-3.0 licensed

[简体中文](../../README.md) · **English** · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Tiếng Việt](README.vi.md)

[Website](https://umuo.app) · [Download (Apple Silicon)](https://umuo.app/download/macos) · [All releases](https://github.com/youming-ai/umuo/releases) · [Contributing](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## Features

| Feature | Default shortcut | What it does |
| --- | --- | --- |
| Translate selection | ⌥D | Select text; the translation appears in a panel next to the pointer |
| Lightning Replace | ⇧⇧ | Replaces the text in the current field with its translation |
| Text Translation | ⌥A | Opens a small window: type, translate, then copy or paste back |
| Screenshot translation | ⌥S | Select an area of the screen. Apple Vision reads the text on your Mac before umuo translates it |
| Dictate & Translate | Hold Fn | Speak while holding Fn, then release it to insert the translation into the same field |

All shortcuts can be changed in Settings. umuo is free to try for 7 days, then a one-time US$9 for up to 3 Macs; Macs that had umuo installed before the paid version was released can keep using it for free. You can also build it from source yourself. It uses your own model API key, and paid providers bill you directly.

## Install

On an Apple Silicon Mac (macOS 14+), [download the installer](https://umuo.app/download/macos), open `umuo-v<version>.dmg` and drag umuo to Applications.

The installer is notarized by Apple, so it opens normally. After that, update from inside the app.

After each update, macOS asks you once to let the new version read your saved key. The key is still there, so you don’t need to enter it again; choose “Always Allow” in the system prompt.

## Getting started

1. Open umuo, pick a provider in Settings › Engines and save your API key. For a local model, enter the endpoint and model name.
2. Grant permissions as guided: **Accessibility** (reading and writing text) and **Input Monitoring** (double-tap Shift and hold Fn). Screenshot translation also needs **Screen Recording**, and voice needs the **Microphone**.
3. Select text in any app and press Option+D (⌥D).

The first time you use voice, umuo downloads a speech model from Hugging Face; transcription then runs on your Mac.

With [PopClip](https://www.popclip.app/) (2024.12+) installed, run `open scripts/popclip/umuo.popclipext` to install the extension, then click the umuo icon after selecting text.

## Privacy

- Model API keys are stored only in the system Keychain. Requests go straight from your Mac to the endpoint you configured; umuo’s servers never see your content or your key.
- Voice recordings are transcribed on your Mac and deleted right after; the audio is never uploaded. Translation uses the text model you configured, so with a cloud model the transcribed text is sent to that provider.
- Translation history stays on your Mac; you can search it, delete entries, set a retention period or turn it off.
- Content telemetry is off by default.

## Build from source

You need an Apple Silicon Mac, macOS 14+, Xcode 26 (or Command Line Tools with the macOS 26 SDK), [rustup](https://rustup.rs) and [Bun](https://bun.sh). Versions are pinned by `rust-toolchain.toml` and `package.json`.

```bash
bun install
bun run dev:macos              # build and launch the client (dev builds skip global shortcuts)
bun run dev:macos --hotkeys    # with shortcuts; quit other umuo instances first
bun run verify                 # full pre-commit check, same as CI
```

Other commands are in `package.json`. The code lives in [`apps/macos/`](../../apps/macos/) (native client), [`crates/`](../../crates/) (Rust core) and [`site/`](../../site/README.md) (website). Requirements, architecture and the release handbook are in the [project docs](../README.md).

## Contributing

Issues and pull requests are welcome; see the [contributing guide](../../CONTRIBUTING.md). Report security issues through the [private channel](../../SECURITY.md).

## License

[GPL-3.0](../../LICENSE), covering the whole repository (including the `site/` website). The “umuo” name and otter icon are not covered by the GPL-3.0 license: if you distribute a modified version, use a different name and icon. Third-party code is listed in [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES).
