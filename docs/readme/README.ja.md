# umuo

<div align="center">

**macOS 向け翻訳・音声入力ツール · オープンソース · 自分のモデル API キーで使う**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Rust 共有コア · BYOK のみ · GPL-3.0 ライセンス

[简体中文](../../README.md) · [English](README.en.md) · [繁體中文](README.zh-TW.md) · **日本語** · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Tiếng Việt](README.vi.md)

[公式サイト](https://umuo.app) · [ダウンロード（Apple Silicon）](https://umuo.app/download/macos) · [すべてのバージョン](https://github.com/youming-ai/umuo/releases) · [コントリビューションガイド](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## 機能

| 機能 | 既定のショートカット | 内容 |
| --- | --- | --- |
| 選択翻訳 | ⌥D | 選択したテキストの訳文をポインタ横のパネルに表示 |
| 瞬間置換 | ⇧⇧ | 入力欄のテキストを訳文に置き換え |
| テキスト翻訳 | ⌥A | 小さなウインドウで入力して翻訳し、コピーまたは貼り戻し |
| スクリーンショット翻訳 | ⌥S | 画面の範囲を選ぶと、Apple Vision が Mac 上で文字を認識し、umuo が翻訳 |
| 音声入力 | Fn を押したまま | Fn を押したまま話し、離すと翻訳先の言語の訳文が元の入力欄に入る |

ショートカットはすべて「設定」で変更できます。umuo は 7 日間無料で試せ、その後は US$9 の買い切りで Mac 3 台まで使えます。有料版の公開前に umuo をインストールしていた Mac では、引き続き無料で使えます。ソースから自分でビルドすることもできます。モデルはご自身の API キーで使い、有料プロバイダーの利用料はプロバイダーに直接支払います。

## インストール

Apple Silicon Mac（macOS 14 以降）で[インストーラをダウンロード](https://umuo.app/download/macos)し、`umuo-v<バージョン>.dmg` を開いて umuo を「アプリケーション」にドラッグします。

インストーラは Apple の公証済みなので、そのまま開けます。以降のアップデートはアプリ内で行えます。

アップデートのたびに、保存済みのキーを新しいバージョンが読み取れるよう macOS から一度許可を求められます。キーは残っているので入力し直す必要はありません。システムのダイアログで「常に許可」を選んでください。

## 使い方

1. umuo を開き、「設定 › エンジン」でプロバイダーを選んで API キーを保存します。ローカルモデルの場合はエンドポイントとモデル名を入力します。
2. 案内に従って権限を許可します：**アクセシビリティ**（テキストの取得と書き戻し）、**入力監視**（Shift の連打、Fn の長押し）。スクリーンショット翻訳には**画面収録**、音声には**マイク**も必要です。
3. 任意のアプリでテキストを選択し、Option+D（⌥D）を押します。

音声を初めて使うときは、Hugging Face から文字起こしモデルをダウンロードします。文字起こしは Mac 上で行います。

[PopClip](https://www.popclip.app/)（2024.12 以降）がある場合は、`open scripts/popclip/umuo.popclipext` で拡張機能をインストールし、テキスト選択後に umuo アイコンをクリックすると翻訳できます。

## プライバシー

- モデルの API キーはシステムのキーチェーンにのみ保存されます。リクエストは Mac から設定したエンドポイントへ直接送られ、umuo のサーバーが内容やキーを受け取ることはありません。
- 音声の録音は Mac 上で文字起こしし、終わるとすぐに削除します。録音がアップロードされることはありません。翻訳には設定したテキストモデルを使うため、クラウドモデルの場合は書き起こしたテキストがそのプロバイダーへ送られます。
- 翻訳履歴は Mac 内に保存され、検索・削除・保存期間の設定・無効化ができます。
- コンテンツのテレメトリーは既定でオフです。

## ソースからビルド

Apple Silicon Mac、macOS 14 以降、Xcode 26（または macOS 26 SDK を含む Command Line Tools）、[rustup](https://rustup.rs)、[Bun](https://bun.sh) が必要です。バージョンは `rust-toolchain.toml` と `package.json` に従います。

```bash
bun install
bun run dev:macos              # クライアントをビルドして起動（開発ビルドはグローバルショートカットを登録しない）
bun run dev:macos --hotkeys    # ショートカットが必要なとき。先に他の umuo を終了する
bun run verify                 # コミット前の完全チェック（CI と同じ）
```

その他のコマンドは `package.json` を参照してください。コードは [`apps/macos/`](../../apps/macos/)（ネイティブクライアント）、[`crates/`](../../crates/)（Rust コア）、[`site/`](../../site/README.md)（公式サイト）にあります。要件・アーキテクチャ・リリース手順は[プロジェクトドキュメント](../README.md)へ。

## コントリビューション

Issue や Pull Request を歓迎します。手順は[コントリビューションガイド](../../CONTRIBUTING.md)を参照してください。脆弱性は[非公開の報告窓口](../../SECURITY.md)からお知らせください。

## ライセンス

[GPL-3.0](../../LICENSE)。リポジトリ全体（公式サイト `site/` を含む）が対象です。「umuo」の名称とカワウソのアイコンは GPL-3.0 ライセンスの対象外です。改変版を配布する場合は別の名称とアイコンを使ってください。サードパーティの実装は [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES) に記載しています。
