# umuo

<div align="center">

**macOS 向け翻訳・音声入力ツール · 無料のオープンソース · 自分のモデル API キーで使う**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Rust 共有コア · BYOK のみ · MIT ライセンス

[简体中文](../../README.md) · [English](README.en.md) · [繁體中文](README.zh-TW.md) · **日本語** · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Tiếng Việt](README.vi.md)

[公式サイト](https://umuo.app) · [ダウンロード（Apple Silicon）](https://umuo.app/download/macos) · [すべてのバージョン](https://github.com/youming-ai/umuo/releases) · [コントリビューションガイド](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## 機能

| 機能 | 既定のショートカット | 内容 |
| --- | --- | --- |
| 選択翻訳 | ⌃⌃ | 選択したテキストの訳文をポインタ横のパネルに表示 |
| 入力欄をその場で置換 | ⌥⌥ | 入力欄のテキストを訳文に置き換え |
| テキスト翻訳 | 選択なしで ⌃ を連打 | 小さなウインドウで入力して翻訳し、コピーまたは貼り戻し |
| スクリーンショット翻訳 | ⌥⌘O | 画面を範囲選択し、Apple Vision が Mac 上で認識して翻訳 |
| 音声入力 | Fn を押したまま | 話した内容を読みやすい文章に整え、入力欄に書き戻し |
| 音声翻訳 | 右 ⌘ を押し続ける | 話した内容を翻訳先の言語にして、入力欄に書き戻し |

ショートカットはすべて「設定」で変更できます。umuo は無料で、モデルはご自身の API キーで使います。有料プロバイダーの利用料はプロバイダーに直接支払います。

## インストール

Apple Silicon Mac（macOS 14 以降）で[インストーラをダウンロード](https://umuo.app/download/macos)し、`umuo-v<バージョン>.dmg` を開いて umuo を「アプリケーション」にドラッグします。

インストーラはまだ Apple の公証を受けていません。初回起動がブロックされたら、「システム設定 › プライバシーとセキュリティ」で「このまま開く」を選んでください。以降のアップデートはアプリ内で行えます。

アップデートのたびに、保存済みのキーを新しいバージョンが読み取れるよう macOS から一度許可を求められます。キーは残っているので入力し直す必要はありません。システムのダイアログで「常に許可」を選んでください。

## 使い方

1. umuo を開き、「設定 › エンジン」でプロバイダーを選んで API キーを保存します。ローカルモデルの場合はエンドポイントとモデル名を入力します。
2. 案内に従って権限を許可します：**アクセシビリティ**（テキストの取得と書き戻し）、**入力監視**（⌃⌃・⌥⌥・Fn・右 ⌘ のショートカット）。スクリーンショット翻訳には**画面収録**、音声には**マイク**も必要です。
3. 任意のアプリでテキストを選択し、Control を 2 回押します（⌃⌃）。

音声を初めて使うときは、Hugging Face から約 560 MB の文字起こしモデルをダウンロードします。文字起こしは Mac 上で行います。

[PopClip](https://www.popclip.app/)（2024.12 以降）がある場合は、`open scripts/popclip/umuo.popclipext` で拡張機能をインストールし、テキスト選択後に umuo アイコンをクリックすると翻訳できます。

## プライバシー

- モデルの API キーはシステムのキーチェーンにのみ保存されます。リクエストは Mac から設定したエンドポイントへ直接送られ、umuo のサーバーが内容やキーを受け取ることはありません。
- 音声の録音は Mac 上で文字起こしし、終わるとすぐに削除します。録音がアップロードされることはありません。整形と翻訳には設定したテキストモデルを使うため、クラウドモデルの場合は書き起こしたテキストがそのプロバイダーへ送られます。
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

[MIT](../../LICENSE)。リポジトリ全体（公式サイト `site/` を含む）が対象です。「umuo」の名称とカワウソのアイコンは MIT ライセンスの対象外です。改変版を配布する場合は別の名称とアイコンを使ってください。サードパーティの実装は [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES) に記載しています。
