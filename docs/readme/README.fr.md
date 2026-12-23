# umuo

<div align="center">

**Traduction et expression vocale pour macOS · Open source · Avec votre propre clé de modèle**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Cœur partagé en Rust · BYOK uniquement · Licence GPL-3.0

[简体中文](../../README.md) · [English](README.en.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Français** · [Deutsch](README.de.md) · [Español](README.es.md) · [Tiếng Việt](README.vi.md)

[Site web](https://umuo.app) · [Télécharger (Apple Silicon)](https://umuo.app/download/macos) · [Toutes les versions](https://github.com/youming-ai/umuo/releases) · [Guide de contribution](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## Fonctionnalités

| Fonction | Raccourci par défaut | Description |
| --- | --- | --- |
| Traduction de la sélection | ⌥D | Sélectionnez du texte : la traduction s’affiche dans un panneau près du pointeur |
| Remplacement éclair | ⇧⇧ | Remplace directement le texte du champ par sa traduction |
| Fenêtre de saisie | ⌥A | Ouvre une petite fenêtre : tapez, traduisez, puis copiez ou recollez |
| Capture d’écran | ⌥S | Sélectionnez une zone de l’écran : Apple Vision lit le texte sur votre Mac, puis umuo le traduit |
| Dictée | Maintenir Fn | Parlez en maintenant Fn enfoncée, puis relâchez la touche pour insérer la traduction dans la langue cible dans le champ d’origine |

Tous les raccourcis se modifient dans les Réglages. umuo s’essaie gratuitement pendant 7 jours, puis coûte 9 US$ en une seule fois, pour 3 Mac au maximum ; les Mac où umuo était installé avant la sortie de la version payante peuvent continuer à l’utiliser gratuitement. Vous pouvez aussi le compiler vous-même depuis les sources. Il utilise votre propre clé de modèle, et les fournisseurs payants vous facturent directement.

## Installation

Sur un Mac Apple Silicon (macOS 14+), [téléchargez l’installeur](https://umuo.app/download/macos), ouvrez `umuo-v<version>.dmg` et glissez umuo dans le dossier Applications.

L’installeur est notarisé par Apple et s’ouvre normalement. Ensuite, mettez à jour depuis l’app.

Après chaque mise à jour, macOS vous demande une fois d’autoriser la nouvelle version à lire votre clé enregistrée. La clé est toujours là, inutile de la ressaisir : choisissez « Toujours autoriser » dans la fenêtre du système.

## Prise en main

1. Ouvrez umuo, choisissez un fournisseur dans Réglages › Moteurs et enregistrez votre clé API. Pour un modèle local, saisissez le point de terminaison et le nom du modèle.
2. Accordez les autorisations demandées : **Accessibilité** (lecture et réécriture du texte) et **Surveillance de l’entrée** (appui double sur Maj, appui prolongé sur Fn). La capture d’écran requiert aussi **Enregistrement de l’écran**, et la voix le **Micro**.
3. Sélectionnez du texte dans n’importe quelle app et appuyez sur Option+D (⌥D).

À la première utilisation de la voix, umuo télécharge depuis Hugging Face un modèle de transcription local.

Si [PopClip](https://www.popclip.app/) (2024.12+) est installé, lancez `open scripts/popclip/umuo.popclipext` pour installer l’extension, puis cliquez sur l’icône umuo après avoir sélectionné du texte.

## Confidentialité

- Les clés de modèle sont stockées uniquement dans le Trousseau du système ; les requêtes partent directement de votre Mac vers le point de terminaison configuré, et les serveurs d’umuo ne voient jamais ni vos contenus ni vos clés.
- Les enregistrements vocaux sont transcrits sur votre Mac puis supprimés aussitôt ; l’audio n’est jamais envoyé. La traduction utilise le modèle de texte que vous avez configuré : avec un modèle cloud, le texte transcrit est envoyé à ce fournisseur.
- L’historique des traductions reste sur votre Mac : vous pouvez y rechercher, supprimer des entrées, fixer une durée de conservation ou le désactiver.
- Aucune télémétrie du contenu par défaut.

## Compiler depuis les sources

Il vous faut un Mac Apple Silicon, macOS 14+, Xcode 26 (ou les Command Line Tools avec le SDK macOS 26), [rustup](https://rustup.rs) et [Bun](https://bun.sh). Les versions sont fixées par `rust-toolchain.toml` et `package.json`.

```bash
bun install
bun run dev:macos              # compile et lance le client (les builds de dev n'enregistrent pas les raccourcis globaux)
bun run dev:macos --hotkeys    # avec les raccourcis ; quittez d'abord les autres instances d'umuo
bun run verify                 # vérification complète avant commit, identique à la CI
```

Les autres commandes sont dans `package.json`. Le code se trouve dans [`apps/macos/`](../../apps/macos/) (client natif), [`crates/`](../../crates/) (cœur Rust) et [`site/`](../../site/README.md) (site web). Exigences, architecture et manuel de publication : voir la [documentation du projet](../README.md).

## Contribuer

Issues et pull requests sont les bienvenues ; la marche à suivre est dans le [guide de contribution](../../CONTRIBUTING.md). Signalez les failles de sécurité par le [canal privé](../../SECURITY.md).

## Licence

[GPL-3.0](../../LICENSE), pour tout le dépôt (y compris le site `site/`). Le nom « umuo » et l’icône de la loutre ne sont pas couverts par la licence GPL-3.0 : si vous distribuez une version modifiée, utilisez un autre nom et une autre icône. Le code tiers est répertorié dans [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES).
