# umuo 首版开发计划

2026-11-02 · 阶段 A–F 的代码都已完成；仓库已以 MIT 公开，客户端改动合入 main 自动发 GitHub Releases（未公证）。
剩下的是真机走查、Developer ID 公证（暂缓）与 Homebrew，见文末「待办」。

目标：在 macOS 上交付文字翻译、OCR 截图翻译、语音输入后自动翻译，免费、GPL-3.0 开源、纯 BYOK。
需求见 [PRD](PRD.md)，逐项进度见 [验收清单](PRD-CONFORMANCE.md)。

## 已确定与待确定

| 已确定 | 内容 |
| --- | --- |
| 三项核心 | 文字翻译保留划词、输入、原地替换；截图翻译保留本地 OCR 与原文修正；新增语音输入与自动翻译 |
| 语音模式 | 快捷键录音后自动翻译并输出至输入框 |
| 参考方式 | Handy 为主要源码参考；保留 SwiftUI/AppKit + Rust，不引入其 Tauri/React 外壳 |
| 许可与商业边界 | 免费、GPL-3.0 开源（2026-12-08 由 MIT 改为 GPL-3.0；MIT 于 2026-11-02 定案，取代 10-30 的闭源买断）；用户自带模型 Key；功能无收费、试用、订阅、官方额度或 AI 网关，无需 umuo 账号；2026-12-16 起有可选的 US$9 支持者许可，不锁功能（阶段 H）；外部贡献不要求 CLA；仓库 2026-11-02 已公开 |
| 基础能力 | 单一当前文字模型、自定义端点、必要代理、系统朗读、本地基础记录与隐私控制 |
| 兼容边界 | macOS 14+、仅 Apple Silicon（M 系列芯片，2026-10-28 确认不再考虑 Intel；安装包只含 arm64）、原配置/Keychain/历史/登录项标识继续兼容 |
| 本地转写方案 | `transcribe.cpp` v0.4.1（`TranscribeCpp.xcframework`）+ 默认模型 `Qwen3-ASR-0.6B-Q4_K_M.gguf`（562.3 MiB，Apache-2.0）；宿主进程内加载 + `mmap` + 空闲自动卸载 |

以下事项在对应阶段定案，不阻塞文字/OCR 精简和语音开发：

- 语音快捷键的具体默认值；输入窗的触发细节与最终设置分组。

## 精简边界

| 保留并收敛 | 退出本轮首版 |
| --- | --- |
| 划词、输入、原地翻译；结果复制/朗读/钉住 | 多模型对比、排序、投票、偏好推荐 |
| 截图翻译与识别原文修正 | 独立静默 OCR 流程 |
| 语音输入与自动翻译 | 会议、音频文件转写、语音助手、语音命令改写选区、跟读与学习体系 |
| 单一当前文字模型，保留供应商选择 | 分场景模型、跨供应商自动切换与本地自动回落配置 |
| 内部任务 Prompt 与保真规则 | 自建 Prompt、温度/few-shot 管理、大量风格、多术语表 |
| 最近记录、搜索、删除、关闭记录 | 独立收藏流程、复杂历史筛选、费用报表与预算门控、扩展学习词卡 |
| 必要原生设置、快捷键和权限 | 独立朗读默认入口、重复快速输入入口和图标样式选择 |

退出功能须同步处理界面、菜单、快捷键、FFI、事件、后台任务和对应测试；共享能力只在确认无保留路径使用后移除。
基础重试、取消、分片、截断与写回保护继续有效，不把这些可靠性能力当成可选装饰。
旧设置保留未知字段，历史/收藏/用量不因界面精简被删除，不改写已发布数据库迁移。
移除默认入口与保留旧配置是两件事：为退出功能清理注册行为时提供明确兼容说明，不能让新版本继续悄悄执行旧任务。

## 阶段 A 收敛现有客户端

入口：按新 PRD 建立保留/退出功能的引用清单。

- [x] 从菜单、浮窗、设置和首次引导收敛对比、风格、术语、预算等非核心流程，分小改动移除无用链路。
- [ ] 保留划词/输入/原地翻译和 OCR；统一结果复制、朗读、钉住、重试与取消体验。（代码已完成，待真机）
- [ ] 简化本地记录和当前模型配置，核对旧设置/历史/Keychain/快捷键兼容。（代码已完成，待真机）
- [ ] 记录原生验收基线和一份可重跑的开发验证结果。（可重跑的本机门禁已有，真机基线待记录）

完成条件：三条既有文字入口与截图流程保持可用；退出入口及后台路径有清单可核；无用户数据丢失，根 verify 通过。

### 入口与依赖清单及批次进度

| 功能 | 入口与依赖 | 当前处理 |
| --- | --- | --- |
| 多模型对比 | StatusBar/HotkeyAction → Compare 窗口 → Engine.compare/CompareSink → umuo-app::compare → router::Scene::Compare；Settings 读写投票排行 | 已删除完整执行链、专属事件与排行、窗口和设置；通用线程/取消测试迁至翻译任务 |
| 静默 OCR | 菜单/设置/引导/ocrSilentHotkey → triggerSilentOcr → triggerCapture(silent) | 已删除专属分支；保留 triggerOcr 与识别原文编辑重译；共用复制工具继续使用 |
| 独立朗读快捷键 | speakHotkey → triggerSpeak → 选区朗读 | 已删除入口与取词分支；结果中的 Speech.speak 继续使用 |
| 旧配置/数据 | compareHotkey/ocrSilentHotkey/speakHotkey、compareProviders、sceneModels.compare、stats.json、历史 compare 记录 | 配置字段与旧文件保留；退役键位不注册、不参与冲突检查、不触发重注册；排行文件不再读写 |
| 风格/术语 | TranslatePage/Panel/Compose → SettingsModel/FFI → prompt/glossaries | 第二批已删除选择与管理界面、FFI、模板与术语注入；旧预设/术语数据仅保留配置转移；新历史记录 standard |
| 扩展词卡 | word_card → Panel/Compose | 第四批已移除词形变化与例句（Prompt、事件、FFI、界面），保留词、发音、语境释义与朗读 |
| 费用预算/自动路由 | Advanced/Engine/History → FFI/ops → budget/translate/router；usage 账本、价目表、离线回落 | 第三批已删除月度上限与超限切换、费用报表与按日用量、单条/浮窗费用、分场景与备用模型、本机自动回落；只用一个当前模型，失败如实上报；超时、取消、分片与截断保护保留；旧字段作未知字段保留，usage 表与迁移不动 |
| 本地记录与重复入口 | History/Quick → ops/history/store，Compose/Panel 也复用复制/模型与历史 | 第四批已移除收藏（浮窗、历史分页、ops/FFI）与来源/模型筛选，`favorites` 表与旧数据保留；撰写窗回译、撰写窗与浮窗的临时换模型及请求覆盖字段已删除；第五批移除快捷面板的快速输入（与撰写窗重复），快捷面板保留暂停/恢复、当前模型、最近翻译与窗口入口 |

第一批兼容回归覆盖旧键位透传、复用退役键位、旧 stats.json 保留、活跃 OCR 仍触发重注册。
本机 `bun run verify` 通过：474 项 Rust 测试、329 项 Swift Testing，包内自检 74 项通过、7 项因权限跳过，签名打包冒烟通过。
所有旧快捷键字符串均不被覆盖；原生真机交互待按发布清单验证。

第二批已完成风格与术语表链路清理。旧 `styleId`、`customStyles` 与术语文件原样保留，不参与请求，
损坏的旧术语文件不影响启动；旧格式配置导入导出继续支持，导入提示明确这些数据不生效。
新增回归覆盖普通/词卡/分片请求不注入旧规则、新历史标记、损坏文件及退役数据转移；门禁结果见验收清单。

第四批收敛输入翻译窗、浮窗、词卡与历史：撰写窗只留源/目标语言、自动翻译与复制/粘贴；浮窗去掉收藏与换模型；
词卡只请求并显示词、发音与语境释义；历史窗只留搜索、删除、清空、复制与再次编辑。翻译请求不再携带供应商/模型覆盖与回译标记，
收藏与筛选候选的 ops/FFI 接口删除；`favorites` 表、迁移与存储层代码不动，旧收藏原样保留。

第五批收掉剩下两项重复入口与个性化：快捷面板去掉快速输入（与撰写窗重复，首次引导的「翻一句看看」仍走同一流水线）；
菜单栏图标固定为系统着色的模板图，去掉样式选择与两份彩色图标。旧 `trayIconStyle` 作为未知字段保留，不再读取。

## 阶段 B 验证本地转写引擎

可与阶段 A 的独立清理并行推进，候选选型先完成再绑定正式 FFI。

2026-10-28 在 Apple M2 Pro 上对 Qwen3-ASR-0.6B 和 SenseVoiceSmall 的 `Q4_K_M`、`Q8_0` 共四份 GGUF 模型完成本机实测和选型。

- [x] 优先按 Handy 所核实的引擎接口选一个多语言候选，核对版本、许可、模型来源与资源需求：选定 `transcribe.cpp` v0.4.1（MIT，官方 `TranscribeCpp.xcframework`），默认模型定为 `Qwen3-ASR-0.6B-Q4_K_M.gguf`（562.3 MiB，Apache-2.0，Hugging Face 固定 commit `7e7c69a5` + SHA-256 校验）；`SenseVoiceSmall` 仅作测速对照，不进产品。
- [x] 用固定音频夹具比较中文、中英混说、姓名数字、否定、自我纠正、静音与噪声（`scripts/asr-fixtures.ts` + `scripts/asr-eval.ts`）：`Qwen3-ASR-0.6B-Q4_K_M` 在 15 条干净夹具与 10 dB 中文噪声上 0% 误差、静音无幻觉，16 条语音平均误差 0.67%、必保留词召回 35/37（94.59%）；真人麦克风采样在阶段 C 录音接入后补充。
- [x] 验证 macOS 14+ 与 Apple Silicon 构建/运行能力（2026-10-28 用户确认只支持 Apple Silicon M 系列芯片，不再考虑 Intel）：`CTranscribe.framework` 最低系统标识 `minos 13.0`，已在 Apple M2 Pro（32 GB，macOS 27.2）验证 Metal（`MTL0`）推理。
- [x] 记录模型体积、下载校验、取消/重试、加载/卸载、冷/热时延与 `phys_footprint`；确定进程隔离是否必要：`Q4_K_M` 加载 110.8 ms、首条冷推理 238.7 ms、17 条平均热推理 142.4 ms（30.61× RT）；`mmap` 下峰值 `phys_footprint` 333.1 MB，卸载后立即回落至 108.7 MB（回收 224.4 MB）；`abort` 回调 0.04 ms 取消且同会话重试一致，空采样/`NaN` 安全返回 `INVALID_ARG`。定案采用 **宿主进程内加载 + 空闲自动卸载**，不拆独立子进程。

完成条件：已有可复现实验脚本（`bun run asr:eval`）、默认候选（`transcribe.cpp` v0.4.1 + `Qwen3-ASR-0.6B-Q4_K_M`）及资源策略。

## 阶段 C 录音与会话状态

依赖：阶段 B 的候选与接口已确定。

- [x] Swift 实现麦克风权限、设备与录音生命周期，补用途说明；新增快捷键按下/松开/取消事件（语音键进设置与冲突检查见阶段 D）。
- [x] umuo-app 提供可测试的会话规则与 session id，涵盖录音、转写、后处理、完成、取消与错误（`voice_session/`）。
- [x] 原生浮层展示状态；Esc 贯穿全链路取消，旧会话结果不能覆盖新会话；与翻译浮窗同时可见时由 `EscapeRouter` 按最近认领的浮层路由。
- [x] 模型下载仅在首次语音使用时发生；临时音频在结束/取消后清理，不默认保存音频。

完成条件：假音频测试覆盖状态转换和错误恢复；真机能开始、结束、取消录音与转写，不输出到其他应用。

## 阶段 D 语音翻译

依赖：阶段 C 的转写结果可稳定交付。

- [x] 在 Rust 实现转写到目标语言的翻译任务，复用现有文字 provider/Key/取消协议（`umuo-core/src/voice.rs`、`umuo-app/src/voice/`）。同语言整理已于 2026-12-04 删除。
- [x] 内部指令控制去口头语、去重复、标点与明确自我纠正，保持否定、金额、日期、姓名和数字。
- [x] 分别处理失败与空结果；翻译失败保留转写供重试，不自动交付源语言文本。
- [x] 经 FFI 把 `start_voice` 接入语音会话的后处理；长按 Fn 录音后自动翻译。语音键进设置与冲突检查，已有语音输入组合键沿用按住录音。
- [ ] 测试不访问真实供应商；真机质量评估与自动协议测试分别记录。

完成条件：语音输入后得到可复制的译文，错误、取消和迟到事件有确定行为；Rust 回归与 FFI 自检通过。

## 阶段 E 向输入框交付

依赖：阶段 D 成功结果与阶段 C 的会话目标。

- [x] 按键时保存来源应用和焦点控件，后台采集文本与选区范围；提交前复核目标、可写性及可读文本，选区范围可读时也复核范围。
- [x] Swift 实现 AX 插入或受控粘贴；单独处理剪贴板异步读取、用户中途复制与恢复策略。
- [x] 切应用、同应用换框、只读/安全输入、目标退出或无法核验时保留可复制结果。
- [ ] 真机覆盖浏览器、原生输入框、Electron 等路径；任何模式均不自动发送消息。

完成条件：语音输入完成按键录音、自动翻译到写回输入框的全流程；不误写目标，失败可恢复；verify:macos 与真机清单都有证据。

## 阶段 F 开源与官网

2026-11-02 改为完全免费、MIT 开源。10-30 实现的买断授权（客户端许可证与试用门控、Worker Waffo 收费、官网购买/激活）整体删除。

- [x] 根目录许可证改为 MIT，Cargo/npm 元数据、README 与 agent 指令同步；新增 `CONTRIBUTING.md`（不要求 CLA）。
- [x] 删除客户端 `License/`、试用门控、设置许可证页与 `umuo://activate` 深链接。
- [x] 删除 Worker 收费与许可证路由、Waffo 依赖与 KV 绑定；官网删除购买/激活，改为免费开源说明；官网只留首页（条款与隐私页已删除）。
- [x] 仓库公开：整个仓库（含 `site/`）MIT；历史整理脱敏后重建公开仓库 github.com/youming-ai/umuo；官网 `SOURCE_PUBLIC` 打开（2026-11-02）。
- [x] 逐项核查第三方依赖许可并补全 `THIRD_PARTY_NOTICES`；随包许可原文由 `scripts/third-party-licenses.ts` 生成（2026-11-12）。

完成条件：客户端与官网不再有任何收费、许可证或试用路径；根 verify 与 site verify 通过。

## 阶段 H 支持者许可

2026-12-16 用户决定：保持免费、不锁功能，加回可选的 US$9 支持者许可（Waffo 代收，商户沿用）。以阶段 F 删除前的实现（`88fd138^`）为参考改写，不原样恢复。
相对 10-30 的裁剪：不做试用与门控、不登记设备（无 3 台上限、deviceId/设备名上报与解绑）、不定期 verify、不做客户门户与 `umuo://activate` 深链接；客户端只在点激活时请求一次。

- [x] Worker：`/api/checkout`、`/api/waffo/webhook`、`/api/license/claim`、`/api/license/activate`，KV 只存密钥哈希；Waffo 配置不全时回 503；`billing.test.ts`。
- [x] 客户端：设置「关于」页的「支持 umuo」区域（购买链接、密钥输入、激活后致谢），密钥只存 Keychain（account `umuo.supporter-license`）；`SupporterLicense.swift`、`SupporterEditor`，Swift 测试在 `SettingsModelTests.swift`（2026-12-16）。
- [x] 官网：`SupportLine`（购买按钮在定价页，付完跳回 `/<locale>?claim=…` 就地领取），九种语言文案；不另设领取页。
- [x] 官网：Waffo 审核要求的 `/pricing`、`/terms`（2026-12-22）与 `/privacy`（2026-12-23），九种语言，页眉链接。
- [x] 外部配置：Waffo 正式环境商品与 webhook、Worker secret、`LICENSES` KV 命名空间（2026-12-22）。
- [ ] Waffo 恢复店铺收款（须先上线官网），再走通一次购买 → 领取 → 激活。

完成条件：未输入密钥的用户行为与网络请求不变；根 verify 与 site verify 通过；测试环境走通购买 → 领取 → 激活。

## 阶段 G 正式发布

2026-11-06：正式包改为固定 `umuo Self-Signed` 证书，Release 导入同一份 `.p12`；
PR 冒烟仍为 ad-hoc。自签名不是 Developer ID/公证，首次从 ad-hoc 升级后的权限与 Keychain 仍待验收。
本机完整 `bun run verify` 通过，包含 412 项 Rust、396 项 Swift 测试与打包冒烟。
arm64 release 自签名打包通过，包内自检 75 项通过、9 项因 TCC 未授权跳过；主应用、嵌套框架与 DMG 的签名均通过验证。

- [ ] 配置 Sparkle 正式密钥，从 GitHub Releases 实测 N → N+1 下载、验签、安装与重启（appcast 随 Release 发布，无需部署路由）。
- [ ] Developer ID 签名、公证、Gatekeeper、DMG 拖装、TCC 与 Keychain 升级访问验收（Release 工作流要补的步骤见 [发布手册](release/RELEASE.md)）。
- [ ] 原生 release 的性能、Apple Silicon 真机、VoiceOver、完整键盘操作、多显示器与权限走查。
- [x] 官网直装：客户端改动合入 main 自动发 GitHub Releases 正式版（标 Latest，安装包名带版本号），官网 `/download/macos` 302 到最新的 `umuo-v<版本>.dmg`；R2 与旧 Tauri 桥接已删除（没有旧 Tauri 用户）。
- [ ] Homebrew Cask。

完成条件：实际正式产物的发布证据齐全；代码接入、测试包和正式发布分别记录。

## 验证与执行规则

每批改动更新 [PRD-CONFORMANCE.md](PRD-CONFORMANCE.md) 的状态和代码/验证证据。
根目录提交前跑 `bun run verify`；翻译逻辑跑 Rust 回归，原生 UI 跑 `verify:macos`；site 在自己的目录跑 `bun run verify`。
测试使用假 Host、假音频、私有剪贴板和本地桩，不访问真实 Keychain、用户剪贴板、真实模型或投递系统按键。
真实系统权限、模型质量、输入交付与正式更新另记真机证据，不能用单测替代。

## 待办

代码侧已无未完成的阶段；剩下这些都需要人或外部账号，完成后在 [验收清单](PRD-CONFORMANCE.md) 记证据：

1. **真机验收**：按 [走查手册](release/NATIVE-WALKTHROUGH.md) 走文字 / 截图基线与语音全流程（各类输入框交付），并测原生 release 性能（阶段 A、C–E、G）。
2. **Developer ID 签名与公证**（**暂缓**，2026-11-13）：需要付费的 Apple Developer Program（99 美元/年），目前不开通，发版继续用固定自签名证书。
   接入步骤见 [发布手册](release/RELEASE.md)，之后验 N → N+1 更新（阶段 G）。
3. **Homebrew Cask**（阶段 G）：Homebrew 5.0 起，未签名/未公证的 cask 不再收进官方 `homebrew/cask`（2026-09 起已不能 `brew install`），
   所以在接入 Developer ID 之前只能走自建 tap（如 `youming-ai/homebrew-tap`，`brew install youming-ai/tap/umuo`）；
   自建 tap 仍会被 Gatekeeper 拦首次打开，体验与官网直装相同。
