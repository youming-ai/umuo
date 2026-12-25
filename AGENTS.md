# umuo 项目指引

umuo 是 Apple Silicon、macOS 14+ 的菜单栏应用：文字翻译、OCR 截图翻译、语音输入。GPL-3.0 开源、纯 BYOK；正式包 7 天免费试用，之后 US$9 一次买断激活（Waffo + 官网 Worker，最多 3 台 Mac），收费版发布前已用过的 Mac 永久免费，自行编译的不限制，见 [PRD §5.12](docs/PRD.md)。账号、订阅、官方额度和 AI 网关不在产品范围内。客户端收费版要等 Waffo 恢复收款后才合入 `main`（合并即发版）。

## 按改动查阅

- **官网或 Worker**：读 [官网指引](site/AGENTS.md)，在 `site/` 用独立的 Bun 项目。
- **功能或入口**：读 [PRD](docs/PRD.md)、[实现与验收清单](docs/PRD-CONFORMANCE.md)、[开发计划](docs/IMPLEMENTATION-PLAN.md)；完成后在验收清单记下实现证据、验证结果和待真机项。
- **线程、事件或 Host 接口**：读 [架构 §2.1–2.3](docs/ARCHITECTURE.md#21-应用层与宿主)。
- **发布、签名、Sparkle、升级兼容或 Keychain 授权**：读 [发布手册](docs/release/RELEASE.md)。
- **真机或性能验收**：按 [真机走查](docs/release/NATIVE-WALKTHROUGH.md)；性能用 release 包，内存记 `footprint` 的 `phys_footprint`。
- **README**：以 [简体中文版](README.md) 为准，同步 [八个译本](docs/readme/)（与官网、App 界面同一套九种语言）。

## 实现约束

- **分层**：`apps/macos/`（Swift 6、SwiftUI、AppKit）只管系统交互；平台无关的业务逻辑在 `umuo-app`，翻译协议、Prompt 与传输在 `umuo-core`，两者须能在 Linux 上构建和测试。`umuo-ffi` 只做类型转换与导出，`umuo-bindgen` 只在构建时生成 Swift 绑定。
- **Host**：流水线经 `umuo_app::Host` 向 Swift 要 Key、前台应用和写回；同步回调不得等主线程。模型请求由 Rust 发出。
- **Key**：只存系统 Keychain；界面只读配置状态，配置、日志、历史都不记录 Key。
- **升级兼容**：保持 Bundle ID `app.umuo.desktop` 与 `umuo.app`，以沿用设置目录、Keychain 与系统授权；可执行文件名 2026-12-02 起为 `umuo`（之前是 `umuo-desktop`），旧 LaunchAgent 由 `Autostart.migrateRenamedExecutable` 在启动时改写。`settings.json` 由 Rust 读写并保留未知字段，Swift 只提交 patch。历史沿用 `history.db` 与已发布的 SQLite 迁移，旧收藏和用量表只做数据保留。
- **UI**：遵循 Apple HIG，用系统控件、语义色、文字样式和 SF Symbols，不自建 design token；唯一例外是官网的暖纸咖啡色（浮窗底色、按钮与设置强调色、阅读区次要文字），全部集中在 `Theme/Theme.swift` 的 `CoffeeColor`，增强对比度时回落系统色，不在别处写颜色值（App 级强调色只能放资源目录，见 `packaging/Assets.xcassets`，预编译为 `Assets.car` 提交，改法见 `CoffeeColor` 注释）。分组用 `Form(.grouped)` 或 `GroupBox`；非激活浮窗用 `NSPanel` + `floatingSurface`（macOS 26 Liquid Glass，旧系统回落系统材质）。外观只有跟随系统、浅色、深色，统一由 `ThemeChoice.apply` 处理；保持 VoiceOver、增强对比度与减少动态效果可用。

## 开发与验证

工具链版本以根 `package.json`、`rust-toolchain.toml` 为准（另需 Swift 6 与 macOS 26 SDK），命令也以 `package.json` 为准。

1. `bun run dev:macos` 从源码构建并启动；开发构建不注册全局快捷键，要测快捷键时先退出其他 umuo 实例，再加 `--hotkeys`。
2. 翻译逻辑改动跑 `bun run test:rust`，原生 UI 改动跑 `bun run verify:macos`，提交前跑 `bun run verify`；官网在 `site/` 单独跑 `bun run verify`。新增 CI 门禁时同步接入本机 `verify`。
3. 功能分支可用 `gh workflow run ci.yml --ref <分支>` 触发 CI，验证结果写进 PR 说明。
4. **合并即发版**：客户端改动合入 `main` 会由 Release 工作流发正式版。合并在本地完成再推送（用本地 Git 邮箱）。几个客户端 PR 尽量一起合并、一次推送，少给用户推几次更新。

## 风格与测试

- 注释与提交信息用中文，代码标识符用英文。PR 标题用英文：发版时 GitHub 按 PR 标题生成更新日志（GitHub Release 与 Sparkle 共用）。Rust 公共 API 写文档注释，过 `cargo fmt` 与 clippy；TS/JS 用 Oxlint 与 Oxfmt（`bun run lint` / `bun run format`），包管理用 Bun。
- Rust 单测与模块同文件；跨模块流水线回归与事件兼容快照在 `crates/umuo-app/tests/`。FFI 行为由 `crates/umuo-ffi/src/engine.rs` 和 `Umuo --selftest` 验证。Swift 视图模型与纯规则用 Swift Testing，官网用 Vitest。
- 测试用替身和本地桩隔离用户 Keychain、剪贴板、系统按键与真实供应商端点。
