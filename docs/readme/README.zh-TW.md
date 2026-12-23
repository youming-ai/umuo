# umuo

<div align="center">

**macOS 翻譯與語音表達工具 · 開源 · 自備模型金鑰**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Rust 共用核心 · 純 BYOK · GPL-3.0 開源

[简体中文](../../README.md) · [English](README.en.md) · **繁體中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Tiếng Việt](README.vi.md)

[官網](https://umuo.app) · [下載（Apple Silicon）](https://umuo.app/download/macos) · [所有版本](https://github.com/youming-ai/umuo/releases) · [貢獻指南](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## 功能

| 功能 | 預設快捷鍵 | 說明 |
| --- | --- | --- |
| 劃詞翻譯 | ⌥D | 選取文字，譯文出現在滑鼠旁的浮窗 |
| 閃電替換 | ⇧⇧ | 把輸入框裡的文字直接換成譯文 |
| 輸入翻譯 | ⌥A | 開啟小視窗，輸入後翻譯，可複製或貼回 |
| 截圖翻譯 | ⌥S | 框選螢幕上的區域，Apple Vision 會在本機辨識文字，再翻譯 |
| 語音輸入 | 按住 Fn | 按住 Fn 說話，放開後譯成目標語言並填入原輸入欄位 |

快捷鍵都可在「設定」裡修改。umuo 可免費試用 7 天，之後 US$9 一次買斷，最多 3 台 Mac；在收費版發布前已安裝 umuo 的 Mac 可繼續免費使用。也可以自行從原始碼編譯。模型用你自己的金鑰，付費模型的用量由供應商直接計費。

## 安裝

在 Apple Silicon Mac（macOS 14+）上[下載安裝檔](https://umuo.app/download/macos)，開啟 `umuo-v<版本>.dmg`，把 umuo 拖進「應用程式」。

安裝檔經 Apple 公證，可以直接打開。之後在 App 內更新即可。

每次更新後，macOS 會請你授權一次新版本讀取已儲存的金鑰。金鑰仍在，不用重填，在系統彈窗裡選「永遠允許」。

## 開始使用

1. 開啟 umuo，在「設定 › 引擎」選擇供應商並儲存 API 金鑰；本機模型請填端點與模型名稱。
2. 依引導授予權限：**輔助使用**（取詞與寫回）、**輸入監控**（連按 Shift、按住 Fn）。截圖翻譯另需**螢幕錄製**，語音另需**麥克風**。
3. 在任一 App 裡選取文字，按 Option+D（⌥D）。

首次使用語音時會從 Hugging Face 下載本機轉寫模型。

裝有 [PopClip](https://www.popclip.app/)（2024.12+）時，執行 `open scripts/popclip/umuo.popclipext` 安裝擴充功能，選取文字後點 umuo 圖示即可翻譯。

## 隱私

- 模型金鑰只存系統鑰匙圈；請求從本機直連你設定的端點，umuo 的伺服器收不到你的內容和金鑰。
- 語音錄音在本機轉寫，轉寫完立即刪除，錄音不會上傳。翻譯用你設定的文字模型，使用雲端模型時轉寫出的文字會傳送給該供應商。
- 翻譯歷史存在本機，可搜尋、刪除、設定保留天數或完全關閉。
- 預設不開啟內容遙測。

## 從原始碼建置

需要 Apple Silicon Mac、macOS 14+、Xcode 26（或含 macOS 26 SDK 的 Command Line Tools）、[rustup](https://rustup.rs) 與 [Bun](https://bun.sh)。版本以 `rust-toolchain.toml` 和 `package.json` 為準。

```bash
bun install
bun run dev:macos              # 建置並啟動用戶端（開發建置預設不註冊全域快捷鍵）
bun run dev:macos --hotkeys    # 需要快捷鍵時，先結束其他 umuo 實例
bun run verify                 # 提交前的完整檢查，與 CI 一致
```

其餘指令見 `package.json`。程式碼在 [`apps/macos/`](../../apps/macos/)（原生用戶端）、[`crates/`](../../crates/)（Rust 核心）和 [`site/`](../../site/README.md)（官網）。需求、架構和發布手冊見[專案文件](../README.md)。

## 參與貢獻

歡迎提交 Issue 或 Pull Request，流程見[貢獻指南](../../CONTRIBUTING.md)。安全漏洞請走[私密回報管道](../../SECURITY.md)。

## 授權

[GPL-3.0](../../LICENSE)，涵蓋整個儲存庫（含官網 `site/`）。「umuo」名稱與水獺圖示不隨 GPL-3.0 授權：散布修改版請改用其他名稱與圖示。第三方實作見 [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES)。
