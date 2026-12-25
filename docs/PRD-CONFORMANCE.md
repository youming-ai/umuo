# PRD 实现与验收清单

按 [PRD v0.8](PRD.md) 逐项记录实现证据与剩余验收。开发次序见 [首版开发计划](IMPLEMENTATION-PLAN.md)，手动验证按 [原生真机走查](release/NATIVE-WALKTHROUGH.md) 执行。

- ✅ 已有实现和自动验证。真机或发布进度以各条目的记录为准。
- 🟡 已有基础，仍需调整或补充验收。
- ⬜ 尚未实现或验证。

## 文字翻译

| 编号 | PRD | 要求 | 状态 | 实现证据与剩余验收 |
| --- | --- | --- | --- | --- |
| T1 | §5.2 | AX 取词、复制降级与剪贴板保护 | ✅ | `Platform/Selection.swift`、`Pasteboard.swift`、`ControlledPaste.swift`；2026-11-11 补齐快照与最终核验期间的 `changeCount` 检查，变化则停止借用，撰写窗不再以失败复制兜底覆盖新内容；读取格式返回 nil 也检查时间预算，超时不继续读取后续格式；复制降级使用短时只读事件监听，用户新按键或鼠标操作后保留当前内容；慢复制在同一次有界轮询内处理，恢复后不再覆盖任意变化；`VoiceDeliveryTests` / `PasteBackTests` / `ClipboardFallbackTests` 使用假剪贴板覆盖；无输入事件的外部程序化写入来源仍无法完全区分；2026-11-13 修复源应用写入落在轮询读取期间时被误判为用户插手、放弃取词且不还原的竞态。Swift 规则/selftest 已有，真实应用兼容继续走查 |
| T2 | §5.1–5.2 | 非激活流式浮窗、复制/朗读/钉住/拖动/缩放 | 🟡 | `Panel/`、`Platform/Speech.swift`；#107 通过 `FloatingPanelChrome` 使用非激活系统面板，顶部拖动、四边缩放；2026-11-12 参考 Bob 重排为原文、译文与底部操作分区，正文使用系统文本底色、供应商与目标语言独立成行、计量收进详情提示；macOS 26 使用 `floatingSurface` Liquid Glass，14–15 回落系统材质；#116 输入法组字中按 Esc 只取消组字、不关浮窗不取消翻译，原文超过三行可展开/收起、新翻译开始时收回；2026-11-06 修复 v0.2.14 显示划词浮窗时 `NSHostingView.windowDidLayout` 反复增高窗口导致的 `NSGenericException`，改由 AppKit 容器持有尺寸；`PanelLayoutSelfTest` 在完整 SwiftUI 事件循环覆盖显示、长原文、流式更新、缩放、报错重开与共用外壳的撰写窗，接入 `verify.sh selftest`；2026-11-13 统一三个浮层的玻璃外壳与内嵌阅读区，翻译浮窗将长提示放入滚动区，复制改为带文字的主要操作；`PanelWindow.noticeLayout` 覆盖四语言最小尺寸与长提示，`VoicePanel.layout` 用正式浮层的定高函数核验长结果撑开窗口；焦点、拖动、玻璃合成外观与多显示器仍需真机验收；2026-11-20 自动收起覆盖全部入口：看门狗改以浮窗出现时的前台应用为参照，截图 OCR 不再豁免，可见期间另用全局鼠标监听处理点击外部（含源应用内）；钉住与框选进行中不收起，自动收起不作废之后的快捷键；规则由 `panel.rs` 与 `PanelRulesTests` 覆盖，点击外部、OCR 结果切走收起、框选期间不收起待真机；浮窗先按光标上下的空间定位置和高度，重试或 OCR 重译时同步当前布局。Swift 回归覆盖较矮屏幕、关闭重开与钉住后重译，真机继续按走查 2.10；2026-12-01 复制成功后按钮切换为「已复制」并播报，结果换掉即恢复，`PanelSessionTests` 覆盖，真机按走查 2.4；2026-12-25 修复流式输出中再按快捷键时，旧请求取消后的自动收起把正在取词的新按键一并作废，`PanelTriggerInvalidationTests` 覆盖，浮窗先收起再弹出的观感待真机 |
| T3 | §5.3 | 简单输入翻译窗 | 🟡 | `Compose/`：第四批已移除回译与临时换模型，保留源/目标语言、自动翻译、复制与复制粘贴；#107 共用系统面板外壳与按系统版本切换的材质；#116 记下发出翻译时的原文与语言，只有与当前输入一致时才可提交，旧译文不会被提交；关掉自动翻译时页头给出「翻译」按钮，⌘T 同效；2026-11-12 合并语言顶栏、增加原文/译文分区与空态，自动翻译和手动翻译移至底部，复制/粘贴按钮精简快捷键文字为悬停提示；`PanelLayoutSelfTest` 改为真实 `ComposeView` 覆盖初始/最小尺寸；审查修复将提交提示移入滚动内容区，并通过真实控件布局锚点验证四语言长提示下的关闭、翻译与提交按钮不越界；2026-11-13 输入与译文合并为内嵌阅读区，底栏使用 `ViewThatFits` 在窄窗口分行，保留四语言最小尺寸操作边界自检；直接输入、粘贴回原应用仍待真机验收 |
| T4 | §5.4 | 选区或整框原地翻译，失败不改原文 | 🟡 | `Platform/AXWriteBack.swift`、`umuo-app/src/translate/`；取词时保留 AX 控件身份凭据，写回前通过 Host 复核，避免同应用相同文本的其他输入框被覆盖；`FocusIdentityTests` 覆盖身份区分及粘贴前校验失败恢复剪贴板；浮窗粘贴获得锁后重新核验控件与安全输入；真实应用与同应用焦点变化待验 |
| T5 | §5.2 | 单词语境释义与朗读 | 🟡 | `umuo-core/src/word_card.rs`、`Panel/WordCardView.swift`：第四批只保留词、发音、语境释义与朗读；真机待验收 |
| T6 | §5.2 | PopClip 扩展经 `umuo://translate` 弹浮窗翻译 | ✅ | `App/ExternalURL.swift`、`PanelTriggers.swift` 的 `translateExternal`、`packaging/Info.plist` 的 `CFBundleURLTypes`、`scripts/popclip/umuo.popclipext`；2026-11-19 在 `willFinishLaunching` 注册 `kAEGetURL`，冷启动时文本暂存到 Engine 打开后再翻，打开失败由浮窗说明内核状态；只认 `translate`，文本由调用方给出，不取词、不写回，因此不经取词黑名单（PopClip 自带按应用排除）；任何应用或网页都能打开该链接，所以按发送方审计令牌核验代码签名（PopClip 的 Team `6W6K75YWQ9`），其余来源不进流水线、不读 Key；外部请求先登记并记为等待 Start，Start 前按 Esc 或关闭也取消请求；扩展以 `app: "app.umuo.desktop"` 指定接收方、`activate: false` 不激活 umuo；`ExternalURLTests` 覆盖解析、未核验来源拒绝、冷启动暂存与等待 Start，`bundle.sh` 自检 URL scheme；2026-11-19 真机验证通过：PopClip 冷启动与热启动、源应用保持焦点、切走收起、Esc 关闭或取消 |

## 2026-12-02 客户端回归

- 翻译、附加译文与语音后处理传递结构化错误，界面按九种语言取词，取消翻译时浮窗静默收尾。事件快照、`PanelSessionTests`、`PanelSelfTest` 和 `VoiceTests` 覆盖。
- 主译文失败立即报告，仍在途的附加请求取消并发出各自的收尾事件。`tests/pipeline.rs` 用慢速 SSE 附加请求覆盖收尾及历史。
- 重存 Key 仍删除重建以记录当前构建的访问分区；删除后重建失败时写回删前读到的旧值，用户不丢 Key。撰写粘贴在最终核验拒绝安全输入并提示原因。翻译浮窗让出 Esc 时，语音仍可取消。分别由 `SettingsRulesTests`、`PasteBackTests` 和 `EscapeRouterTests` 使用替身覆盖。
- `bun run verify` 通过：Rust 全部测试（含主译文失败立即报错并停掉慢附加请求的 SSE 回归）、clippy、514 项 Swift 测试、自检与打包冒烟。真实 Keychain 授权、密码框及重叠浮层的 Esc 待真机走查。

## OCR 截图翻译

| 编号 | PRD | 要求 | 状态 | 实现证据与剩余验收 |
| --- | --- | --- | --- | --- |
| O1 | §5.5 | 系统框选、Vision 本地识别 | ✅ | `Platform/ScreenCapture.swift`、`OCR.swift`、`PanelTriggers.swift`；截图取消/空结果已有规则，真实权限待验 |
| O2 | §5.5 | 识别原文修正后重译 | ✅ | `PanelView.swift`、`PanelSession.swift`；重译保持 OCR 模式 |
| O3 | §5.5 | 截图入口收敛，取消独立静默 OCR 产品流程 | ✅ | 已移除 `ocrSilent` 动作、菜单、设置、引导与截图分支；旧字段保留但不注册，旧键位透传/复用回归与 verify 通过 |

## 语音输入与翻译

现有 `Platform/Speech.swift` 仅为朗读，不计作转写实现。Handy 源码研究已完成。

| 编号 | PRD | 要求 | 状态 | 完成证据要求 |
| --- | --- | --- | --- | --- |
| V1 | §5.11、§8 | 本地转写候选、模型与许可验证 | 🟡 | `scripts/asr-fixtures.ts`、`scripts/asr-runner.swift`、`scripts/asr-eval.ts` 及 `asr-eval.test.ts` 已完成 `transcribe.cpp` v0.4.1 与 4 份 GGUF 权重在 Apple M2 Pro 上的实测（实测条件与数据见 [开发计划阶段 B](IMPLEMENTATION-PLAN.md#阶段-b-验证本地转写引擎)）：选定 `Qwen3-ASR-0.6B-Q4_K_M.gguf`（562.3 MiB，Apache-2.0），16 条合成语音平均误差 0.67%、热推理 142.4 ms（30.6× RT）、峰值 `phys_footprint` 333.1 MB、卸载回落至 108.7 MB；平台范围已确认只针对 Apple Silicon（M 系列）+ macOS 14+；真人麦克风录音样本待阶段 C 补充 |
| V2 | §5.11、§7.4 | 模型下载、校验、取消/重试、加载/卸载 | 🟡 | `Voice/VoiceModelStore.swift`、`LocalTranscriber.swift`、`voice_session/model.rs`：首次使用才在浮层下载，`.partial` + Range 续传、超长或 SHA-256 不符即删、校验后原子改名；宿主进程内 mmap 加载、串行队列、abort 取消、空闲 300 s 卸载；`Package.swift` 以 binaryTarget 引入 transcribe.cpp v0.4.1 并校验 checksum，`bundle.sh` 拷入并签名框架、附四份许可。2026-11-11 校验任务传递取消，每个哈希块及安装前检查取消，保留完整断点且不触发预热；`VoiceModelStoreTests` 用可控校验覆盖取消与重试。真实 562 MB 下载、HF 重定向后 Range、首推 Metal 初始化时延（约 45 s；转写中由 `VoiceOverlayModel.preparingEngine` 显示「正在准备语音引擎」）待真机 |
| V3 | §5.11、§7.2 | 麦克风、按住录音、Esc 取消 | 🟡 | `Voice/SystemVoiceRecorder.swift` 使用 AVAudioEngine 录制 16 kHz 单声道音频。翻译设置只显示一个语音键，默认按住 Fn 录音，松开后自动翻译。`HotkeyCenter` 处理按住、松开与中途组合键取消。`EscapeRouter` 统一全局 Esc。授权弹框、换设备、物理 Fn 与自定义组合键待真机走查 |
| V4 | §5.11、§7.5 | 会话状态与旧结果隔离 | 🟡 | `crates/umuo-app/src/voice_session/`：纯状态机，会话号单调递增，非当前会话结果不改状态，Esc 分阶段丢弃录音/中止转写/取消后处理；`umuo-ffi/src/voice_session.rs` 导出，`VoiceController` 执行副作用；Rust 与 Swift 假音频测试覆盖迁移、重复触发、取消、迟到结果；#10 的 `VoicePostProcessor` 保留运行中旧会话的取消记录，`VoiceTests` 用延迟句柄覆盖新会话开始前后取消旧任务，迟到句柄仍收到取消；真机连按与各阶段 Esc 待验 |
| V5 | §5.7、§5.11 | 转写后自动翻译至目标语言 | 🟡 | `umuo-core/src/voice.rs`、`umuo-app/src/voice/`；FFI `Engine.start_voice`（同步启动、句柄取消、sink 回一次）经 `VoicePostProcessor.swift` 接入会话，按键固定走翻译任务，重试沿用原转写；成功且完整的结果写 `voice` 场景历史（尊重关闭记录与隐私模式）；首次引擎加载显示「正在准备语音引擎」。真机质量评估待做 |
| V6 | §5.11 | 原目标输入框交付 | 🟡 | `Voice/VoiceDelivery.swift`：按下时同步读取前台 pid 与焦点元素，后台只为该元素采集窗口、选区范围和文本；交付前依次核验权限、应用存活、前台、`CFEqual` 同元素同窗口、非安全输入和文本上下文；可写文本控件写 `AXSelectedText`（有选区替换、无则插入），不可判定或 Electron 类走受控粘贴（与取词互斥、快照剪贴板、⌘V 前复核、1 s 后仅在未被改动时恢复），非输入角色与终端拒绝；不合成回车；只交付当前会话完整结果，成功收起、拒绝保留可复制并说明原因；`VoiceDeliveryTests` 假 AX/私有剪贴板覆盖；2026-11-11 补齐快照后的焦点、安全输入、可写性与权限复核，覆盖初次 AX 写入失败后再降级粘贴的路径。`VoiceDeliveryTests` 覆盖按键后立即换框、缺少选区范围时仅放行文本未变的目标、选区范围变化或消失时拒绝。浏览器、Electron、真实快速换框和安全输入待真机验收 |
| V7 | §5.11 | 失败保留转写，音频清理，结果可复制重试 | 🟡 | `VoiceFailure` 带回转写；截断与失败在浮层显示原因、可复制可重试、不交付不记历史；`VoiceAudioFiles` 临时文件 0600、结束/取消即删、启动清扫。Esc 恰在后处理请求发出前时仍会发出一次并按会话号丢弃（与翻译流水线一致）；2026-11-13 语音浮层统一玻璃外壳、状态图标、录音计时与结果阅读区，减少动态效果时关闭脉冲；修复共用外壳关闭尺寸测量导致语音内容增长后仍被裁切的问题，仅语音开启 intrinsicContentSize；`VoicePanel.layout` 覆盖四语言模型提示、录音、处理、长结果与失败状态；根 `bun run verify` 通过（445 项 Swift 测试、窗口布局自检及签名打包冒烟）；实际桌面玻璃效果与真实语音流程仍待走查 |

`bun run verify` 已验证语音交付和双键回归，包含 468 项 Swift 测试、窗口布局自检和签名打包冒烟。真实换框、第三方编辑器及物理双键仍待验收。[真机走查 §6](release/NATIVE-WALKTHROUGH.md)

## 模型与基础体验

| 编号 | PRD | 要求 | 状态 | 实现证据与剩余验收 |
| --- | --- | --- | --- | --- |
| B1 | §2.2、§6.1–6.2 | BYOK 供应商、自定义端点、本地文字模型、必要代理 | ✅ | 引擎页和首次引导只提供 Anthropic、OpenAI、Google Gemini、DeepSeek、OpenRouter、Groq、xAI / Grok、Ollama 和自定义端点。Ollama 的两种方式在界面共用一个入口，本地地址可覆盖，Cloud 使用独立 Keychain 条目与官方 HTTPS API。已配置的旧供应商保留运行兼容。自定义端点使用 `customAnonymousBaseUrl` 保存无鉴权 HTTP(S) 地址，切回 API Key 后读取原地址。Rust 回归覆盖目录、Cloud URL 和 Bearer 鉴权、无鉴权模型列表和翻译；Swift 回归覆盖鉴权切换与首次引导。`bun run verify` 通过，含 438 项 Rust 测试、485 项 Swift 测试和原生打包冒烟。局域网服务已直连验证，Ollama Cloud 实际凭据请求和桌面操作待走查；只有当前使用中的旧供应商可在引擎页维护，选择器不新增旧选项；模型列表按供应商、鉴权和地址失效，首次引导的无鉴权端点收到练习译文后才标记可用。Swift 回归覆盖这三条路径，真机继续走查 |
| B2 | §6.4 | Keychain、Key 永不回显、配置保留未知字段 | ✅ | `Platform/Keychain.swift`、`SwiftHost.swift`、`settings_patch.rs`、`config_io.rs` |
| B3 | §6.3、§7.5 | 取消、超时、长文分片与截断保护 | ✅ | `umuo-core/src/chunk.rs`、`transport.rs`、`umuo-app/src/translate/`、`tests/pipeline.rs`；FFI 任务入队前建立结束守卫，panic 与运行时关闭（含首次执行前丢弃）均补发失败；`engine.rs` 回归覆盖 1000 个排队请求各收尾一次；2026-11-12 修复 HTTP 错误正文读取期间取消失效，`transport::tests::cancellation_interrupts_a_stalled_http_error_body` 用本地 429 桩覆盖正文挂起后取消，避免继续等满 10 秒错误体超时；测试桩处理请求头/正文 EOF，并为接入和读写设置超时，断开客户端回归覆盖清理不再空读卡死 |
| B4 | §5.9 | 基础本地记录及关闭记录 | 🟡 | `History/`、`umuo-store`、`history.rs`：第四批移除收藏与来源/模型筛选，保留搜索、删除、清空、复制、再次编辑与关闭记录；旧收藏数据保留；#105 的清空确认改为异步窗口附属警告表单，回车取消；#107 将搜索与清空移入系统工具栏（`HistoryWindowController`），保持搜索防抖，无记录且无搜索条件时禁用清空；历史窗已改系统 List，保留完整译文与文本选择，重载清理失效选择、删除前核验可见记录，`HistoryTests` 覆盖选择与删除回归；#116 多读一条判断是否还有更多，末尾显示「已显示最近 N 条 · 显示更多」；历史跨页改用记录 id 游标，超过 500 条仍可继续读取，`HistoryTests` 与存储层回归覆盖跨页新增/删除不重复、不跳行 |
| B5 | §7 | 单一当前模型、菜单/快捷键/设置/首次引导收敛 | 🟡 | 已收敛为四个活跃文字/OCR 动作，退役键位不注册/不冲突；第二批已移除风格/术语管理及注入；第三批统一为一个当前模型，移除分场景/备用模型、本机自动回落、月度上限与费用报表，见依赖清单；#105 的设置说明常显、模型使用可编辑系统组合框、导入选文件后执行、导出结果与访达定位单独显示；首次引导改分组 Form、共用权限行与本地化窗口标题；#114 提高菜单栏模板图标清晰度；#116 快捷面板读取期间切换的暂停状态以用户操作为准，首次读取失败也能显示；`OnboardingModel` 将草稿 Key 状态与已保存首选引擎完成度分开，未探测本机模型、切换草稿与保存失败回归由 `OnboardingModelTests` 覆盖；本机探测在 Key 状态等待后重新检查引导是否结束、首选是否变化，完成/关窗/切换首选的迟到结果回归已覆盖；2026-11-11 `DraftField` 按编辑版本与焦点保护新草稿，失败仅回滚仍属于原提交的内容；`OnboardingModel.saveKey` 捕获草稿版本与模型，供应商、Key、模型、端点变化或引导结束后丢弃迟到的界面与首选更新；`DraftFieldTests` / `OnboardingModelTests` 覆盖；#44 每个快捷键可清空：录键框旁的清空按钮存空串，`HotkeyCenter.plan` 区分缺字段（回落兜底键）与留空（不注册、不记注册失败），语音浮层不显示空键名、录音中无键名时提示 Esc 取消，首次引导在清空的键位写「未设置」，`AppShellTests` / `VoiceTests` / `HotkeyEditorTests` 与 `settings_patch` 的空串往返回归覆盖。界面与权限需真机验收，清空后按原键无反应、菜单栏入口照常可用按真机走查 7.10；2026-11-26 连按修饰键依赖「输入监控」：`ModifierTap.start` 启用后核对 `CGEvent.tapIsEnabled`，系统停用（缺输入监控）即按启动失败上报，设置翻译页显示 `prefs.hotkey.tapFailed`；配了连按键时引导与权限页列出输入监控（`CGPreflightListenEventAccess`，`Privacy_ListenEvent`），检查权限时授权即补启动监听、无需重启；`SettingsRulesTests` / `RulesTests` / `L10nTests` 覆盖，缺授权与补授权按真机走查 A1b；2026-11-26 按代码审查修复：⌘C 取词超时且源应用只写入非文本时还原原剪贴板（`ClipboardFallbackTests`）、历史保留期改短先确认（`SettingsModelTests`）、钥匙串读不出与未配置分开显示、撰写窗提示随改原文与重新唤出清除、系统语言不在四种界面语言内回落英文（`L10nTests`）、词卡结果读屏播报（`PanelStateTests`）、截图框选期间浮窗让出 Esc、`DraftField` 编辑期间外部值变化且未改动时不提交旧值（`DraftFieldTests`），真机按走查 5.6、7.11–7.13；2026-11-26 划词报「目标应用已切换」：划词读取改为 AX 取不到前台时退回 NSWorkspace、焦点控件不属于前台应用时改向前台发 ⌘C（原地替换仍严格），每处拒绝把原因写入统一日志（subsystem `app.umuo.desktop`，category `selection`），划词文案改为 `error.selectionTargetChanged`；`SelectionOwnerTests` 覆盖，真机按走查 2.9；2026-11-27 低优先级审查修复：暂停时注销组合键、受控粘贴标记临时内容、⌘C 降级忽略按键自动重复、自启核对登录项指向当前程序、语音「已复制」不跨重试、浮窗所有入口登记等待中请求、语音终态播报带原因、换供应商清旧错误、录键与引导步骤读屏标签、历史失败原因不被重载抹掉、草稿框规范化回显、语音输入设备读缓存；真机按走查 7.14–7.16；2026-11-27 首次引导与设置对齐：欢迎页补语音输入 / 语音翻译键位，语言步改用设置里目标语言、第二目标语言的标题与说明并指向正确的设置页，模型步供应商标「（本机）」、本机供应商不显示 Key 行并说明如何改用、Key 行与权限步的标题、说明、按钮改用设置的同一份文案（删除 16 个重复的引导文案键），权限说明不再写死「两项」、屏幕录制补「授权后通常需重启」；真机按走查 A1c；2026-11-30 翻译浮窗支持左右 / 上下两种布局（设置 → 通用「浮窗布局」，`panelLayout`，默认左右，窄于 560pt、无原文或查词时自动上下排），窗口高度按内容自适应：视图同一轮布局量整体高、滚动区高与内容高，`PanelRules.fittedFrame` 在光标下方固定顶边、上方固定底边，封顶为固定边到屏幕边缘的空间与 70% 屏高，用户拖过大小后本次不再自动调；`PanelRulesTests` 与 `settings_patch` 覆盖，静态预览 `--preview-ui --preview-window=panel [--preview-stacked]` 已核对深浅色；真机按走查 2.10 |
| B6 | §8 | 无障碍、原生交互、九语言界面（与官网一致） | 🟡 | `Localizable.xcstrings` 与原生控件已有；2026-11-12 `SettingsPaneController` 改为不可折叠的原生分栏侧栏，详情保留系统分组表单，窗口默认 820×600；同步分区、窗口标题及图标辅助功能文案，`SettingsPaneLocalizationTests` 覆盖首次载入、四语言切换、保存失败回滚与分栏选择同步；菜单栏标题改用当前界面语言，提示/错误行、OCR 编辑器与暂停开关改用原生控件；新增文案、VoiceOver、键盘、输入法、对比度和减少动态效果需真机验收 |
| B7 | §6.4、§8 | 老用户配置、历史、Key、登录项兼容 | 🟡 | 标识与存储路径保留；精简迁移及正式包升级仍需验收，旧迁移不改写 |

## 开源与官网

2026-11-02 起不收费、MIT 开源：取消买断与订阅，删除 10-30 实现的客户端许可证/试用门控、Worker Waffo 收费与官网购买/激活。
2026-12-23 起改为 7 天试用后买断激活（见 C8）；C6、C7 记的是 2026-11-02 当时的状态，收费部分已被 C8 取代。

| 编号 | PRD | 要求 | 状态 | 实现证据与剩余验收 |
| --- | --- | --- | --- | --- |
| C5 | §5.12、§10 | MIT 许可与开源 | ✅ | 整个仓库（含 `site/`）为标准 MIT 文本（GitHub 可识别），名称与图标说明移至 README；历史压成里程碑并脱敏，2026-11-02 以干净历史重建并公开 github.com/youming-ai/umuo；官网 `SOURCE_PUBLIC` 打开。2026-11-12 完成第三方许可核查（基于 crate 声明的 SPDX 元数据与发布包内许可文件）：`THIRD_PARTY_NOTICES` 按类别登记编进二进制的 111 个 Rust crate（绑定生成工具拆到 `crates/umuo-bindgen`，不再进正式包的依赖图）（含 uniffi 的 MPL-2.0 与 bundled SQLite）、Sparkle 2.10.0 与 transcribe.cpp；`scripts/third-party-licenses.ts` 按 `Cargo.lock` 生成全部 crate 的许可原文，`bundle.sh` 随包写入 `Contents/Resources/Licenses/`（`rust-crates.txt`、`Sparkle/LICENSE`、`transcribe.cpp/`）并在冒烟里断言 |
| C6 | §5.12 | 客户端与服务端无收费路径 | ✅ | 客户端删除 `License/`（7 个文件）与 `LicenseTests`、`ActionRouter.gate`、设置许可证页、引导试用说明、46 个文案 key 与 `umuo://` URL scheme；Worker 删除 checkout/webhook/`/api/license/*`、`billing.ts`、`waffo-setup.ts`、`@waffo/pancake-ts` 与 `LICENSES` KV 绑定。2026-12-03 核对 Cloudflare：`umuo-licenses` KV 已不存在，Worker `umuo` 无 secret；Waffo 后台商品已由维护者手动清理 |
| C7 | §11 | 五语言官网免费开源文案；官网只有首页，不再提供条款与隐私页 | ✅ | 删除 `/activate`、购买按钮、`/pricing`、`/terms` 与 `/privacy`（旧地址返回 404）；页脚只留版权与语言切换；`SOURCE_PUBLIC` 已为 true，页眉显示 GitHub 源码链接；内容测试禁止收费时代表述。触屏语言菜单使用两列布局，选项高 44 px。390×844 和 320×568 触屏模拟核验菜单尺寸、浅深色、原地切换与 cookie 持久化，1280×720 桌面核验单列菜单。语音演示展示快捷键与首次下载提示；官网验证通过 101 项 Vitest 和预渲染构建 |
| C8 | §5.12、§9.6、§11 | 7 天试用与买断激活（2026-12-23）：到期停用翻译、截图翻译与语音；老用户永久免费；设置「许可证」页激活、解绑、复制密钥；24 小时验证、14 天离线宽限 | 🟡 | 客户端：`License/`（`LicenseManager`、`LicensePolicy`、`LicenseClient`、`LicenseGate`、`LicensePage`），门控接在 `PanelController.blockedByLicense`、`ComposeSession.send`、`VoiceController.press` / `retry`；`bundle.sh` 正式组装写入并自检 `UmuoLicenseRequired`；九语言 `license.*`、`prefs.license.*`。`LicenseTests` 覆盖老用户判定各情形、每条入口的拦截、在途任务完成、激活与解绑、验证与宽限，`ComposeTests`、`VoiceTests` 覆盖撰写窗与语音；`bun run verify:macos` 通过（2026-12-23）。待验证：正式包真机上从旧版更新、全新安装、到期与钥匙串锁定；与上线后的 Worker 联调；Waffo 恢复收款后走通购买 → 激活 → 解绑。客户端在那之前不发布 |

## 更新与发布

| 编号 | PRD | 要求 | 状态 | 实现证据与剩余验收 |
| --- | --- | --- | --- | --- |
| R1 | §12 | Sparkle 代码与签名清单链路 | 🟡 | `App/AppUpdater.swift`、`bundle.sh`、`scripts/sparkle-appcast.ts`、`release.yml`：SUFeedURL 为 GitHub `releases/latest/download/appcast.xml`，enclosure 指向同版本 Release 的 `umuo.app.tar.gz`；正式包改用固定自签名证书（公钥随仓库、私钥在发布 Secrets），嵌套框架统一签名；2026-11-06 本机 arm64 release、主应用/框架/DMG 签名验证与包内自检（75 通过、9 项 TCC 跳过）通过；CI 导入脚本改为临时 runner 管理员域的非交互代码签名信任，记录阶段并限制两分钟；假命令回归覆盖授权失败不导出配置、临时 p12 清理及本机拒绝执行；Release 第 16 次运行已验证非交互导入成功；继续补齐 runner 钥匙串搜索列表及实际试签检查，防止查得到身份但 codesign 无法签名（Release 第 17 次运行已验证真实试签、主应用及嵌套框架自签名、Sparkle 更新包验签与正式 v0.2.17 发布成功）；普通门禁仍为 ad-hoc，N → N+1 与首次身份迁移未实测 |
| R2 | §12 | 正式密钥、GitHub Releases 分发、N → N+1 更新 | 🟡 | 合入 main 自动发正式 Release（标 Latest，附件 `umuo-v<版本>.dmg` / `umuo.app.tar.gz` / `appcast.xml`），官网 `/download/macos` 302 到最新的 `umuo-v<版本>.dmg`，R2 已下线；GitHub 和 Sparkle 共用自动生成的更新说明，工具测试覆盖内嵌 Markdown、XML 转义和空说明回退，已用真实 GitHub 说明验证清单可解析；原生弹窗渲染及 GitHub 下载、验签、替换、重启待真机走查 |
| R3 | §8、§12 | Developer ID、公证、Gatekeeper、DMG 与系统权限 | 🟡 | 2026-12-09 本机以 Developer ID 组装 0.2.999：`.app` 与 `.dmg` 公证均 Accepted 并 staple，`spctl` 显示 `Notarized Developer ID`，包内自检通过、未加关闭库校验权利；Release 工作流改为导入 Developer ID 并公证。待验：首个正式产物的拖装、TCC 与 Keychain 升级记录 |
| R4 | §8、§12 | Apple Silicon 真机、原生 release 性能 | ⬜ | 按 [真机走查](release/NATIVE-WALKTHROUGH.md)「性能测量」新测，旧 Tauri 数字不算通过 |
| R5 | §12 | 官网直装与 Homebrew | 🟡 | 官网直装经 GitHub Releases 已打通（Developer ID 签名并公证）；Homebrew Cask 未建立。旧 Tauri 用户桥接不适用：没有旧 Tauri 用户，相关代码与脚本已删除 |

## 精简与验证

2026-12-07 九语言文案（B6、C7、V3）。官网首页的功能导读、快捷键演示与下载步骤同步润色，补充本机模型配置路径。客户端的 String Catalog 更新首次引导、划词快捷键与语音翻译提示，覆盖九种界面语言。官网与语音浮窗均按十进制 MB 显示模型大小，默认模型约 590 MB。官网 `verify` 通过 123 项测试、预渲染和 Worker 构建。浏览器检查了九种语言的四个演示，1280×720 下保持一屏，390×844 下无横向滚动。根目录 `bun run verify` 通过 515 项 Swift 测试、九语言窗口布局自检和签名打包冒烟。真实权限、首次下载和语音写回按 [真机走查](release/NATIVE-WALKTHROUGH.md) 复验。

2026-12-04 设置页与 Dock（B5）。「翻译」集中显示五个快捷键，键帽右侧提示可录制。目标语言、第二目标语言、同时译成、母语与按 App 记忆归入「翻译语言」。首次引导同步新位置。`SettingsWindowController` 在打开设置时切换为普通应用，关闭后恢复原激活策略。已用原生浅色和深色预览检查设置表单与键帽对齐。`bun run verify:macos` 通过 513 项 Swift 测试、两次打开和关闭设置的 Dock 激活策略自检、布局自检与打包冒烟。Dock 切回最小化窗口按 [真机走查 §1.7](release/NATIVE-WALKTHROUGH.md#1-外观系统样式) 复验。

2026-12-04 浮窗外观（T2、T3、V3）。`FloatingSurface`、`ReadingSurface` 与 `PanelButton` 将官网的暖纸和咖啡色用于原生浮窗，保留系统材质与按钮状态。撰写窗的阅读区次要文字与底色对比度在浅色为 5.35:1、深色为 4.87:1。空原文隐藏滚动条，手动翻译完成后将强调动作切到复制。已用原生撰写窗预览截图核对浅色和深色。`bun run verify` 通过 26 项工具测试、451 项 Rust 测试、513 项 Swift 测试、原生布局自检和签名打包冒烟。旧系统材质、增强对比度与减少透明度按 [真机走查 §1.4](release/NATIVE-WALKTHROUGH.md#1-外观系统样式) 复验。

2026-12-04 快捷键重设（T1、T3、V3、B5）。`Settings::default` 默认使用 ⌥D、⌥A、双击 Shift、⌥S、按住 Fn。`PanelTriggers` 的无选区路径报告取词结果，撰写入口独立。`AppModel` 把唯一语音键接到翻译任务，旧独立语音翻译字段保留但不参与注册和冲突检查。撰写窗改用 Workspace 取得来源应用，交付时仍以 AX 核验前台。调试构建的原生窗口探针各测三次，从调用撰写入口到首次窗口可见由 114–118 ms 降至 25–30 ms。`ComposeController.toggle` 自检覆盖同步显示与收起。正式包性能、物理快捷键和真实输入框交付按 [真机走查](release/NATIVE-WALKTHROUGH.md) 验收。

2026-12-04 快捷键一次性重置：`Settings::load` 对 `hotkeyDefaultsVersion` 低于 `HOTKEY_DEFAULTS_VERSION`（=1）的旧文件把划词、闪电替换、撰写、截图、语音五个键换成新默认（含自定义过的），去掉 v0.2.59 写入的 `hotkeyDefaultsV2` 标记，置版本并写回，只跑一次。取代 v0.2.59 只补空撰写键的迁移（老用户键位没变过来）。`legacy_hotkeys_reset_to_new_defaults_once` 覆盖；`cargo test --workspace`、clippy、fmt 通过。

2026-12-04 咖啡色强调色统一：`coffeeTint()` 加在设置、历史、引导、快速面板与浮窗的根视图；固定按钮改用咖啡色实心样式，录音图标改用 `.tint`，代码里不再有 `accentColor`。`verify.sh test` 511 项通过。焦点环、菜单高亮跟随系统强调色，不受影响。

2026-12-04 删除语音整理（V3）：唯一语音键松开后固定翻译，同语言整理已无入口，整条删除。`umuo-core::voice` 去掉 `VoiceTask` 与整理指令，`build_system_prompt` / `build_request` 只生成翻译指令，保真与防注入规则不变；`VoiceRequest::tidy`、`VoiceOutput::task`、会话状态机的 `Input::Press::task` / `Effect::PostProcess::task` 与 FFI 的 `VoiceTask` 一并删除，`VoiceOutput::output_lang` 收紧为必有的目标语言码。历史库不存任务字段，旧整理记录仍是 `voice` 场景的普通行，不需要迁移。Swift 端 `VoiceController.press()` / `release()` 不再带任务，浮层后处理阶段统一显示 `voice.translating`，删除九种语言的 `voice.postProcessing`；`umuo_ffi.swift` 由 `build-core.sh` 重新生成。只测整理的用例删除，取消、失败、空结果、历史等用例改用翻译。`cargo test --workspace` 通过 450 项（core 补一条「源语言未知不编造」），clippy 与 fmt 通过；`verify.sh test` 通过 511 项 Swift 测试。`--selftest` 未跑；真机按住 Fn 的翻译交付按 [真机走查](release/NATIVE-WALKTHROUGH.md) 复验。

2026-12-03 划词浮窗定位（T2）：`AX.selectionBounds` 优先读字符范围，网页只给文本标记范围时核对文字后再读坐标；`Selection.readPanelSelection` 走 ⌘C 时也在同一来源和控件上尝试取坐标。本机 WebKit 测试用跨样式的标题选区复现旧实现取不到坐标，修复后浮窗与选区左边对齐、间隔 8 点，文本不匹配时丢弃标记坐标。`bun run verify:macos` 通过 514 项 Swift 测试、窗口布局自检和签名打包冒烟。真实浏览器快捷键和多显示器按 [真机走查 §2.1](release/NATIVE-WALKTHROUGH.md) 复验。

2026-12-02 浮窗与语音界面、多目标语言：闪电替换在应用不报告选区位置（`AXSelectedTextRange`）时只钉控件、写回前逐字核对选中文字，同应用内的变化报「选区 / 输入框已变」而不是「切换了应用」。浮窗贴着选区、替换的输入框或截图框选区域的下方或上方放，取不到外框时退回鼠标旁。翻译浮窗改为极简阅读面（原文次要色、译文加粗，右上角朗读 / 替换 / 复制 / 钉住，其余进右键菜单），删除左右布局设置。语音录音与处理中改为底部居中的波形胶囊（`VoiceLevel` 取录音 RMS），结果与出错仍展开成卡片。划词与截图翻译支持 `extraTargetLangs`（最多 3 种，并发请求经 `Extra` 事件流给浮窗；写回、撰写窗、按 App 记忆与查词仍单语言）。`bun run verify` 通过（Rust 集成测试覆盖附加语言并发与写回不受影响，504 项 Swift 测试、窗口布局自检与打包冒烟）。误报修复与贴边定位已在开发版真机通过（走查 2.1、3.6、3.7、5.1）；极简浮窗、波形胶囊与多目标语言待按走查 2.4、2.5、2.10、2.12、6.4 验收。

2026-12-02 引擎（B1）：内置 Groq 和 xAI / Grok，沿用 OpenAI 兼容流式翻译与 Keychain。Rust 测试覆盖请求地址、Bearer 鉴权、模型列表及 Groq 流式用量，原生自检核对设置目录。`bun run test:rust` 通过 444 项测试，`bun run verify:macos` 通过 505 项 Swift 测试和原生签名打包冒烟。真实 Key 的模型列表拉取及翻译待按 [真机走查 §7.6](release/NATIVE-WALKTHROUGH.md) 验收。

2026-12-02 语音翻译键与 Trancy Air 对齐（V3）：`VoiceModifier.Detector` 把右 Command 与 Fn 同样处理，按下即录、松开即交付，中途按了别的键（⌘C 等）就取消；删除点按启停路径（`toggle`、`usesToggle` 与四条点按提示文案）。Swift 回归覆盖右 Command 按住 / 松开 / 组合键取消与「只有按下的那个键松开才结束」。物理键待按 [真机走查 §§6.5、6.15](release/NATIVE-WALKTHROUGH.md) 验收。

2026-12-02 快捷键（T1、T3、V3、B5）：`PanelTriggers` 在确认当前来源无可翻译选区后打开撰写窗，并保留该来源作为粘贴目标。`ModifierShortcutRouter` 在同一个只读事件监听里分发双击和语音手势，普通组合键继续由 Carbon 注册。Rust 配置回归覆盖旧键位保留，Swift 回归覆盖右 Command 单按与组合键区分、Fn 松开或中断、录音启停及无选区时复核来源。`bun run test:rust` 通过 442 项测试，`bun run verify:macos` 通过 505 项 Swift 测试、窗口布局自检和 ad-hoc 签名打包冒烟。物理键、授权和真实应用取词待按 [真机走查 §§2.11、6.15–6.16](release/NATIVE-WALKTHROUGH.md) 验收。

OCR 原文与语音下载浮窗：`PanelView` 的 OCR 原文采用普通原文的字号、对齐和无边框样式，按折行高度伸展，长段落可在原文区滚动。语音模型进度同时显示容量和百分比，区分隐藏进度与取消下载。`bun run verify` 通过 26 项工具测试、441 项 Rust 测试、495 项 Swift 测试、原生自检及打包冒烟。`PanelLayoutSelfTest` 覆盖短原文、自动换行、重译按钮和四语言下载操作的窗口边界。已在原生预览中编辑 OCR 原文并确认重译按钮出现。真实框选、输入法组字及断点续传按真机走查 §5.2、§6.2 验收。

升级后的 Keychain 授权（B2、B7）：已在 v0.2.47 → v0.2.48 确认旧条目的访问分区与新版代码哈希不匹配。引擎页新增「授权读取」，由用户发起系统授权并重新静默读取。Swift 回归覆盖拒绝后重试、成功后更新状态、不回填 Key，以及授权期间的后台读取。`bun run verify` 通过 26 项工具测试、441 项 Rust 测试、495 项 Swift 测试、原生自检和临时签名打包冒烟。正式签名包的授权弹窗、重启后访问与 Developer ID 迁移按[真机走查 §7.17](release/NATIVE-WALKTHROUGH.md#7-快捷面板历史设置)验收。

2026-12-01 升级后主动引导授权：正式包启动后在后台静默读当前供应商的 Key，系统要求授权时弹出「umuo 已更新」提示（每个版本最多一次，首次引导期间不弹），点「授权读取」即发起系统授权，失败则打开设置；设置页错误文案改为说明 Key 仍在、只需重新授权。`KeychainReauthTests` 覆盖每版只问一次，`bun run verify:macos` 通过 496 项 Swift 测试与自检；真机按走查 7.17。

模型端点凭据与配置导入（B2）：导入预览分别比较两种鉴权模式的有效地址。保存和发送模型请求时拒绝地址内嵌凭据，导出移除旧地址内的凭据。Rust 回归与 Swift 导入摘要测试覆盖。

浮窗现在在每次显示时同步已保存的布局设置。`PanelWindow.savedLayout` 在修复前复现选「上下」后再次显示仍为「左右」，修复后通过关闭重开及复用已打开浮窗两条路径。完整 `bun run verify` 通过，真实应用划词和截图入口继续按 [真机走查 §2.10](release/NATIVE-WALKTHROUGH.md) 验收。

2026-11-20：#44 快捷键可清空。完整 `bun run verify` 通过：Biome、类型检查、24 项工具测试、Rust fmt / clippy / 434 项测试、464 项 Swift Testing、原生自检、包内自检（74 项通过、7 项因权限跳过）与 ad-hoc 打包冒烟。

2026-11-20：#43 翻译浮窗切走或点击外部即收起。完整 `bun run verify` 通过：Biome、类型检查、24 项工具测试、Rust fmt / clippy / 433 项测试、460 项 Swift Testing、原生自检、包内自检（74 项通过、7 项因权限跳过）与 ad-hoc 打包冒烟。

macOS 客户端审查修复

- T1、T4：按实际 AX 元素所属进程检查取词黑名单。复制降级将按键发给已核准的进程，复制前和接收结果时复核来源。假剪贴板覆盖两处拒绝，真实应用的定向复制兼容性待走查。
- T3：输入变化或关闭自动翻译时清理排队请求。截断结果可手动复制，粘回按钮与快捷键均拒绝交付。Swift 回归覆盖清空、关闭自动翻译和截断提交。
- V3、V4：按键时记下来源 PID，AX 输入框查询在后台执行，舍弃超出捕获期限的结果。迟到开麦事件按会话号隔离，Swift 回归覆盖录音计时和后台目标捕获。真实应用的 AX 兼容性及焦点切换仍待走查。

2026-11-18：官网与客户端审查修复。

- T2–T4、B4：AX 写回同时核验原控件及选区范围，核验后写同一控件。浮窗在无法确认原选区或译文截断时隐藏替换入口。输入翻译短词走普通译文，新请求等待首个事件时禁止提交旧结果，只记录已交付译文。Swift 回归覆盖同控件同文字换选区、截断保护和新请求等待。
- OCR 与语音：截图识别回调校验触发序号，语音在按键处理时捕获控件与文本上下文，交付前复核。临时音频按进程隔离，清扫跳过仍在运行的进程。自动回归覆盖过期 OCR、录音文件清扫及交付期间取消。真实应用的 AX、麦克风与权限组合继续按原验收项走查。
- B3：Gemini 合并候选中的可见文本段，损坏的 SSE 数据报错。长文首片立即流式输出，首字计时取实际发出首段文字的时刻。
- C7、R1–R2：官网转发首页 HEAD 与条件请求，保留 304。双语演示标注语言，系统主题变化即时更新。五语言在 1280×720 和 390×844 本地浏览器测量均为一屏。发版查询 Latest 失败且已有正式发布时停止，真包升级仍待验。

2026-11-13：架构审查后的处理。快捷键组合键语法（别名、空白、非法写法）由 Swift 迁入 `umuo_core::hotkey::parse_combo` /
`normalize_combo`，注册与冲突检查共用这一个解析器，Swift 只换算 Carbon 键码；迁移前用临时差分测试对比旧 Swift 解析器，
88,345 条输入里只有「字母 + 组合附加符」一类不同（旧实现当成注册失败，新实现回落默认键位），规范写法在可解析的值上一致；
冲突检查现在认 `CommandOrControl`；注册不了、会回落默认键位的手写值（`Meta+D`、`D+Alt`、`Ctrl++D`）
改报新的「认不出这个写法，会改用默认快捷键」（四语言），不再套用「缺修饰键」「重复」。绑定生成工具拆到 `crates/umuo-bindgen`，
正式包依赖从 137 个 crate 降到 111 个。完整 `bun run verify`：Rust fmt / clippy / 全量测试、444 项 Swift Testing、原生自检通过；
其间包内自检 `ClipboardFallback.lateCopy` 偶发失败一次，查明是取词降级的真实竞态：源应用「先清空、再写数据」的第二步
恰好落在轮询读取期间时，版本号前后不同，旧逻辑把它当成用户插手而放弃取词、也不还原原剪贴板。现在只有观察器看到用户操作才放弃，
版本号在读取期间变化就下一轮重读；`ClipboardFallbackTests` 用读取钩子确定性复现（修复前失败、修复后通过）。
最终完整 `bun run verify` 通过：445 项 Swift Testing、原生自检与包内自检（74 项通过、7 项因权限跳过）、打包冒烟。

2026-11-12：参考 Bob 优化原生界面：设置侧栏、翻译浮窗的原文/译文分区、输入翻译工具栏与提交区、词卡文字层级和快捷面板分组。
完整 `bun run verify` 通过：19 项工具测试、Rust fmt / clippy / 427 项测试、443 项 Swift Testing、
原生与窗口布局自检（含四语言最小窗口长提交提示的控件边界）、ad-hoc 打包冒烟；包内自检 74 项通过、7 项因权限或交互条件跳过。
审查后的回归补齐请求头/正文中途断开的测试桩 EOF 处理与连接/读写期限。
使用当前源码构建的独立静态预览，检查中文浅色设置/浮窗、英文深色输入窗及侧栏方向键切换；
`--preview-ui` 使用内存假设置，不访问用户配置、Keychain 或供应商。真实权限与输入交付仍按真机清单验收。

2026-11-12：修复传输层读取 HTTP 错误正文时取消失效，本地 429 桩回归在旧实现上超时、修复后通过。
完整 `bun run verify` 通过：工具 lint / 类型检查与 19 项工具测试、Rust fmt / clippy / 426 项测试、
Swift 构建与测试、原生和窗口布局自检、ad-hoc 打包冒烟；包内自检 74 项通过、7 项因权限或交互条件跳过。

2026-11-11：macOS 全面审查的五项修复通过完整 `bun run verify`：工具 lint / 类型检查、19 项工具测试、
Rust fmt / clippy / 全量测试、443 项 Swift Testing（新增 17 项，含复制响应先清空再写入的时序）、
原生与窗口布局自检、ad-hoc 打包冒烟；包内自检 74 项通过、7 项因权限或交互条件跳过。
真实输入框、临时事件监听权限与外部程序化剪贴板写入仍需按真机清单验收。

2026-11-11：PR #21 的剪贴板快照审查修复已在本机按 `verify` 各阶段验证通过：
锁文件版本 Biome、类型检查、19 项工具测试、Rust fmt / clippy / 全量测试；
426 项 Swift Testing（新增 7 个回归用例）、原生自检与窗口布局自检、ad-hoc 打包冒烟；
包内自检 74 项通过、7 项因权限或交互条件跳过。快照期间再次复制、核验期间复制与 nil 数据超时均使用假剪贴板验证，真实应用走查仍待完成。

阶段 A 五批精简的内容、兼容处理与入口清单只记在 [开发计划](IMPLEMENTATION-PLAN.md)「入口与依赖清单及批次进度」，这里不重复。

最新基线（2026-11-02，`fix/review-ci-docs`，独立 TMPDIR）：根 `bun run verify` 全通过——Biome 11 个文件、工具测试 10 项；
Rust（rust-toolchain 1.98.1）fmt / clippy 通过，umuo-app 163、umuo-core 168、umuo-ffi 23、umuo-store 45、pipeline 15、event_wire 1；
314 项 Swift Testing（48 个 suite）；冒烟包自检 75 项通过、9 项因 TCC 未授权跳过。同一套 Rust 门禁在 Linux（rust:1.98.1 容器）也全部通过。
arm64 正式组装（`bundle.sh --version 0.0.1`）：主程序 arm64，`.app` 24 MB、`.dmg` 10.7 MB、`.app.tar.gz` 8.7 MB，自检 75 项通过、9 项跳过。
本机门禁只证明代码与自动测试；真实权限、焦点、输入交付、更新与公证仍按上表的剩余验收逐项记录。

2026-12-15：修复流式输出时译文左右跳动：浮窗还在跟着内容长高时，新文字先超出一瞬、再等窗口长高（正式浮窗按 70 ms 节流），「自动 / 始终显示滚动条」且接鼠标时滚动条会在这一瞬出现并挤窄文字区，整段译文重排变窄、窗口长高后又排回去。现在只在窗口封顶放不下（`PanelRules.isCapped`）或用户拖过大小时显示滚动条（`PanelSession.scrollsInPlace`）。证据：release 预览录屏逐帧分析，修复前 8 秒长高过程滚动条闪现约 13 次、每次整段重排；修复后长高过程不再出现，只在封顶时出现一次。`PanelRulesTests` 覆盖封顶判断。待真机：正式浮窗在「始终显示滚动条」下翻长文，确认文字不再跳。

