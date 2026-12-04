# 跨平台方案：全部改用 Rust + Rune

> 状态：提案，2026-12-03 起草，同日经一轮审查修订（六个角度 75 条意见，逐条对抗核实后并入）。尚未写入 [PRD](PRD.md)；采纳前 PRD §1、§3 的「仅 macOS 14+、Apple Silicon、不扩展其他平台」与 [AGENTS.md](../AGENTS.md) 的 UI 约束保持有效。§11 列出开工前要由维护者拍板的问题。

## 1. 结论

umuo 扩展到 Windows，macOS 与 Windows 共用一套 Rust 代码：界面用 [Rune](https://github.com/anomalyco/rune)（GPU 自绘的 Rust UI 框架），系统集成按平台写在 Rust 模块里，macOS 也从 SwiftUI 迁出。迁移完成后删除 SwiftUI 界面、`umuo-ffi` 与 `umuo-bindgen`。

Linux 不做通用支持，只在 Windows 之后做 [Omarchy](https://omarchy.org)（Arch + Hyprland）一个目标，见 §5。其他发行版与桌面（GNOME、KDE、X11）不出包、不承诺。

依据是 [Hex](https://github.com/anomalyco/hex)（OpenCode 的本地语音输入，MIT），但它证明的范围要说准：

- **证明了**：「Rune 窗口 + 非激活浮层 + 自写平台层」可以在三端正式发布；按住修饰键、粘贴回原应用这类系统集成可以用 Rust 写出来。
- **没证明**：Hex 没用过 Rune 的 `rune::credentials`、`rune::login_item`、全局快捷键 API 与 `El::system_material`，macOS 托盘也是自写的 `NSStatusItem`。Hex 的 macOS 端迁到 Rune 只有约六周，最低系统是 macOS 15，仓库里仍有 Swift 桥接文件。Hex 的 Windows HUD 是点击穿透的纯展示层，不是 umuo 需要的可交互浮窗。
- **没有参考、要靠阶段 0 实测的**：Windows 上的读选区、原地写回、OCR、更新器、可交互浮窗。

## 2. 为什么是 B（全 Rune）而不是双界面

| | A：macOS 留 SwiftUI，Windows 用 Rune | B：两端都用 Rune（采用） |
| --- | --- | --- |
| 界面代码 | 两套，每个功能写两遍 | 一套 |
| 语言 | Swift + Rust + UniFFI | 以 Rust 为主；macOS 个别系统框架（Vision、AVSpeechSynthesizer 等）允许保留少量 Swift 桥接，做法同 Hex 的 `build.rs` |
| 测试 | Swift Testing 与 Rust 两套 | `cargo test`，界面用 Rune 无窗口渲染与元素树断言 |
| macOS 观感 | 系统控件、Liquid Glass | Rune 控件；玻璃经 `El::system_material` 叠原生 `NSGlassEffectView`（无 Hex 先例，阶段 0 验证） |
| 一次性成本 | 低 | 重写约 1.5 万行 Swift 源码（含 1,711 行自检）与约 7,400 行测试（24 个文件、514 项用例） |

单人维护两套界面的长期成本高于一次重写，选 B。代价是放弃「用系统控件、遵循 HIG」：采纳时须同步改 AGENTS.md 的 UI 约束与架构 §2。阶段 2 删除的是 SwiftUI 界面、`umuo-ffi`、`umuo-bindgen`，不是全部 Swift。

## 3. 目标架构

```text
apps/desktop/                 新：独立 Cargo workspace（迁移期不进根 workspace，见 §7 阶段 -1）
  Cargo.toml / Cargo.lock     自带 Rune 要求的 [patch.crates-io]；以 path 依赖引用 crates/umuo-app
  src/
    ui/                       Rune 视图：浮窗、撰写窗、语音浮层、设置、历史、引导、菜单栏面板
    platform/
      mod.rs                  平台 trait：Selection、SelectionBounds、WriteBack、SecureInput、Hotkeys、
                              FrontmostWatcher、OutsideClick、CursorPosition、Capture、Ocr、Audio、Credentials…
                              以及 Capabilities（replace、voice、speak、updater、hotkey_recorder、permissions、deep_link…）
      macos/                  objc2：AX、CGEventTap、Carbon、Vision、系统 screencapture -i（沿用）、
                              Security.framework（SecItem*）、LaunchAgent plist、kAEGetURL 处理器、Sparkle.framework、
                              AVAudioEngine 或 cpal
      windows/                windows-rs：UI Automation、低级键盘钩子、Windows.Media.Ocr、截图、凭据管理器、WASAPI
      linux/                  仅 Omarchy：主选区（data-control）、layer-shell、Hyprland IPC、命令入口、
                              grim / slurp / hyprpicker、tesseract 命令行、Secret Service
    host.rs                   impl umuo_app::Host，委托给 platform
crates/umuo-app/              流水线与事件协议不变；接收从 Swift 迁入的纯规则（见下）
crates/umuo-core/             不变：供应商、Prompt、协议、传输
crates/umuo-store/            不变：SQLite 历史
```

原则：

- **Rune 只承担视图、overlay、托盘菜单。** Keychain、开机自启、深链接、修饰键监听不使用 Rune 的系统集成 API（理由见 §4 各行），一律写在 `platform/`。
- **界面入口由 `Capabilities` 驱动。** 某平台不支持的能力，菜单、设置、引导、快捷面板里都不出现，不在各视图散落 `cfg`；用元素树测试保证。
- **纯规则下沉到 `umuo-app`。** 撰写调度、朗读规则、快捷键冲突、浮窗几何、语音交付决策、模型下载管理、Esc 认领规则从 Swift 迁入；路径函数与 `Settings::default` 的默认键位按平台分支；`default_config_dir` 的 HOME 解析从 `umuo-ffi` 移入。`umuo-app` / `umuo-core` 继续不依赖任何平台 API，Linux CI 照旧编译测试。
- **事件协议（架构 §2.2）原样保留**：Rune 视图直接订阅 Rust 通道，不再经 `PanelStreamSink` 换型。
- **线程约定（架构 §2.3）保留**：Host 回调同步、不等 UI 线程；Rune 事件循环占主线程。跨进程的 AX / UIA 调用放专用线程并带截止时间，超时即降级。
- **Rune 版本**：按 git rev 固定，所钉 rev 须包含 2026-12-02 的面板输入法候选窗与非激活光标修复（不能只跟 Hex 所钉的 2026-11-23 rev）；以阶段 0 清单在该 rev 上通过为准，不追 dev 最新。每次升级 rev 是独立 PR，用 Rune 的 `check_rune_pins` 核对补丁清单并重跑阶段 0 清单。

## 4. 能力清单与各平台实现

现有实现在 `apps/macos/Sources/Umuo/`。「Hex 参考」指 [anomalyco/hex](https://github.com/anomalyco/hex) 中可借鉴的路径（MIT，借用代码须保留版权声明），没有参考写「—」。「Win 首版」写做 / 晚做 / 不做，待 §11 拍板的标「待定」。

| 能力 | macOS（现状 → 迁移后） | Windows | Win 首版 | Hex 参考 |
| --- | --- | --- | --- | --- |
| 菜单栏 / 托盘 | `StatusBar.swift` → `rune::Tray`（扁平菜单：Action / Check / Separator，不显示 ⌘, / ⌘Q 标注）；macOS 上无 Hex 先例，阶段 0 验证，不行则自写 `NSStatusItem` | 通知区图标 | 做 | Windows：`src/windows/rune.rs`；macOS 自写：`src/macos_rune/status_item.rs` |
| 非激活浮窗 | `NSPanel` → `App::overlay`；三个浮层都要出现在他人全屏 Space 之上（现为 `.fullScreenAuxiliary`，Hex 在此有未解决问题 #2875），列入阶段 0 放弃判据 | Rune 可交互覆盖层：默认 `KeyPolicy::None`（按钮可点、不激活、不改前台）；OCR 原文编辑需键盘时用 `KeyPolicy::OnDemand`，不能运行时切换就为编辑态另建覆盖层，退出后把前台还给原应用 | 做 | `src/rune_hud.rs`（仅展示层） |
| 组合键快捷键 | Carbon → `App::global_shortcut`；已保存的键位字符串继续经 `umuo_core::hotkey` 的 `parse_hotkey` / `parse_combo` 解析后映射到 Rune 类型，`HotkeyCombo` 键码表与测试移植为 Rust 单测；无 Hex 先例，阶段 0 验证 | 同左（`RegisterHotKey`） | 做 | — |
| 按住 / 连按修饰键 | `ModifierTap`、`VoiceModifier` → 自写 CGEventTap（Rune 的修饰键类型没有 Fn）；保留输入监控检测：`tapIsEnabled` 核对、补授权后无需重启即补启动 | 自建 `WH_KEYBOARD_LL`：钩子在专用线程的消息循环上，回调只记状态不做 I/O，前台切换与定时器触发重装，按住说话加超时兜底；单按或连按 Alt / Win 要吞掉松开事件并排除 AltGr；不用 Rune 的 `global_double_press`（钩子装在界面线程且不吞键） | 做 | macOS：`src/suppression/tap.rs`、`src/recognition/hotkeys.rs`；Windows：`src/windows/input/`（含 `rearm.rs`、`watchdog.rs`） |
| 全局 Esc | `EscapeRouter.swift` → 按认领路由、浮层可见时才注册：Rune 运行时的 `register_shortcut` / `unregister_shortcut` 并开 `.allow_unmodified_shortcuts()`；`Claims` 规则连同 `EscapeRouterTests` 移入 `umuo-app`；阶段 0 实测注销后别的应用能收到 Esc | 同左 | 做 | — |
| 默认键位与冲突表 | `settings.rs` 的默认函数按平台给值，默认键位只影响新装、不改写旧设置；`HotkeyConflict`、`HotkeyFormat` 按平台分表 | Windows 默认键位表待定（§11），附系统保留键表（Win+L、Alt+Tab、PrtSc 等） | 做 | — |
| 读选区 | `AX.swift`、`Selection.swift` → objc2 AX | UIA `TextPattern`，调用放专用 MTA 线程，设 `IUIAutomation2` 的连接与事务超时并加截止时间；超时或读空（Chromium / Electron 首次请求才建无障碍树）即降级到 Ctrl+C；覆盖率矩阵（浏览器、VS Code、Office、终端）是阶段 0 记录项 | 做 | 无，需自研；超时与独立线程做法可参考 `src/accessibility/uia.rs`（会议发言人读取，非取选区） |
| ⌘C / Ctrl+C 降级取词 | `ClipboardCopyGuard` → 平台模块：进程级剪贴板互斥锁；只读事件监听判断用户干预（自己的合成键带标记排除、自动重复不算、监听失效按干预处理）；读取期间计数变化则重读；源应用只写非文本时还原 | `GetClipboardSequenceNumber`、低级钩子与 `LLKHF_INJECTED`；发键前等用户松开修饰键（最多 2 秒）；写剪贴板时排除历史与云同步 | 做 | 发键：`src/keyboard.rs`、`src/windows/paste.rs` |
| 原地写回与守卫 | `AXWriteBack.swift` → objc2 AX，静默写回、没有 ⌘V 兜底 | 整框替换用 `ValuePattern.SetValue`；选区替换没有选区级写入 API，守卫通过后走键盘通道（`SendInput` Unicode 键入或受控粘贴，阶段 0 各试一次后选定）；控件身份用 RuntimeId / `CompareElements`（可靠性待实测）。这与 macOS「没有 ⌘V 兜底」的前提不同，终端等目标的守卫要求与粘贴相同 | 待定 | — |
| 安全输入 / 密码框 | 移植 `AX.isSecureInput`（`IsSecureEventInputEnabled()` + 角色 / 子角色），覆盖取词、整框替换、浮窗替换、撰写粘贴最终核验、语音交付全部调用点 | UIA `IsPassword`；Windows 没有全局安全输入状态 | 做 | — |
| 受控粘贴与还原剪贴板 | `ControlledPaste.swift`：整个事务持有剪贴板互斥锁，等锁与快照之后再次核验目标与取消状态，写入标临时内容（`org.nspasteboard.TransientType`），1 秒后仅在未被改动时还原 | 同左；临时内容排除剪贴板历史与云同步，按剪贴板序列号判断是否被改动；远程桌面客户端需延迟粘贴与还原 | 做 | `src/paste/clipboard_restore.rs`、`pacing.rs`（macOS）、`src/windows/paste.rs` |
| 取词黑名单 / 前台应用名 | `localizedName`，在焦点控件所属进程上判定 | 可执行文件的 FileDescription，取不到用 exe 名；默认黑名单补 Windows 项；写明「读取之前拦截」是否成立 | 做 | — |
| 浮窗定位（选区外框） | 移植 `AX.selectionBounds`（字符范围 / 文本标记范围，取不到退回鼠标旁）；`PanelRules` 几何规则连同 `PanelRulesTests` 移入 `umuo-app::panel` | UIA `TextRange` 外框 | 做 | — |
| 自动收起 | 前台应用变化监听 + 全局鼠标按下监听，钉住与框选中不收 | 前台窗口变化事件 + 全局鼠标钩子 | 做 | — |
| 截图框选 | 不变，沿用系统 `screencapture -i`；权限规则：`CGPreflightScreenCaptureAccess` 只查不弹，`CGRequestScreenCaptureAccess` 每进程只弹一次，授权后通常需重启 | 先比较「取一帧定格图（BitBlt 或 DXGI）+ Rune 全屏层框选」与 Graphics Capture，选简单的；Per-Monitor V2 DPI；自家浮层用 `WDA_EXCLUDEFROMCAPTURE` 排除 | 做 | macOS：`src/screenshots/`；Windows：`crates/capture/src/capture/windows.rs`（录屏，非定格截图） |
| OCR | Vision → objc2 Vision（或 Swift 桥接） | Windows.Media.Ocr：一个引擎只识别一种语言、无自动检测；识别语言由用户选（默认按系统语言与已装语言），缺语言组件时引导去系统设置安装；阶段 0 用中日英样张对比 Vision，不达标再评估内置 OCR 模型 | 做 | — |
| 两端共同的截图规则 | OCR 回调按触发序号丢弃过期结果；框选期间浮窗不自动收起并让出 Esc | 同左 | 做 | — |
| 录音 | AVAudioEngine → `cpal` | `cpal`（WASAPI） | 待定 | `src/audio/` |
| 麦克风设备选择 | 已保存的 `voiceInputDevice` 是 CoreAudio UID，换 cpal 后迁移或回落默认设备 | 同左 | 待定 | — |
| 本地转写 | transcribe.cpp：从现在的上游预编译 xcframework 改为源码构建，用 crates.io 的 `transcribe-cpp` 0.4.1 | 同左，x64 开 vulkan feature，运行时探测失败回落 CPU 并在设置里显示；ARM64 仅 CPU、可晚于 x64；分发构建加 `GGML_NATIVE=OFF`，官网写 AVX2 下限；「Windows CI 从源码编出」是阶段 0 验证项 | 待定 | `Cargo.toml` 中 `transcribe-cpp = "=0.4.1"` 的 vulkan feature（其 `[patch]` 指向的 fork 是 Hex 自己的改动，umuo 不跟） |
| 语音模型下载 / 校验 / 加载卸载 | 平台无关，并入 `umuo-app` 的 `voice_session/model.rs`：`.partial` + Range 续传、SHA-256 后原子改名、可取消、空闲 300 秒卸载、0600 临时文件按进程清扫 | 同左 | 待定 | — |
| 语音交付到原输入框 | 移植 `VoiceDelivery`：按键瞬间记 pid 与焦点控件，交付前核验同元素同窗口与上下文、非安全输入，终端与只读控件拒绝，不合成回车 | UIA 焦点元素 + `SendInput`；列出做不到的核验 | 待定 | — |
| API Key | `Keychain.swift` → `platform/macos` 自写（Security.framework 的 SecItem*，按 service + account 查询，不设 data protection）；**不用 `rune::credentials`**：它一个 service 只存一条，读删不能指定 account，套用会读错 Key 或一次删光所有供应商的 Key，也没有静默读 | `rune::credentials`，一个供应商一条，目标名 `app.umuo.desktop/<供应商 id>`；凭据管理器没有按应用的访问控制，保护强度低于 Keychain，解锁弹框是否阻塞列为真机确认项 | 做 | — |
| 升级后 Keychain 重新授权提示 | 每版本一次的重新授权提示（仅 macOS 自签名期间需要） | 不需要 | — | — |
| 朗读 | `Speech.swift` → objc2 AVSpeechSynthesizer（或 Swift 桥接）；`SpeechRules` 的发音人挑选按平台分表（趣味发音人名单是 macOS 专有） | SAPI / WinRT SpeechSynthesizer；发音人取决于已安装语音，缺语言时回落并提示 | 待定 | — |
| 开机自启 | `Autostart.swift` → 自写 LaunchAgent（同一文件 `~/Library/LaunchAgents/app.umuo.desktop.plist`、同一 Label），plist 读写与迁移是纯文件操作，放平台无关模块以便在 Linux 上单测；**不用 `rune::login_item`**：它在 macOS 上是 SMAppService，读不到旧 LaunchAgent，正是现有实现排除的做法 | `rune::login_item`（HKCU Run）；Rune 自述未做真机验证，走查里实测一次登录启动 | 做 | `src/windows/login_item.rs` |
| 深链接 `umuo://` | `ExternalURL.swift` → 自装 `kAEGetURL` 处理器（objc2，取 `keySenderAuditTokenAttr` 并核验 PopClip 的代码签名要求）；**不用 `App::on_open_url`**：它只给 URL 字符串，拿不到发送方身份。必须在 Rune 事件循环启动前装上（Rune 检测到已有处理器就不装自己的）；若冷启动实测被 AppKit 覆盖，再在 willFinishLaunching 里重装一次，但不能只在该通知里装；Info.plist 的 `CFBundleURLTypes` 原样保留 | 首版不注册：没有等价的发送方身份，PopClip 也只在 macOS | 不做 | — |
| 权限检测、请求与引导 | 四项：辅助功能、屏幕录制、输入监控、麦克风；规则是只查不弹、用户点了才请求、可跳系统设置、授权后补启动监听；保留「开关亮着但实际不可用」的检测 | 无授权步骤；对提权窗口取词 / 写回失败给明确错误；麦克风被系统隐私开关关闭时引导到设置 | 做 | — |
| 界面语言（九种） | 用脚本把 `Localizable.xcstrings`（457 键）一次性转成 `rune-i18n` 目录，键名不变（Rust 错误键与之对应）；宿主把当前界面语言传给 Rust，支持运行时切换与系统语言回落英文，菜单栏标题与读屏播报用当前语言；`rune-i18n` 的格式与运行时切换能力在阶段 1 开头确认 | 同左 | 做 | — |
| 自动更新 | 默认保留 Sparkle.framework，经 objc2 调 `SPUStandardUpdaterController`，appcast、EdDSA 密钥、升级链不变；与 Rune / winit 事件循环能否共存是阶段 0 验证项。共存不通过才自研（见下） | 每用户安装（无需管理员），版本目录加指针切换，自启与快捷方式指向稳定路径；下载的安装包先用编进程序的公钥验 EdDSA 再执行（未签名期间这是唯一校验）；清单格式待定（§11） | 做 | 仅自研后备时：`updater/macos.rs` 的暂存与 `RENAME_SWAP` 原子交换、`updater/linux.rs` 的 ed25519 验签 |

macOS 自研更新器（仅在 Sparkle 与 Rune 不能共存时启用）的最低清单：解析现有 appcast；用包内 `SUPublicEDKey` 验 Ed25519；解包后用 `codesign -R` 校验自签名的指定要求（identifier + 证书 leaf 指纹，不是 Hex 的 Developer ID 要求）；原子替换并重启；从 /Volumes、AppTranslocation 或不可写位置运行时只提示下载；沿用已记录的自动检查开关与「不自动安装」默认值。

PopClip（仅 macOS）原样保留的规则：只认 `translate`；未核验来源不进流水线、不读 Key；冷启动暂存到内核就绪再翻；等待 Start 期间 Esc 可取消；不经取词黑名单。

## 5. Omarchy 端

只认 Omarchy 一个组合：Arch、Hyprland、Omarchy shell（Quickshell 顶栏）。最低支持版本待定（§11），旧版 Waybar 布局不承诺。目标收窄后，大部分能力有确定的实现，Hex 的 [Linux 文档](https://github.com/anomalyco/hex/blob/dev/docs/linux.md) 已记下 Hyprland 的坑。

| 能力 | Omarchy 实现 | 首版 |
| --- | --- | --- |
| 读选区 | 经 data-control（`ext_data_control_v1` / `zwlr_data_control_v1`，即 `wl-clipboard-rs` 的 Primary）读主选区；须显式走 data-control，`zwp_primary_selection` 只发给持焦点的客户端，后台进程读不到。常驻监听主选区变更，记下变更时刻与当时的活动窗口（Hyprland IPC），按键时只有「最近一次变更发生在当前活动窗口内」才当作选区，否则打开撰写窗；浮窗显示原文便于发现取错。限制：Hyprland `misc:middle_click_paste = false` 时主选区被清空；主选区不带来源应用身份，黑名单只能按焦点窗口判定；覆盖不到的应用以复制后读剪贴板降级 | 做 |
| 托盘 | StatusNotifierItem，显示在 Omarchy 顶栏的托盘抽屉（默认悬停展开） | 做 |
| 非激活浮窗 | `wlr-layer-shell`，不进平铺、不抢焦点；选区外框不可得，固定退回鼠标旁：光标位置与所在显示器经 `hyprctl cursorpos`、`monitors` 取得后换算成锚点与边距，截图翻译用 `slurp` 返回的区域定位。收起只靠 Esc、关闭按钮与失焦（拿不到其他窗口上的点击）。Rune overlay 在 layer-shell 上能否指定输出与边距是验证项 | 做 |
| 快捷键 | 以命令入口为主：`umuo translate` / `compose` / `capture` 经 Rune 的 `App::single_instance` 转给已运行实例（未运行时也能拉起；Hyprland 的 portal 不自动绑键，设置里录的键本来不生效）。不预设默认键，安装说明给 `~/.config/hypr/bindings.lua` 的 Lua 片段模板 `o.bind("<键>", "umuo 翻译", "umuo translate")`（Omarchy 4 是 Lua 配置；常见组合多已被占用，要求用 `omarchy menu keybindings --print` 核对冲突）。纯修饰键连按不提供；设置页隐藏录键器、清空与冲突检查，只展示固定动作名与配置片段 | 做 |
| Esc | 不经 portal 绑定（运行时增删会重建整个会话）；浮层用 layer-shell 的按需键盘交互收 Esc，做不到就只留关闭按钮 | 做 |
| 前台应用 | `hyprctl -j activewindow`（或事件 socket）取 `class` 与窗口地址，`class` 经 `.desktop` 条目映射成显示名，映射不到用原值；`wlr-foreign-toplevel` 只作借用 Hex 代码时的备选 | 做 |
| 截图翻译 | 直接调 `tesseract` 命令行（不链接 libtesseract），参数与画面冻结照搬 Omarchy 的 `omarchy-capture-text`：`hyprpicker -r -z` 冻结后 `slurp`，`grim -g … \| tesseract stdin stdout --oem 1 --psm 6 -l <语言> --dpi 300`；识别语言按设置选择并读取 `OMARCHY_OCR_LANGS`；中日韩语言包列为 optdepends，缺时浮窗给出安装命令；标注识别质量低于 Vision | 做 |
| API Key | Secret Service（Omarchy 默认安装 gnome-keyring 并预建默认钥匙串）；服务不可用时拒绝保存。注意 Omarchy 默认钥匙串无密码、永不锁定，按文件格式判断是未加密文本钥匙串，Key 可能以明文（权限 600）存于 `~/.local/share/keyrings/`，未在真机验证；隐私说明如实写明保护强度取决于用户的钥匙串设置；是否接受待定（§11） | 做 |
| 撰写窗粘贴 | 写剪贴板后先探测 `hyprctl dispatch 'o.universal_paste'` 是否可用（仅 Omarchy 4.6 起），不可用时按活动窗口是否终端发 Ctrl+V 或 Ctrl+Shift+V（wtype），先等修饰键松开（按住的物理修饰键会并进注入的组合键）；粘贴前把焦点还给原窗口，剪贴板还原参考 Hex `src/paste/clipboard_restore.rs`。无法检测安全输入，是否降为只复制待定（§11） | 做 |
| 开机自启 | `rune::login_item` 写 XDG autostart 的 `.desktop`，由 Omarchy 的 systemd autostart 拉起，不另写用户单元 | 做 |
| 深链接与单实例 | 命令入口经 `App::single_instance` 转给已运行实例；是否注册 `x-scheme-handler/umuo` 待定（没有发送方身份） | 待定 |
| 原地替换 | 拿不到可靠的控件身份，写回守卫无法成立 | 不做 |
| 语音输入 | Omarchy 已自带听写（4.5 为 Superwhisper / Voxtype，4.6 起加 Hex；按住右 Alt 或 Alt+Space），功能重叠且抢键 | 不做 |
| 朗读 | 默认无 speech-dispatcher | 不做 |
| 分发与更新 | AUR 包（`umuo-bin`），由 pacman 更新，不内置更新器；Release 工作流产出 Linux 压缩包并自动更新 AUR 的 `pkgver` 与校验和；依赖 `wl-clipboard`、`grim`、`slurp`、`hyprpicker`、`tesseract`、`libsecret`，Vulkan 驱动先列 optdepends | 做 |

要隐藏的入口（由 `Capabilities` 关闭）：朗读按钮、`speakHotkey`、词卡发音；设置里的「语音输入」分组、麦克风选择、引导欢迎页的语音键位、菜单与快捷面板的语音入口；`silentReplaceHotkey` 与引导、菜单里的替换项；关于页的检查更新与菜单「更新」项；权限页与引导权限步。

Linux 应用 id 另定（不以 `.desktop` 结尾，如 `app.umuo`），`.desktop` 文件名与之一致。

## 6. 必须守住的兼容

迁移后的 macOS 版本是现有用户的一次普通升级，不能丢数据或要求重新配置：

- **身份**：Bundle ID `app.umuo.desktop`、包名 `umuo.app`、可执行文件 `umuo`。
- **目录**：配置目录沿用 `umuo_app::paths::config_dir_for`，保留「目录以 /Library/Application Support/app.umuo.desktop 结尾」的自检。Windows 上 `settings.json` 与 `history.db` 放 `%APPDATA%\umuo`，语音模型、日志与更新暂存放 `%LOCALAPPDATA%\umuo`；Omarchy 用 `$XDG_CONFIG_HOME`。
- **数据**：`settings.json` 仍由 `umuo-app` 读写、保留未知字段；`history.db` 与已发布迁移不变；已保存的快捷键字符串格式不变，默认键位不改写旧设置。
- **Keychain**：service `app.umuo.desktop`、account 为供应商 id，旧文件 Keychain、不设 data protection。要移植的行为：静默读（进程级关闭交互，返回 interactionNotAllowed，Host 回调不等授权）；用户发起的授权入口；保存时删后重建以刷新访问分区，失败回滚旧值；所有调用经 AccessGate 串行；「读不出」与「未配置」分开显示；每版本一次的重新授权提示。
- **开机自启**：原样移植 plist 内容（RunAtLoad、不开 KeepAlive、ProcessType Interactive）、`isEnabled` 以磁盘为准且须指向当前可执行文件、`checkLaunchPath` 拒绝 /Volumes 与 AppTranslocation、`migrateRenamedExecutable`；现有 Swift 测试改写为 Rust 单测。
- **Sparkle（长期约束）**：只要还有 SwiftUI 版在用户机器上，**每个** Rune 版都必须是合法的 Sparkle 更新，因为 appcast 永远指向最新版，停在任意旧版的用户都会被直接带过去。Sparkle 的硬条件：两个 feed 地址（`releases/latest/download/appcast.xml` 与官网 `/download/macos/appcast.xml` 的 302）持续可用且为 Sparkle RSS 格式；item 带同一私钥签的 `sparkle:edSignature`；新包 Info.plist 保留 `SUPublicEDKey`、有代码签名、版本号为更高的 X.Y.Z；更新包里能找到 `umuo.app`。项目自身的条件：同一张自签名证书、同一 Bundle ID（为 TCC 与 Keychain）。feed 地址失效或 EdDSA 私钥丢失不可补救，其余可通过再发一个合规版本补救。发版侧的 `sign_update` 现取自 `apps/macos` 的 Sparkle 依赖，删除该目录前要么保留 Sparkle 依赖，要么改成脚本内 Ed25519 签名。
- **权限（TCC）**：四项权限（辅助功能、输入监控、屏幕录制、麦克风）按签名身份绑定。Rune 包的 `codesign -d -r-` 指定要求必须与现正式包逐字相同（同一 identifier、同一证书 leaf 哈希），打包自检加这条断言；升级演练里逐项用实际功能验证（⌃⌃ 划词、原地替换、截图翻译、语音），不看系统设置的开关；更新说明给出 `tccutil reset` 的恢复步骤。本条结论由阶段 0 的覆盖安装演练得出并写回这里。
- **Info.plist 与权利**：LSUIElement、CFBundleURLTypes、NSMicrophoneUsageDescription 及九种语言的 InfoPlist.strings、CFBundleLocalizations、SUFeedURL、SUPublicEDKey、X.Y.Z 版本号、`com.apple.security.device.audio-input` 权利、hardened runtime；Rune 版打包自检沿用现有断言。内嵌 Sparkle 时保留 disable-library-validation，否则评估去掉。
- **最低系统版本**：阶段 0 在 macOS 14 真机确认 Rune 原型能启动；不能则先决定是否抬高最低版本并同步 appcast 的 `minimumSystemVersion`，避免给 macOS 14 用户推一个起不来的包。

## 7. 阶段

每阶段结束都要能独立发版或独立放弃。阶段 0 放弃无损；阶段 1 中途放弃时，已下沉到 `umuo-app` 的规则保留，Rune 外壳作废。不写人周，每阶段列任务清单（每项可独立验收并写明验收证据）。规模参考：macOS 约 1.5 万行源码 + 7,400 行测试要重写；Windows、Omarchy 的新写平台能力项见 §4、§5。

止损点有三处：阶段 0 放弃判据、阶段 1 第二止损点、阶段 2 删除前的观察期。

### 阶段 -1 仓库准备

1. **发版隔离**：「合并即发版」的触发路径包括 `apps/macos/**`、`crates/*/src/**`、根 `Cargo.toml` / `Cargo.lock`。`umuo-desktop` 放独立 workspace `apps/desktop/`（不在触发路径里，可持续合入 `main`；已定，§11）。不要靠改 `release.yml` 排除：改工作流文件自身就会触发一次发版。下沉到 `crates/umuo-app/src` 的改动会触发发版，须攒批随正常客户端发版合入。
2. **CI**：为 `apps/desktop` 单开 job（macOS + Windows，`cargo check` / `cargo test`，从阶段 0 结束起保持绿色），不混进 Linux 的 `--workspace` 门禁。
   - 记录（2026-12-03，PM1-02，PR #80）：`.github/workflows/desktop.yml` 在 macos-15 与 windows-latest 跑 `apps/desktop/scripts/verify.sh`，两边都绿；check 名称 `Desktop (macos-15)`、`Desktop (windows-latest)`，阶段 0 出口再设为 `main` 必需检查。共享 crate 首次在 Windows（windows-latest，工具链 1.98.1）上跑 `cargo test -p umuo-app -p umuo-core -p umuo-store` 全部通过：umuo-app 182 + 1 + 29、umuo-core 193、umuo-store 18，无失败项（run 47129726093）。
3. **工具链**：确认 Rune 在 `rust-toolchain.toml` 的 1.98.1 能否编译，不能则把工具链升级作为单独一次发版。
4. **基线**：按走查手册测出现版本 release 包的四个基线并写进本方案：空闲 `phys_footprint`、空闲 CPU、.dmg 体积、冷启动到可响应快捷键的时间。
5. **升级基线**：补做现 SwiftUI 版的 Sparkle N → N+1 真机验收，作为升级演练的对照。
6. **设备**：维护者需要 Windows 真机或虚拟机与 Omarchy 真机，作为阶段 3、4 的前置条件。

#### 阶段 -1 记录

- **工具链（第 3 条，2026-12-03，PM1-03）**：结论是 Rune 在 1.98.1 上能编译，**不需要 PM1-07**（根工具链不升级，也不加 `apps/desktop/rust-toolchain.toml`）。PM1-07 据此关闭、视为满足；依赖它的 P2-20 中「`apps/desktop/rust-toolchain.toml` 不存在」一项天然成立。
  - Rune rev：`898ec9fc29f2e716d1c9b1e2895f47967afa2b3a`，提交日期 2026-12-02T02:22:22Z。Rune 的默认分支是 `dev`，`main` 与它指向同一提交。这个 rev 是同时包含两项修复的最早提交：一项是 #3207「panel_bridge 转发 `convertRectToScreen:`，修正输入法候选窗位置」，即该 rev 本身；另一项是 #3191「`KeyPolicy::None` 浮层里的光标闪烁」，提交 `bf6616fc3af4`（经 compare 核对，该 rev 领先它 10 个提交）。只用于本次核实，正式钉哪个 rev 由阶段 0 决定。
  - `[patch.crates-io]` 共 9 条：winit、sctk-adwaita、parley_engine、wgpu-hal、naga、accesskit_windows、accesskit_macos、accesskit_atspi_common、accesskit_unix。清单按该 rev 根 `Cargo.toml` 照抄，与 README「Depending on Rune」一致；全部指向同一 URL 与 rev。
  - Rune 自己的 `rust-toolchain.toml` 钉 1.99.1，workspace 用 edition 2024。`crates/` 下的 Rune crate 都没有声明 `rust-version`。`vendor/` 下 9 个补丁 crate 中有 8 个声明了 `rust-version`，最高是 1.88，都低于 1.98.1。
  - `cargo check --manifest-path apps/desktop/Cargo.toml` 的结果如下。`main.rs` 引用了 `rune::El`，日志里有 `Compiling rune`；四种组合都没有 `Patch ... was not used` 警告。

    | | 1.98.1 | 1.99.1 |
    |---|---|---|
    | macOS（本机 aarch64） | 通过，46s | 通过，23s |
    | macOS（CI macos-15） | 通过，1m41s | 通过，1m07s |
    | Windows（CI windows-latest，msvc） | 通过，2m48s | 通过，1m52s |

  - Windows 与 macos-15 的结果来自 spike 分支 `desktop-rune-spike` 上的 draft PR #82（run 47132324670），PR 已关闭，分支保留。Rune 依赖本身不合入，钉 rev 与补齐 patch 是阶段 0 的事。
  - 只验证了 `cargo check`，没有跑 clippy、test 或 release 构建。升级根工具链仍可作为独立决定，但不再是阶段 0 的前置。

### 阶段 0 原型（唯一能无损回到方案 A 的节点）

在 `apps/desktop` 跑通托盘 → 全局快捷键 → 读选区 → `umuo-app` 流式翻译 → 非激活浮窗显示。Windows 原型必须实现与 macOS 相同的 platform trait，在阶段 1 之前用两个实现检验 trait 设计。

**放弃判据**（与 Rune 相关，逐条真机通过，任一不过即回到 A）：

1. 浮窗与语音浮层在他人全屏 Space、切换桌面后仍显示且不抢焦点。
2. 非激活撰写窗里拼音 / 日文输入法可输入，候选窗位置正确。
3. macOS 14 与 26 各跑一遍。
4. VoiceOver 能读浮窗正文。
5. 自写 CGEventTap 的按住 / 连按修饰键与 Rune 事件循环共存、不吞键。
6. 主线程外读系统级 AX 焦点元素，且自家 key 面板显示时不崩溃。
7. 性能用 release 构建对比阶段 -1 的基线，阈值写成具体数字（内存倍数、空闲 CPU、.dmg ≤ 30 MB、冷启动时间，§11）。
8. 升级演练：用正式自签名证书把原型打成 `umuo.app`（身份按 §6），放进测试仓库的 appcast（单独的 feed 地址，不发到 `releases/latest`；用 `defaults write app.umuo.desktop SUFeedURL` 让现正式版读测试 feed，在测试账户或备用机上做，做完删掉该键并重装正式版），让现正式版的 Sparkle 装上。记录验签与替换是否成功、重启后能否读到 `settings.json` 与 `history.db`、已存 Key 经一次授权后能否读取、四项 TCC 权限是否仍有效、LaunchAgent 是否仍指向可执行文件。

**记录项**（要做并记结果，不通过时调整平台层做法，不触发放弃）：`rune::Tray` 在 macOS、`App::global_shortcut`、`system_material` 玻璃、内嵌 Sparkle 与 Rune / winit 共存、自装 `kAEGetURL` 处理器冷热启动、Esc 注销后他人可收到、AX 写回、旧 Keychain 条目读取、一次 Rune rev 升级演练并记录耗时（补丁清单、`check_rune_pins`、无窗口快照差异）。

**Windows 限时验证**（任一失败则重新评估 Windows 范围，不触发回到 A）：选区读取覆盖率矩阵（含 UIA 超时降级）、一次选区写回（`SendInput` Unicode 键入与受控粘贴各试一次）、Windows.Media.Ocr 中日英样张、可交互覆盖层三项（点复制后原应用仍是前台、Esc 能关闭、编辑框能用中文输入法）、低级钩子按键延迟、transcribe.cpp 在 Windows CI 从源码编过。

### 阶段 1 macOS 对齐

前置条件：SwiftUI 版完成一次全量真机走查并记录结果作为对照基线；先改写 [NATIVE-WALKTHROUGH.md](release/NATIVE-WALKTHROUGH.md) 中依赖系统控件的条目（至少第 1 节），写明 Rune 版的期望。

1. **纯规则下沉**：把无平台依赖的规则（`ComposeSession` / `ComposeQueue` / `ComposeRules`、`SpeechRules`、`HotkeyConflict`、`PanelRules`、`SettingsRules`、`VoiceDelivery` 决策、Esc `Claims`、模型下载管理）连同测试移植到 `umuo-app`。默认不让 SwiftUI 版经 FFI 改调（§11）。有状态的视图模型（`PanelState`、`SettingsModel`、`OnboardingModel`）与依赖 AppKit 的 `EscapeRouter` 在 Rune 外壳里直接用 Rust 重写。
2. **按 [验收清单](PRD-CONFORMANCE.md) 逐项移植**：浮窗、撰写窗、原地替换、OCR、语音、设置、历史、引导、更新器，以及 §4 补出的各行。开发构建保留四条快捷键规则：暂停时注销、逐键清空、录键期间挂起、开发构建默认不注册（`--hotkeys` / `--no-hotkeys`）。
3. **第二个止损点**：浮窗、撰写窗、语音浮层完成后复查；VoiceOver 走查不过，或为绕过 Rune 缺陷的本地补丁超过约定数量（§11），就停在方案 A。

退出条件：验收清单每项有实现证据；`apps/macos/Tests` 的每个测试文件标注为已移植 / 由某 Rust 测试覆盖 / 因系统控件消失而作废，用例总数的减少有说明，附文件对照表；与走查基线逐项对比，退步项逐条列出并由维护者确认接受；语言切换、回落英文、读屏播报通过；用现版本存两个以上供应商的 Key，升级后逐个读取、改写、删除其一，其余不受影响；PopClip 冷启动发来的链接能翻译，终端 `open 'umuo://translate?text=x'` 被忽略。

### 阶段 2 macOS 切换

1. 首个 Rune 版公开发布前，用测试 appcast 地址走通三段：SwiftUI N → Rune N+1；Rune N+1 → Rune N+2（必须发布前验证：更新器坏了之后重发任何版本用户都收不到）；Rune N+1 → 更高版本号的 SwiftUI 版（回滚演练）。
2. 自启升级验收：旧版开着自启，升级后开关仍显示开、登录后只启动一个实例、关闭后 plist 被删除。
3. 公开发布后保留 `apps/macos/`、`umuo-ffi`、`umuo-bindgen` 一个观察期（时长 §11），期间无阻断缺陷与升级问题再删。
4. 删除前先完成：把 `packaging/` 下的 Info.plist、`umuo-signing.pem`、`umuo.entitlements`、`icon.icns` 与打包、自检脚本迁到新位置并按 Rune 版重写 `bundle.sh`；同步改 `release.yml`、`ci.yml` 的路径过滤与步骤、根 `package.json` 的 verify 命令；确认 `sign_update` 的来源不随 `apps/macos` 消失。

### 阶段 3 Windows

开始前必须做出 Windows 代码签名决定（§9、§11）。实现 Windows 平台模块、安装包、更新器；Windows 引导没有辅助功能与屏幕录制授权页，只检查麦克风隐私开关。

退出条件：Windows 走查通过，必含用例：前台为管理员窗口时的划词 / 替换 / 按住说话、多显示器混合 DPI 与 HDR 截图、中日韩 OCR、登录自启实测；官网加下载入口。

### 阶段 4 Omarchy

按 §5 实现 `platform/linux/`（只针对 Hyprland），发 AUR 包。

退出条件：Omarchy 真机走查通过，必含：主选区应用矩阵（浏览器、Electron、终端、LibreOffice、XWayland 应用、umuo 自己浮窗里选字）、多显示器与缩放下的浮窗定位、托盘菜单经 DBusMenu 弹出与图标深浅主题可见、钥匙串存储形式、粘贴等待时长、登录自启；官网与 README 写明只支持 Omarchy。

## 8. 验证方式的变化

- **测试迁移**：Swift 测试按文件迁移，附一张 24 个测试文件各自的去处（`umuo-app` 单测、平台替身测试、Rune 无窗口测试）与归属阶段的表。
- **两层自检**：(1) Rune 无窗口测试替代 `PanelLayoutSelfTest` 与视图模型测试；(2) 保留包内 `--selftest` 作为平台探针，对已签名的正式组装包运行，覆盖真实凭据读取、Host 回调、快捷键注册、截图权限、朗读，无权限时标记跳过（Rune 无窗口运行会跳过 `on_ready`，测不到这些）。发行包不开 Rune 的 `tooling` feature，由 umuo 自己的 `--selftest` 入口调 `rune::tooling::headless_run`。
- **保留的启动参数**：`--preview-ui` 系列（`--preview-window`、`--preview-voice`、`--preview-dark`、`--preview-locale`、`--preview-ocr`，用内存假设置）、`--settings`、`--hotkeys` / `--no-hotkeys`；同步更新走查的「静态界面预览」一节。
- **verify**：`bun run verify` 保持单机命令，按当前系统跑对应子集（沿用 `verify.sh`「非本平台跳过」的写法）；CI 用各平台 job 调同一脚本，矩阵只存在于 CI；Omarchy 打包冒烟用 Arch 容器构建 AUR 包。
- **九语言键齐全测试**：对应现有 `L10nTests`。
- **替身**：平台模块用替身隔离真实 Keychain / 凭据管理器、剪贴板、按键与供应商端点，延续现有约定。

## 9. 风险

| 风险 | 应对 |
| --- | --- |
| Rune 为预发布：仓库约六周、无 tag 与 release、日均约百次提交、不收 PR、补丁清单本身在变（Hex 所钉 rev 是 6 项，当前 9 项）、macOS 测试不随 PR 运行；Hex 团队就是 Rune 团队，遇到框架缺陷只能提 issue 等 | 依赖面收窄到视图、overlay、tray，系统集成不用 Rune API；rev 选取与升级规则见 §3；只允许本地 `[patch]` 级小补丁并记入清单，需要长期维护 fork 才能解决的问题视为止损信号；卡住时停在已验证 rev，连续 N 周无法升级且有阻断缺陷则回到方案 A（N 见 §11） |
| macOS 观感不如系统控件，VoiceOver 体验可能退步 | 阶段 0 放弃判据含 VoiceOver；阶段 1 第二止损点复查；浮层用 `system_material` 保留原生玻璃 |
| 迁移期两套实现并存 | 阶段 1 期间 SwiftUI 版只修缺陷不加功能 |
| Windows 原地写回无参考：控件身份可得（RuntimeId，待实测），缺的是选区级写入 API | 见 §4 写回行；首版范围待定 |
| Windows 读选区无参考：`TextPattern` 在 Chromium / Electron / 终端覆盖不一 | 降级顺序 TextPattern → 模拟 Ctrl+C + 剪贴板守卫；阶段 0 记录覆盖率矩阵 |
| 提权窗口（UIPI） | 定为已知限制：不申请 uiAccess、不以管理员运行；`SendInput` 返回数量不足或前台进程完整性更高时给明确提示、译文留在剪贴板；按住说话加超时兜底 |
| 低级键盘钩子被系统静默摘除 | 前台切换与定时器重装、看门狗 |
| 更新器：内嵌 Sparkle 与 Rune 共存未实测；自研属安全敏感工作；Windows 端 EdDSA 校验无参考 | 阶段 0 验证共存；自研清单见 §4；阶段 2 发布前走通三段升级 |
| Windows 代码签名：开启 Smart App Control 的 Windows 11 直接拦截未签名程序且没有按应用放行的入口，不能类比 macOS 自签名；签了名也要积累 SmartScreen 信誉；未签名的全局键盘钩子加模拟输入可能被安全软件误报（后两点未取证） | 阶段 3 开始前做出签名决定（先评估面向开源项目的免费签名与个人可用的托管签名，资格限制需核实）；若仍未签名首发，写明 Smart App Control 开启的机器不支持，官网给 SmartScreen 操作截图，Windows 版改为手动触发发版 |
| Hex 与 umuo 语音输入功能重叠 | 跨平台的重点放在翻译、OCR 与 BYOK；语音在 Windows 可晚于翻译上线，Omarchy 不做 |

## 10. 采纳时要改的文档

- [PRD](PRD.md) §1、§3、§8、§9、§12：平台范围与「不扩展其他平台」、非功能要求、技术栈、发行包架构（Windows x64，ARM64 仅 CPU、可晚于 x64；Linux 仅 Omarchy x86_64，aarch64 视 Rune 与依赖能否构建再定）与 Windows 最低系统版本。
- [AGENTS.md](../AGENTS.md)：分层（去掉 Swift 与 FFI）、UI 约束、开发与验证命令。
- [架构](ARCHITECTURE.md)：§1 全貌、§2 分层、§2.1 Host 表。
- [发布手册](release/RELEASE.md)：两端打包、更新器与签名；AUR 包的发布与自动更新流程。
- [真机走查](release/NATIVE-WALKTHROUGH.md)：改写依赖系统控件的条目与「静态界面预览」一节，新增 Windows、Omarchy 走查。
- [验收清单](PRD-CONFORMANCE.md)：各条证据从 Swift 文件改指 Rust。
- 工程文件：`release.yml`、`ci.yml`、根 `package.json` 的 verify、`bundle.sh` 与 `packaging/` 下四个文件、`scripts/sparkle-appcast.ts`（签名工具来源、`minimumSystemVersion`）、Info.plist 多语言与 Windows 安装包语言。
- README 与八个译本：系统要求与安装方式。

## 11. 待维护者拍板

带「建议」的是审查给出的默认做法；未拍板前按建议推进。维护者 2026-12-03 已读完全部问题，决定逐阶段推进：有明确建议的先按建议定下，其余到对应阶段开始前再定。

**开工前（阶段 -1、0）：**

1. ~~**迁移期隔离方式**~~：**已定（2026-12-03）**，用独立 workspace `apps/desktop/`，不在发版触发路径内，可持续合入 `main`。
2. **最低系统版本**：是否守住 macOS 14？Hex 最低是 15，Rune 在 14 上没有先例。阶段 0 若在 14 上不过，是抬高最低版本（同步 appcast 的 `minimumSystemVersion`，放弃一部分老用户）还是放弃方案 B？
3. **止损阈值的具体数字**：阶段 0 的内存倍数、空闲 CPU、冷启动时间上限；Rune 连续几周无法升级且有阻断缺陷就回到 A；阶段 1 允许的本地 Rune 补丁数量；阶段 2 删除 `apps/macos/` 前的观察期长度。
4. **基线补测**：**已定（2026-12-03，按建议）**：同意补测，作为阶段 -1 的任务。原问题：是否同意在阶段 0 之前先补做现 SwiftUI 版的全量真机走查、release 性能基线与 Sparkle N → N+1 真机验收？不做就没有对照基线。建议同意。
5. **macOS 更新器**：**已定（2026-12-03，按建议）**：保留 Sparkle.framework；与 Rune 不能共存时怎么办，等阶段 0 实测结果再定。原问题：建议保留 Sparkle.framework（升级链零变化），自研只作后备。是否接受「全 Rust」目标下长期内嵌一个 ObjC 框架？若阶段 0 发现它与 Rune 事件循环不能共存，是自研还是回到方案 A？
6. **Swift 桥接**：**已定（2026-12-03，按建议）**：允许少量 Swift 桥接。原问题：是否允许 macOS 保留少量 Swift 桥接（OCR、朗读等），还是坚持全部用 objc2 重写？建议允许。
7. **Windows 限时验证失败时**：收窄 Windows 范围继续做 macOS 迁移，还是视为方案 B 的收益不成立而回到 A？

**阶段 1 开始前：**

8. **纯规则下沉的做法**：**已定（2026-12-03，按建议）**：只把规则与测试移进 `umuo-app`，SwiftUI 版原样不动。原问题：建议只把规则与测试移进 `umuo-app`，SwiftUI 版原样不动（省 FFI 废工、不给在售版本引入回归）；另一种是让 SwiftUI 版经 FFI 改用下沉后的规则并随正常发版发出（放弃 Rune 时这部分不白做，但每批合入都触发发版和一次 Keychain 重新授权）。

**阶段 3 开始前（Windows）：**

9. **代码签名**：阶段 3 前申请签名（开源免费签名或托管签名），还是未签名首发并接受 Smart App Control 开启的机器无法运行？未签名时 Windows 版是否改为手动触发发版？
10. **静默替换**：接受走键盘通道（`SendInput` 键入或受控粘贴，与 macOS「没有 ⌘V 兜底」的前提不同），还是首版只做浮窗「替换原文」？
11. **默认键位**：语音、语音翻译、划词、替换、截图各用什么键（建议起点是语音按住右 Ctrl、其余用 Ctrl+Alt 组合；连按 Ctrl 是否与常见工具冲突未核实）？是否允许单按 / 连按 Alt、Win 这类需要吞键的手势？
12. **首版范围与最低版本**：语音、朗读、原地替换、ARM64 哪些首版做、哪些晚做？Windows 最低系统版本定在哪？
13. **更新清单**：独立的 Windows 清单，还是与 macOS 共用 appcast 并标 `sparkle:os="windows"`（须用现行 Sparkle 2.10 实测）？是否考虑 WinSparkle（C++ 库、自带界面，与全 Rust 方向不一致）？
14. **`umuo://` 在 Windows 与 Omarchy 上**：**已定（2026-12-03，按建议）**：首版不注册。原问题：首版不注册（建议），还是改成「收到链接只填入浮窗、用户点击后才请求」？

**阶段 4 开始前（Omarchy）：**

15. **API Key 存储**：默认钥匙串无密码且可能是明文文本格式，是否接受并在隐私说明里如实写明，还是要求用户先设钥匙串密码才允许保存？
16. **撰写窗**：无法检测安全输入时，保留粘贴还是降为只复制？
17. **支持范围**：最低版本定 4.5（稳定版，没有 `o.universal_paste`）还是 4.6？是否出 aarch64 包？
