# umuo

<div align="center">

**macOS 翻译与语音表达工具 · 开源 · 自带模型 Key**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Rust 共享核心 · 纯 BYOK · GPL-3.0 开源

**简体中文** · [English](docs/readme/README.en.md) · [繁體中文](docs/readme/README.zh-TW.md) · [日本語](docs/readme/README.ja.md) · [한국어](docs/readme/README.ko.md) · [Français](docs/readme/README.fr.md) · [Deutsch](docs/readme/README.de.md) · [Español](docs/readme/README.es.md) · [Tiếng Việt](docs/readme/README.vi.md)

[官网](https://umuo.app) · [下载（Apple Silicon）](https://umuo.app/download/macos) · [所有版本](https://github.com/youming-ai/umuo/releases) · [贡献指南](CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## 功能

| 功能 | 默认快捷键 | 说明 |
| --- | --- | --- |
| 划词翻译 | ⌥D | 选中文字，译文出现在鼠标旁的浮窗 |
| 闪电替换 | ⇧⇧ | 把输入框里的文字直接换成译文 |
| 输入翻译 | ⌥A | 打开小窗，输入后翻译，可复制或粘回 |
| 截图翻译 | ⌥S | 框选屏幕上的区域，Apple Vision 会在本机识别文字，再翻译 |
| 语音输入 | 按住 Fn | 按住 Fn 说话，松开后译成目标语言并填入原输入框 |

快捷键都可在「设置」里修改。umuo 可免费试用 7 天，之后 US$9 一次买断，最多 3 台 Mac；在收费版发布前已安装 umuo 的 Mac 可继续免费使用。也可以自行从源码编译。模型用你自己的 Key，付费模型的用量由供应商直接计费。

## 安装

在 Apple Silicon Mac（macOS 14+）上[下载安装包](https://umuo.app/download/macos)，打开 `umuo-v<版本>.dmg`，把 umuo 拖进「应用程序」。

安装包经 Apple 公证，可以直接打开。之后在 App 内更新即可。

每次更新后，macOS 会请你授权一次新版本读取已保存的 Key。Key 仍在，不用重填，在系统弹窗里选「始终允许」。

## 开始使用

1. 打开 umuo，在「设置 › 引擎」选择供应商并保存 API Key；本地模型填端点与模型名。
2. 按引导授予权限：**辅助功能**（取词与写回）、**输入监控**（双击 Shift、按住 Fn）。截图翻译另需**屏幕录制**，语音另需**麦克风**。
3. 在任意 App 里选中文字，按 Option+D（⌥D）。

首次使用语音时会从 Hugging Face 下载本机转写模型。

装有 [PopClip](https://www.popclip.app/)（2024.12+）时，运行 `open scripts/popclip/umuo.popclipext` 安装扩展，选中文字后点 umuo 图标即可翻译。

## 隐私

- 模型 Key 只存系统 Keychain；请求从本机直连你配置的端点，umuo 的服务器收不到你的内容和 Key。
- 语音录音在本机转写，转写完立即删除，录音不会上传。翻译用你配置的文字模型，用云端模型时转写出的文字会发给该供应商。
- 翻译历史存在本机，可搜索、删除、设置保留天数或完全关闭。
- 默认不开启内容遥测。

## 从源码构建

需要 Apple Silicon Mac、macOS 14+、Xcode 26（或带 macOS 26 SDK 的 Command Line Tools）、[rustup](https://rustup.rs) 与 [Bun](https://bun.sh)。版本以 `rust-toolchain.toml` 和 `package.json` 为准。

```bash
bun install
bun run dev:macos              # 构建并启动客户端（开发构建默认不注册全局快捷键）
bun run dev:macos --hotkeys    # 需要快捷键时，先退出其他 umuo 实例
bun run verify                 # 提交前的完整检查，与 CI 一致
```

其余命令见 `package.json`。代码在 [`apps/macos/`](apps/macos/)（原生客户端）、[`crates/`](crates/)（Rust 核心）和 [`site/`](site/README.md)（官网）。需求、架构和发布手册见[项目文档](docs/README.md)。

## 参与贡献

欢迎提交 Issue 或 Pull Request，流程见[贡献指南](CONTRIBUTING.md)。安全漏洞请走[私密报告渠道](SECURITY.md)。

## 许可

[GPL-3.0](LICENSE)，覆盖整个仓库（含官网 `site/`）。「umuo」名称与水獭图标不随 GPL-3.0 授权：分发修改版请换用其他名称与图标。第三方实现见 [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES)。
