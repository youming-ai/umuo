# 跨平台方案：全部改用 Rust + Rune

> 状态：提案，2026-12-03。尚未写入 [PRD](PRD.md)；采纳前 PRD §1、§3 的「仅 macOS 14+、Apple Silicon、不扩展其他平台」与 [AGENTS.md](../AGENTS.md) 的 UI 约束保持有效。

## 1. 结论

umuo 扩展到 Windows，macOS 与 Windows 共用一套 Rust 代码：界面用 [Rune](https://github.com/anomalyco/rune)（GPU 自绘的 Rust UI 框架），系统集成按平台写在 Rust 模块里，macOS 也从 SwiftUI 迁出。迁移完成后删除 `apps/macos/`、`umuo-ffi` 与 `umuo-bindgen`。

Linux 不做通用支持，只在 Windows 之后做 [Omarchy](https://omarchy.org)（Arch + Hyprland）一个目标，见 §5。其他发行版与桌面（GNOME、KDE、X11）不出包、不承诺。

依据是 [Hex](https://github.com/anomalyco/hex)（OpenCode 的本地语音输入，MIT）：它用同一套 Rust + Rune 代码在 macOS、Windows、Linux 正式发布，做的事与 umuo 语音输入相同——全局按住修饰键、非激活浮层、读其他应用、粘贴回原输入框，本地转写同样用 transcribe.cpp 0.4.1。这证明本方案在 macOS 与 Windows 上都走得通，平台层的难点也有现成参考。

## 2. 为什么是 B（全 Rune）而不是双界面

| | A：macOS 留 SwiftUI，Windows 用 Rune | B：两端都用 Rune（采用） |
| --- | --- | --- |
| 界面代码 | 两套，每个功能写两遍 | 一套 |
| 语言 | Swift + Rust + UniFFI | 只有 Rust，Host 直接是 trait 实现，不经 FFI |
| 测试 | Swift Testing 与 Rust 两套 | `cargo test`，界面用 Rune 无窗口渲染与元素树断言 |
| macOS 观感 | 系统控件、Liquid Glass | Rune 控件；玻璃经 `El::system_material` 叠原生 `NSGlassEffectView` |
| 一次性成本 | 低 | 重写约 1.5 万行 Swift |

单人维护两套界面的长期成本高于一次重写，选 B。代价是放弃「用系统控件、遵循 HIG」：采纳时须同步改 AGENTS.md 的 UI 约束与架构 §2。

## 3. 目标架构

```text
crates/umuo-desktop/          新：唯一的可执行程序（两端同一个 main）
  ui/                         Rune 视图：浮窗、撰写窗、语音浮层、设置、历史、引导、菜单栏面板
  platform/
    mod.rs                    平台 trait：Selection、WriteBack、Hotkeys、Capture、Ocr、Audio、Credentials…
    macos/                    objc2：AX、CGEventTap、Carbon、Vision、ScreenCaptureKit、Keychain、AVAudioEngine
    windows/                  windows-rs：UI Automation、低级键盘钩子、Windows.Media.Ocr、Graphics Capture、凭据管理器、WASAPI
    linux/                    仅 Omarchy（Hyprland）：主选区、layer-shell、GlobalShortcuts portal、grim / slurp、Tesseract、Secret Service
  host.rs                     impl umuo_app::Host，委托给 platform
crates/umuo-app/              不变：流水线、设置、历史、语音会话状态机
crates/umuo-core/             不变：供应商、Prompt、协议、传输
crates/umuo-store/            不变：SQLite 历史
```

- `umuo-app` / `umuo-core` 继续不依赖任何平台 API，Linux CI 照旧编译测试。
- 事件协议（架构 §2.2）原样保留：Rune 视图直接订阅 Rust 通道，不再经 `PanelStreamSink` 换型。
- 线程约定（架构 §2.3）保留：Host 回调同步、不等 UI 线程；Rune 事件循环占主线程。
- Rune 按 git rev 固定，并在工作区根 `Cargo.toml` 加它要求的 `[patch.crates-io]`；升级时用 Rune 的 `check_rune_pins` 核对。

## 4. 能力清单与各平台实现

现有实现在 `apps/macos/Sources/Umuo/`。「Hex 参考」指 [anomalyco/hex](https://github.com/anomalyco/hex) 中可借鉴的路径（MIT，借用代码须保留版权声明）。

| 能力 | macOS 现状 → 迁移后 | Windows | Hex 参考 |
| --- | --- | --- | --- |
| 菜单栏 / 托盘 | `StatusBar.swift` → `App::tray` | 通知区图标 | `src/macos_rune.rs` |
| 非激活浮窗 | `NSPanel` → `App::overlay` | `WS_EX_NOACTIVATE` `src/rune_hud.rs` |
| 组合键快捷键 | Carbon → `App::shortcuts` | `RegisterHotKey` | — |
| 按住 / 连按修饰键 | `ModifierTap`、`VoiceModifier` → objc2 CGEventTap | `WH_KEYBOARD_LL` `src/keyboard.rs`、`src/windows/input` |
| 读选区 | `AX.swift`、`Selection.swift` → objc2 AX | UI Automation `TextPattern` | `src/accessibility/uia.rs` |
| ⌘C 降级取词 | `ClipboardCopyGuard` → 平台模块 | `SendInput` Ctrl+C `src/paste/` |
| 原地写回与守卫 | `AXWriteBack.swift` → objc2 AX | UIA `ValuePattern` + 控件身份核验 无，需自研 |
| 受控粘贴与还原剪贴板 | `ControlledPaste.swift` | 同左 | `src/paste/clipboard_restore.rs`、`pacing.rs` |
| 截图框选 | `ScreenCapture.swift` | Graphics Capture + 自绘框选层 `src/screenshots/` |
| OCR | Vision → objc2 Vision | Windows.Media.Ocr 无 |
| 录音 | AVAudioEngine → `cpal` | `cpal`（WASAPI） `src/audio/` |
| 本地转写 | transcribe.cpp（Metal） | transcribe.cpp（Vulkan / CPU） | `Cargo.toml` 中 transcribe.cpp 的 Vulkan 补丁 |
| API Key | Keychain → `rune::credentials` | 凭据管理器 — |
| 朗读 | `Speech.swift` → objc2 AVSpeechSynthesizer | SAPI / WinRT SpeechSynthesizer — |
| 开机自启 | `Autostart.swift` → `rune::login_item` | 同左 | `src/windows/login_item.rs` |
| 深链接 `umuo://` | `ExternalURL.swift` → `App::on_open_url` | 同左 | — |
| 自动更新 | Sparkle → 自研更新器（沿用 appcast 与 EdDSA 签名） | 同左 + 安装包 `src/updater/` |

PopClip 只在 macOS，保留 `umuo://translate` 与发送方签名校验即可。

## 5. Omarchy 端

只认 Omarchy 一个组合：Arch、Hyprland（wlroots 系协议齐全）、Waybar。目标收窄后，大部分能力有确定的实现，Hex 的 [Linux 文档](https://github.com/anomalyco/hex/blob/dev/docs/linux.md) 已记下 Hyprland 的坑。

| 能力 | Omarchy 实现 | 首版 |
| --- | --- | --- |
| 读选区 | Wayland 主选区（`zwp_primary_selection`）：选中即有，不用 AT-SPI，也不用模拟 Ctrl+C | 做 |
| 托盘 | StatusNotifierItem，显示在 Waybar 托盘 | 做 |
| 非激活浮窗 | `wlr-layer-shell`，不进平铺、不抢焦点 | 做 |
| 快捷键 | xdg-desktop-portal-hyprland 的 GlobalShortcuts；Hyprland 不自动绑键，安装说明给出 Hyprland 配置片段，名称固定（如 `umuo:translate`） | 做 |
| 前台应用 | `wlr-foreign-toplevel` 的 app ID，用于来源与按 App 记目标语言 | 做 |
| 截图翻译 | `grim` + `slurp` 框选，Tesseract 识别（Omarchy 自带；中日韩需装对应语言包） | 做，标注识别质量低于 Vision |
| API Key | Secret Service（`gnome-keyring` 等） | 做；无可用服务时拒绝保存，不落明文 |
| 撰写窗粘贴 | `zwp_virtual_keyboard_v1` / `wtype` 输入，或写剪贴板后粘贴 | 做 |
| 原地替换 | 拿不到可靠的控件身份，写回守卫无法成立 | 不做，浮窗隐藏替换入口 |
| 语音输入 | Omarchy 已自带听写（Superwhisper / Voxtype，按住右 Alt），重叠且抢键 | 不做 |
| 朗读 | 默认无 speech-dispatcher | 不做 |
| 分发与更新 | AUR 包（`umuo-bin`），由 pacman 更新，不内置更新器 | 做 |

需在 Omarchy 真机确认：Waybar 默认配置是否显示托盘、`gnome-keyring` 是否默认可用、Hyprland 绑键时按住的修饰键会不会带进粘贴（Hex 记录过此问题）。

## 6. 必须守住的兼容

迁移后的 macOS 版本是现有用户的一次普通升级，不能丢数据或要求重新配置：

- Bundle ID `app.umuo.desktop`、包名 `umuo.app`、可执行文件 `umuo`（`Autostart.migrateRenamedExecutable` 的迁移逻辑一并移植）。
- 配置目录沿用 `umuo_app::paths::config_dir_for`；Windows、Linux 另加按平台的目录函数（`%APPDATA%`、`$XDG_CONFIG_HOME`），不改 macOS 分支。
- `settings.json` 仍由 `umuo-app` 读写、保留未知字段；`history.db` 与已发布迁移不变。
- Keychain service `app.umuo.desktop`、account 为供应商 id，读法与 `Keychain.swift` 一致（旧文件 Keychain，不设 data protection）。
- 最后一个 SwiftUI 版本的 Sparkle 必须能装上首个 Rune 版本：同一 EdDSA 密钥、同一 appcast 地址、同一签名身份。自签名期间这次升级会照常要求一次 Keychain 重新授权。
- 已授予的辅助功能、屏幕录制、麦克风权限按签名身份绑定（见 [发布手册](release/RELEASE.md)）；可执行文件变化后需在走查中确认是否要重新授权，并在更新说明里提示。

## 7. 阶段

每阶段结束都要能独立发版或独立放弃。

| 阶段 | 内容 | 退出条件 |
| --- | --- | --- |
| 0 原型 | 新建 `umuo-desktop`，在 macOS 与 Windows 各跑通一条链路：托盘 → 全局快捷键 → 读选区 → `umuo-app` 流式翻译 → 非激活浮窗显示 | 两端真机通过；浮窗不抢焦点；空闲内存不高于现版本（按走查用 `phys_footprint`）。不通过则放弃本方案，回到 A |
| 1 macOS 对齐 | 按 [验收清单](PRD-CONFORMANCE.md) 逐项移植：浮窗、撰写窗、原地替换、OCR、语音、设置、历史、引导、更新器 | 清单每项在 Rune 版有实现证据；[真机走查](release/NATIVE-WALKTHROUGH.md) 全量通过 |
| 2 macOS 切换 | 发首个 Rune 版本；SwiftUI 版停止开发 | 从上一 SwiftUI 版经 Sparkle 升级成功，设置、历史、Key 全部保留；之后删除 `apps/macos/`、`umuo-ffi`、`umuo-bindgen` |
| 3 Windows | 实现 Windows 平台模块、安装包、更新器；CI 加 Windows 构建 | 新写的 Windows 走查通过；官网加下载入口 |
| 4 Omarchy | 按 §5 实现 `platform/linux/`（只针对 Hyprland）；发 AUR 包 | Omarchy 真机走查通过；官网与 README 写明只支持 Omarchy |

## 8. 验证方式的变化

- Swift Testing 的视图模型与纯规则测试改写为 Rust 单测，放在各自模块同文件。
- `--selftest` 与窗口布局自检改用 Rune 无窗口运行：渲染 PNG、导出元素树、注入脚本化输入。
- `bun run verify` 改为矩阵：Linux 跑全部单测与 `platform/linux/` 的替身测试；macOS、Windows 跑全部测试与打包冒烟；Omarchy 打包冒烟用 Arch 容器构建 AUR 包。
- 平台模块用替身隔离真实 Keychain / 凭据管理器、剪贴板、按键与供应商端点，延续现有约定。

## 9. 风险

| 风险 | 应对 |
| --- | --- |
| Rune 为预发布、不收 PR、依赖九个打过补丁的上游库 | 固定 rev，升级单独提交；必要时 fork；阶段 0 不过则放弃 |
| macOS 观感不如系统控件，VoiceOver 体验可能退步 | 阶段 1 走查覆盖 VoiceOver、增强对比度、减少动态效果；浮层用 `system_material` 保留原生玻璃 |
| 原地写回在 Windows 没有现成参考 | 写回守卫逻辑已在 `umuo-app`，平台层只需提供控件身份与写入；拿不到可靠控件身份的应用隐藏替换入口 |
| 迁移期两套实现并存 | 阶段 1 期间 SwiftUI 版只修缺陷不加功能 |
| Windows 代码签名与 SmartScreen | 先发未签名版本并在官网说明，签名证书另议（同 Developer ID 暂缓的思路） |
| Hex 与 umuo 语音输入功能重叠 | 跨平台的重点放在翻译、OCR 与 BYOK；语音在 Windows 可晚于翻译上线 |

## 10. 采纳时要改的文档

- [PRD](PRD.md) §1、§3、§8、§9、§12：平台范围与「不扩展其他平台」、非功能要求、技术栈、发行包架构（Windows x64 / ARM64；Linux 仅 Omarchy x86_64）。
- [AGENTS.md](../AGENTS.md)：分层（去掉 Swift 与 FFI）、UI 约束、开发与验证命令。
- [架构](ARCHITECTURE.md)：§1 全貌、§2 分层、§2.1 Host 表。
- [发布手册](release/RELEASE.md)：两端打包、更新器与签名；AUR 包的发布流程。
- README 与八个译本：系统要求与安装方式。
