# umuo

<div align="center">

**Übersetzen und Spracheingabe für macOS · Open Source · mit deinem eigenen API-Schlüssel**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Gemeinsamer Rust-Kern · Nur BYOK · GPL-3.0-Lizenz

[简体中文](../../README.md) · [English](README.en.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · **Deutsch** · [Español](README.es.md) · [Tiếng Việt](README.vi.md)

[Website](https://umuo.app) · [Download (Apple Silicon)](https://umuo.app/download/macos) · [Alle Versionen](https://github.com/youming-ai/umuo/releases) · [Mitwirken](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## Funktionen

| Funktion | Standardkürzel | Beschreibung |
| --- | --- | --- |
| Übersetzung der Markierung | ⌥D | Text markieren; die Übersetzung erscheint in einem Fenster neben dem Mauszeiger |
| Blitz-Ersetzen | ⇧⇧ | Ersetzt den Text im Eingabefeld direkt durch die Übersetzung |
| Eingabefenster | ⌥A | Öffnet ein kleines Fenster: eintippen, übersetzen, dann kopieren oder zurück einfügen |
| Screenshot-Übersetzung | ⌥S | Wähle einen Bildschirmbereich aus. Apple Vision erkennt den Text auf deinem Mac, dann übersetzt ihn umuo |
| Spracheingabe | Fn halten | Halte Fn beim Sprechen gedrückt. Beim Loslassen wird die Übersetzung in der Zielsprache ins ursprüngliche Eingabefeld eingefügt |

Alle Tastenkürzel lassen sich in den Einstellungen ändern. Du kannst umuo 7 Tage kostenlos testen, danach kostet es einmalig US$9 für bis zu 3 Macs; auf Macs, auf denen umuo schon vor der kostenpflichtigen Version installiert war, bleibt es kostenlos. Du kannst es auch selbst aus dem Quellcode bauen. umuo nutzt deinen eigenen API-Schlüssel, und kostenpflichtige Anbieter rechnen direkt mit dir ab.

## Installation

Lade auf einem Mac mit Apple Silicon (macOS 14+) das [Installationspaket](https://umuo.app/download/macos), öffne `umuo-v<Version>.dmg` und zieh umuo in den Ordner „Programme“.

Das Installationspaket ist von Apple notarisiert und öffnet sich ohne Umweg. Updates installierst du danach direkt in der App.

Nach jedem Update fragt macOS einmal, ob die neue Version deinen gespeicherten Schlüssel lesen darf. Der Schlüssel ist noch da, du musst ihn nicht neu eingeben; wähle im Systemdialog „Immer erlauben“.

## Erste Schritte

1. Öffne umuo, wähle unter Einstellungen › Engines einen Anbieter und speichere deinen API-Schlüssel. Für ein lokales Modell gibst du Endpunkt und Modellnamen ein.
2. Erteile die Berechtigungen wie angeleitet: **Bedienungshilfen** (Text lesen und zurückschreiben) und **Eingabeüberwachung** (zweimal Shift drücken, Fn halten). Die Screenshot-Übersetzung braucht zusätzlich **Bildschirmaufnahme**, die Spracheingabe das **Mikrofon**.
3. Markiere in einer beliebigen App Text und drück Option+D (⌥D).

Bei der ersten Spracheingabe lädt umuo ein Transkriptionsmodell von Hugging Face; die Transkription läuft danach auf deinem Mac.

Ist [PopClip](https://www.popclip.app/) (2024.12+) installiert, führe `open scripts/popclip/umuo.popclipext` aus, um die Erweiterung zu installieren. Danach markierst du Text und klickst auf das umuo-Symbol.

## Datenschutz

- API-Schlüssel liegen nur im Schlüsselbund des Systems. Anfragen gehen direkt von deinem Mac an den Endpunkt, den du eingerichtet hast; die Server von umuo sehen weder deine Inhalte noch deinen Schlüssel.
- Sprachaufnahmen werden auf deinem Mac transkribiert und sofort danach gelöscht; das Audio wird nie hochgeladen. Die Übersetzung nutzt das von dir eingerichtete Textmodell – bei einem Cloud-Modell geht der transkribierte Text an diesen Anbieter.
- Der Übersetzungsverlauf bleibt auf deinem Mac; du kannst ihn durchsuchen, Einträge löschen, eine Aufbewahrungsdauer festlegen oder ihn ganz abschalten.
- Inhaltstelemetrie ist standardmäßig aus.

## Aus dem Quellcode bauen

Du brauchst einen Mac mit Apple Silicon, macOS 14+, Xcode 26 (oder die Command Line Tools mit dem macOS 26 SDK), [rustup](https://rustup.rs) und [Bun](https://bun.sh). Die Versionen legen `rust-toolchain.toml` und `package.json` fest.

```bash
bun install
bun run dev:macos              # Client bauen und starten (Entwicklungs-Builds registrieren keine globalen Kürzel)
bun run dev:macos --hotkeys    # mit Tastenkürzeln; vorher andere umuo-Instanzen beenden
bun run verify                 # vollständige Prüfung vor dem Commit, wie in der CI
```

Weitere Befehle stehen in `package.json`. Der Code liegt in [`apps/macos/`](../../apps/macos/) (nativer Client), [`crates/`](../../crates/) (Rust-Kern) und [`site/`](../../site/README.md) (Website). Anforderungen, Architektur und Release-Handbuch findest du in der [Projektdokumentation](../README.md).

## Mitwirken

Issues und Pull Requests sind willkommen; den Ablauf beschreibt die [Anleitung zum Mitwirken](../../CONTRIBUTING.md). Sicherheitslücken meldest du bitte über den [vertraulichen Kanal](../../SECURITY.md).

## Lizenz

[GPL-3.0](../../LICENSE), gilt für das gesamte Repository (einschließlich der Website in `site/`). Der Name „umuo“ und das Otter-Symbol fallen nicht unter die GPL-3.0-Lizenz: Wenn du eine veränderte Version verbreitest, verwende einen anderen Namen und ein anderes Symbol. Code von Drittanbietern ist in [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES) aufgeführt.
