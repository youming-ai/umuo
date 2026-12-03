# 跨平台迁移任务清单（提案）

按 [跨平台方案](CROSS-PLATFORM.md) 修订版逐阶段拆出的任务。2026-12-03 由 Opus 串行拆分，经完整性审查与逐阶段修补；依赖编号均真实存在、无重复。阶段 3、4 是草稿，要等 §11 对应问题定下来再细化。

**怎么读**：每个阶段先看目标与出口条件，再看任务总表；「agent」列为否的任务要真机、走查或维护者决定；「发版」列为是的任务改到 `release.yml` 触发路径，按 AGENTS.md「合并即发版」攒批合入。每阶段最后一个任务是出口 / 止损判断，下一阶段的起点任务都依赖它。

| 阶段 | 任务数 | agent 可独立完成 | 触发发版 |
| --- | --- | --- | --- |
| [阶段 -1 仓库准备](#pm1) | 13 | 6 | 2 |
| [阶段 0 原型（唯一能无损回到方案 A 的节点）](#p0) | 48 | 30 | 0 |
| [阶段 1 macOS 对齐](#p1) | 62 | 55 | 11 |
| [阶段 2 macOS 切换](#p2) | 29 | 16 | 5 |
| [阶段 3 Windows（草稿：以 §11 第 9–14 条决定为前提）](#p3) | 51 | 40 | 12 |
| [阶段 4 Omarchy（草稿：以 §11 第 15–17 条决定为前提）](#p4) | 41 | 28 | 8 |

<a id="pm1"></a>

## 阶段 -1 仓库准备

阶段 -1 仓库准备：先把 Rune 迁移需要的仓库条件备齐，再进入阶段 0 原型。具体是：新代码放进不触发发版的独立 workspace `apps/desktop/`，给它单独的 CI，确认 Rust 工具链能编 Rune；在现 SwiftUI 版上测出性能、Sparkle 升级与全量走查三类对照基线，把阶段 0 判据 7 要用的阈值写成具体数字；备好阶段 0 要用的 macOS 14、macOS 26、升级演练用账户和 Windows 设备。这样阶段 0 的放弃判据才有据可依，也不会因合并即发版误推给用户。依据 docs/CROSS-PLATFORM.md §7 阶段 -1 第 1–6 条、§6、§11 第 1–4 条（第 1 条已定），以及 .github/workflows/release.yml 实际的触发路径。

**出口条件**

- `apps/desktop/` 是独立 Cargo workspace（自带 `[workspace]`、Cargo.lock、release profile），以 path 依赖引用 `crates/umuo-app`；没有改根 Cargo.toml 和 Cargo.lock；落地它的 PR 改动的文件不命中 release.yml 的任何触发路径，合入 main 后没有触发 Release 工作流
- 独立工作流 `.github/workflows/desktop.yml` 在 macos-15 与 windows-latest 上跑 `apps/desktop/scripts/verify.sh`（fmt、clippy、test）并通过；它不经 release.yml 的 workflow_call 调用，失败不挡客户端发版；同时记录了 umuo-app、umuo-core、umuo-store 在 Windows 上的编译测试结果
- 工具链结论写进 CROSS-PLATFORM.md：Rune（rev 不早于 2026-12-02）用 1.98.1 能不能编过；编不过时，根工具链升级 PR 已就绪，并定好随哪次发版合入，合入前 `apps/desktop` 用临时 rust-toolchain.toml 继续推进
- 现版本 release 包的四项基线已测并写进 CROSS-PLATFORM.md：空闲 phys_footprint、空闲 CPU、.dmg 体积、冷启动到能响应快捷键的时间；同时写明测量脚本与方法
- §11 第 3 条的止损数字已由维护者定下并写回方案：内存倍数、空闲 CPU、冷启动上限、Rune 连续 N 周无法升级、阶段 1 本地补丁数、阶段 2 观察期
- 现 SwiftUI 版已完成一次全量真机走查（§11 第 4 条），结果有记录
- 现 SwiftUI 版 Sparkle N → N+1 已在真机验收；验证了 Sparkle 2.10 读取 `defaults write app.umuo.desktop SUFeedURL` 覆盖的地址
- 阶段 0 要用的设备已就绪：macOS 14 与 macOS 26 的 Apple Silicon 设备、升级演练用的测试账户或备用 Mac、Windows 11 x64 真机或虚拟机
- 阶段出口任务 PM1-13 记录了 go / no-go：五条放弃判据都没有触发

| 编号 | 任务 | 依赖 | agent | 发版 | 规模 |
| --- | --- | --- | --- | --- | --- |
| [PM1-01](#pm1-01) | 发版隔离：建独立 workspace apps/desktop/（最小占位 crate） | — | 是 | 否 | S |
| [PM1-02](#pm1-02) | apps/desktop 独立 CI：macOS + Windows，与 Release 门禁解耦 | PM1-01 | 是 | 否 | M |
| [PM1-03](#pm1-03) | 工具链核实：Rune（不早于 2026-12-02 的 rev）用 1.98.1 能否编译 | PM1-01, PM1-02 | 是 | 否 | S |
| [PM1-04](#pm1-04) | 性能基线：测量脚本 + 冷启动方法写进走查手册 | — | 是 | 否 | M |
| [PM1-05](#pm1-05) | 真机测出现版本 release 包的四项基线 | PM1-04 | 否 | 否 | S |
| [PM1-06](#pm1-06) | 现 SwiftUI 版 Sparkle N → N+1 真机验收，并确认 SUFeedURL 覆盖生效 | — | 否 | 否 | M |
| [PM1-07](#pm1-07) | 根工具链升级到 Rune 所需版本（仅当 PM1-03 判定 1.98.1 不行） | PM1-03 | 是 | 是 | S |
| [PM1-08](#pm1-08) | 本机 verify 接入 apps/desktop（根 package.json） | PM1-02 | 是 | 是 | S |
| [PM1-09](#pm1-09) | 现 SwiftUI 版全量真机走查（对照基线） | — | 否 | 否 | M |
| [PM1-10](#pm1-10) | 阶段 0 设备与账户：macOS 14、macOS 26、升级演练账户、Windows | — | 否 | 否 | S |
| [PM1-11](#pm1-11) | 开工前决定：§11 第 3 条止损数字，并确认第 2、5、6、7 条按建议推进 | PM1-05 | 否 | 否 | S |
| [PM1-12](#pm1-12) | Omarchy 真机准备（阶段 4 前置，不挡阶段 0） | — | 否 | 否 | S |
| [PM1-13](#pm1-13) | 阶段 -1 出口 / 止损判断 | PM1-01, PM1-02, PM1-03, PM1-05, PM1-06, PM1-09, PM1-10, PM1-11 | 否 | 否 | S |

**风险**

- release.yml 实际的触发路径比方案 §7.1 写的宽：还包括 `package.json`、`bun.lock`、`rust-toolchain.toml`、`crates/*/Cargo.toml`、`.github/scripts/**`、`scripts/sparkle-appcast.ts`、`scripts/third-party-licenses.ts`、`scripts/licenses/**`、`.github/workflows/release.yml`。本阶段只有 PM1-07、PM1-08 碰这些路径；desktop 用到的 CI 辅助脚本必须放在 `apps/desktop/` 下，不能放 `.github/scripts/`
- Rune 钉的是 1.99.1、edition 2024，umuo 是 1.98.1，PM1-03 很可能判定要升级根工具链。新版 clippy 可能要求改 `crates/*/src`，那就是一次真实发版，会让自签名用户再做一次 Keychain 授权
- PM1-07 是阶段 2 切换的前置，但本阶段出口不要求它已合入；若阶段 2 的 P2-20 没有把 PM1-07 列进 depends_on（并验收 `apps/desktop/rust-toolchain.toml` 不存在），切换后的 release.yml 可能用嵌套工具链构建。这一改动在阶段 2 清单里做，本阶段只在 PM1-07、PM1-13 里登记
- desktop.yml 在阶段 -1 和阶段 0 期间不是必需检查，变红也挡不住合入；设为 main 必需检查要靠阶段 0 出口（P0-48 的 go 分支或其后单列任务）完成，那一步需要仓库管理员权限，阶段 0 清单若漏掉，阶段 1 期间 desktop CI 失效不会被发现
- umuo-app、umuo-core、umuo-store 从没在 Windows 上编过（rusqlite bundled 要编 C、reqwest 的 system-proxy、paths 依赖 HOME）。PM1-02 发现的问题要改 `crates/*/src`，会触发发版，只能攒批；在那之前 Windows job 带 continue-on-error
- 嵌套 workspace 的边界没有实测：path 依赖的 `workspace = true` 继承、profile 只在 apps/desktop 根上生效、rustup 按目录向上找 rust-toolchain.toml。PM1-01 的验收会暴露问题，但若 Rune 的 `[patch]` 与根 workspace 的依赖版本冲突，要到阶段 0 才看得出
- 冷启动测量靠合成 ⌥⌘A 并轮询窗口：需要终端有辅助功能授权，开发构建默认不注册快捷键（只能测 release 包），用户改过默认键位时要传参数。测出的是「快捷键可响应」的近似值，Rune 版要用同一方法，数字才可比
- macOS 14 如果只能用虚拟机，TCC、VoiceOver、全屏 Space、CGEventTap 的行为可能和真机不同；阶段 0 判据 3 在虚拟机上通过的说服力较弱
- SUFeedURL 覆盖的结论来自对 Sparkle 2.x 实现的记忆，没有查源码确认；这正是 PM1-06 要用真机验证的，验证失败时阶段 0 判据 8 要换方案
- Sparkle N → N+1 用的是已有的次新版到最新版，它们都由同一条 release.yml 产出，测不到 Rune 包特有的问题（指定要求逐字一致、内嵌 Sparkle 等），那些问题留给阶段 0 判据 8 与阶段 2
- 没有核对：Rune 各 crate 是否声明了 `rust-version`；Rune 当前补丁清单的确切条数（方案写的是 9 项）；2026-12-02 输入法与光标修复的具体提交 SHA（交给阶段 0 选 rev 时确认）

### 任务详情

<a id="pm1-01"></a>

#### PM1-01 发版隔离：建独立 workspace apps/desktop/（最小占位 crate）

依赖：无 · agent 可独立完成：是 · 触发发版：否 · 规模：S

对应 §7 阶段 -1 第 1 条，依赖 §11 第 1 条（已定：用独立 workspace，不改 release.yml 做排除）。新建 `apps/desktop/`，内容只有：自带 `[workspace]` 的 Cargo.toml、自己的 Cargo.lock、一个 bin 包（包名 `umuo-desktop`，产物名 `umuo`，与 §6 的可执行文件名一致），以 path 依赖引用 `../../crates/umuo-app`（必要时加 umuo-core / umuo-store），`main.rs` 只调一个 umuo-app 的纯函数，证明 path 依赖与 `workspace = true` 继承在外层 workspace 下能解析。Cargo 只认 workspace 根上的 profile，所以要把根 Cargo.toml 的 `[profile.release]`（lto、codegen-units=1、strip、opt-level="s"）复制一份过来，否则阶段 0 测的体积和内存没有可比性。范围边界：不加 Rune 依赖、不加 `[patch.crates-io]`、不写任何视图或 platform 模块，钉 Rune rev 和建骨架是阶段 0 的事。不改根 Cargo.toml（members 仍是 `crates/*`）、Cargo.lock、rust-toolchain.toml、package.json，否则会触发发版。另写 `apps/desktop/README.md`，说明这里是迁移期原型、不随客户端发版；根 AGENTS.md「按改动查阅」加一行指向它（.md 不触发发版）。

改动：`apps/desktop/Cargo.toml`；`apps/desktop/Cargo.lock`；`apps/desktop/src/main.rs`；`apps/desktop/README.md`；`AGENTS.md`

验收：

- `cargo build --manifest-path apps/desktop/Cargo.toml` 和 `cargo test --manifest-path apps/desktop/Cargo.toml` 在 macOS 上通过
- 根目录 `cargo metadata --no-deps` 不含 umuo-desktop；根 Cargo.toml、Cargo.lock 的 diff 为空
- 把 PR 的 `git diff --name-only` 逐条和 release.yml 的 `on.push.paths` 比对，一条都不命中（结果写进 PR 说明）
- `apps/desktop/Cargo.toml` 有自己的 `[workspace]` 和 `[profile.release]`，与根 profile 一致
- 合入 main 后 Actions 里没有新的 Release 运行

验证：自动：cargo build / test（manifest-path）；人工核对 PR 文件列表与 release.yml paths；合入后看 Actions 页确认没有 Release 运行

<a id="pm1-02"></a>

#### PM1-02 apps/desktop 独立 CI：macOS + Windows，与 Release 门禁解耦

依赖：PM1-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

对应 §7 阶段 -1 第 2 条、§8「verify」。新建 `apps/desktop/scripts/verify.sh`，按当前系统跑 `cargo fmt --check`、`cargo clippy --all-targets -D warnings`、`cargo test`（都用 `--manifest-path apps/desktop/Cargo.toml`），非本平台的步骤跳过，写法沿用 `apps/macos/scripts/verify.sh`。新建独立工作流 `.github/workflows/desktop.yml`，矩阵 macos-15 + windows-latest，两边调同一个脚本。选独立工作流、不在 ci.yml 里加 job 的原因：release.yml 以 workflow_call 调 ci.yml 当门禁，job 放进 ci.yml 后，Windows 或原型失败会挡住 macOS 客户端发版。触发：pull_request 与 push main 两种，路径都限 `apps/desktop/**`、`crates/umuo-app/**`、`crates/umuo-core/**`、`crates/umuo-store/**`、`rust-toolchain.toml`、本工作流文件；另加 workflow_dispatch，供功能分支手动跑。同时在 ci.yml 的 push `paths-ignore` 加 `apps/desktop/**`，免得只改原型时在 main 上重跑整套 SwiftUI CI；ci.yml 的 pull_request 不加路径过滤（理由见 ci.yml 注释）。Windows 那一路另加一步：在根 workspace 跑 `cargo test -p umuo-app -p umuo-core -p umuo-store`，记录共享 crate 首次在 Windows 上的结果，先设 `continue-on-error`。要修时改的是 `crates/*/src`，属于发版触发路径，另开 PR 攒批，不在本任务内改。第三方 action 按仓库惯例用 commit SHA 钉住。ci.yml 与 desktop.yml 都不在 release.yml 的触发路径里。§7 阶段 -1 第 2 条要求本工作流「从阶段 0 结束起保持绿色」：本任务只建工作流、不设分支保护；把 desktop.yml 的 macOS 与 Windows job 设为 main 分支保护必需检查，由阶段 0 出口任务 P0-48 的 go 分支（或其后单列的仓库设置任务）负责，那是仓库设置，不改 release.yml、不触发发版。本任务 PR 说明里写下两个 job 的确切 check 名称，供那一步直接填写。

改动：`.github/workflows/desktop.yml`；`.github/workflows/ci.yml`；`apps/desktop/scripts/verify.sh`

验收：

- `gh workflow run desktop.yml --ref <分支>` 在 macos-15 与 windows-latest 上都通过
- 本机 `sh apps/desktop/scripts/verify.sh` 在 macOS 上通过
- 只改 `apps/desktop/**` 的 push 到 main 时，CI 工作流不运行，desktop 工作流运行，Release 不运行
- desktop.yml 没有被 release.yml 调用（`grep -n desktop .github/workflows/release.yml` 为空）
- 共享 crate 在 Windows 上的测试结果（通过，或失败项清单）写进 PR 说明和 CROSS-PLATFORM.md 阶段 -1 记录
- PR 说明列出 macOS 与 Windows 两个 job 的 check 名称，并注明设为必需检查的时点是阶段 0 出口

验证：自动：手动触发 desktop.yml 一次、看 Actions 结果；本机跑 verify.sh；合入后核对 main 上各工作流是否运行

<a id="pm1-03"></a>

#### PM1-03 工具链核实：Rune（不早于 2026-12-02 的 rev）用 1.98.1 能否编译

依赖：PM1-01, PM1-02 · agent 可独立完成：是 · 触发发版：否 · 规模：S

对应 §7 阶段 -1 第 3 条、§3「Rune 版本」。现状：根 rust-toolchain.toml 是 1.98.1；Rune 仓库自己钉 1.99.1，workspace 用 edition 2024，大概率编不过。做法：在一个不合入的 spike 分支里，给 apps/desktop 加 Rune 的 git 依赖，rev 取 2026-12-02 及之后的 main（要包含面板输入法候选窗与非激活光标修复，不用 Hex 钉的 9d4b463；正式钉哪个 rev 由阶段 0 决定），并按 Rune README「Depending on Rune」补齐它要求的 `[patch.crates-io]`（当前约 9 项，指向同一 rev 的 git）。分别用 1.98.1 和 Rune 要求的版本，在本机 macOS 和 desktop.yml 的 Windows job 上 `cargo check`。把结论和最低可用版本写进 CROSS-PLATFORM.md 阶段 -1 记录。1.98.1 不行时：在 `apps/desktop/rust-toolchain.toml` 临时钉 Rune 要求的版本，该路径不在触发路径内，阶段 0 不用等发版；同时开 PM1-07。1.98.1 可用时，在记录里写明「不需要 PM1-07」，PM1-07 及依赖它的后续任务（如 P2-20）视为已满足。维护者可选的另一做法是长期保留这个嵌套 toolchain 文件、不升级根工具链，但与 AGENTS.md「工具链以根 rust-toolchain.toml 为准」不一致，默认仍按 §7 升级根工具链。

改动：`apps/desktop/Cargo.toml（spike 分支，不合入）`；`apps/desktop/rust-toolchain.toml（仅 1.98.1 不行时，作为临时文件合入）`；`docs/CROSS-PLATFORM.md`

验收：

- 记下所用的 Rune rev、该 rev 的提交日期，以及 patch 清单条数
- 1.98.1 与 Rune 要求版本在 macOS、Windows 上各自的 `cargo check` 结果（成功，或错误摘要）写进 CROSS-PLATFORM.md
- 1.98.1 不行时，`apps/desktop/rust-toolchain.toml` 已合入，desktop.yml 在它下面保持通过；合入 PR 不命中 release.yml 触发路径
- 记录里明确写出是否需要 PM1-07

验证：自动：spike 分支用 `gh workflow run desktop.yml --ref <spike>`，本机 cargo check；结果写进文档

<a id="pm1-04"></a>

#### PM1-04 性能基线：测量脚本 + 冷启动方法写进走查手册

依赖：无 · agent 可独立完成：是 · 触发发版：否 · 规模：M

对应 §7 阶段 -1 第 4 条、阶段 0 判据 7。走查手册「性能测量」已经定了内存（静置 12 秒后用 `footprint` 取 phys_footprint）和空闲 CPU（`ps -o %cpu=` 连采 5 次）的测法，但「冷启动到可响应快捷键」没有方法。新写 `scripts/perf-baseline.sh`（不在触发路径内），输入是 .app 路径和可选 .dmg 路径，输出四项：(1) 静置 12 秒后的 phys_footprint；(2) 空闲 CPU 5 次采样的均值与最大值；(3) .dmg 字节数；(4) 冷启动时间：先确认没有别的 umuo 实例，再 `open` 并开始计时，每 100ms 合成一次撰写窗快捷键（默认 ⌥⌘A，可用参数改；不依赖选区，Rune 版沿用同一默认键），直到出现属于该进程的新窗口，取 5 次的中位数。发按键与查窗口用系统自带的 osascript 或 swift 脚本，不加依赖。终端需要辅助功能授权，在脚本开头检查并提示。同一个脚本在阶段 0 对 Rune 原型复用。把冷启动方法补进 NATIVE-WALKTHROUGH.md「性能测量」一节。

改动：`scripts/perf-baseline.sh`；`docs/release/NATIVE-WALKTHROUGH.md`

验收：

- `sh scripts/perf-baseline.sh --help` 列出参数；检测到多个 umuo 实例时报错退出
- 检测到终端没有辅助功能授权时给出明确提示并退出，不输出半截数据
- NATIVE-WALKTHROUGH.md 的性能测量一节写明冷启动的定义（`open` 到撰写窗出现）、采样次数和取中位数
- 文件路径不在 release.yml 的 paths 内

验证：自动：`sh -n` 语法检查与 --help；实际数值由 PM1-05 在真机上跑出

<a id="pm1-05"></a>

#### PM1-05 真机测出现版本 release 包的四项基线

依赖：PM1-04 · agent 可独立完成：否 · 触发发版：否 · 规模：S

对应 §7 阶段 -1 第 4 条、§11 第 4 条（建议：同意补测）。在 Apple Silicon 主力机（macOS 26）上，用 GitHub Releases 上的最新正式包（安装 `umuo-v<版本>.dmg`，不用 debug 构建或冒烟包），按 PM1-04 的脚本和走查手册测四项：空闲 phys_footprint、空闲 CPU、.dmg 体积、冷启动到可响应快捷键的时间。有 macOS 14 设备时也测一遍，阶段 0 判据 3 要两端对比。在 CROSS-PLATFORM.md 新增「基线」小节，记下机型、芯片、系统版本、版本号、日期和原始数值，供阶段 0 判据 7 对比。

改动：`docs/CROSS-PLATFORM.md`

验收：

- CROSS-PLATFORM.md 有基线小节，四项都有数值，并写明版本号、机型和系统版本
- 测量前确认只有一个 umuo 实例（记录 `ps` 输出）
- 用的是正式 release 包，不是开发构建

验证：真机：维护者运行 scripts/perf-baseline.sh 并贴出原始输出

<a id="pm1-06"></a>

#### PM1-06 现 SwiftUI 版 Sparkle N → N+1 真机验收，并确认 SUFeedURL 覆盖生效

依赖：无 · agent 可独立完成：否 · 触发发版：否 · 规模：M

对应 §7 阶段 -1 第 5 条、§6 Sparkle 与 TCC、§11 第 4 条。RELEASE.md 和开发计划阶段 G 里「真实 N → N+1」仍是待办。步骤：在主力机（或测试账户）上安装 GitHub Releases 的次新正式版 N，配好两个以上供应商的 Key、开机自启和四项权限，再用「检查更新」升到最新版 N+1。逐项记录：验签与替换是否成功；重启后 settings.json、history.db 是否完好；Key 经一次授权后能否读取；四项 TCC 用实际功能验（⌃⌃ 划词、⌥⌥ 替换、⌥⌘O 截图、按住 Fn 语音），不看系统设置里的开关；LaunchAgent 是否仍指向 `umuo.app/Contents/MacOS/umuo`。另加一项是阶段 0 判据 8 的前提：`defaults write app.umuo.desktop SUFeedURL https://<一个不存在的 https 地址>` 后点「检查更新」，应当报错并指向该地址，证明 Sparkle 2.10 读 defaults 覆盖；做完 `defaults delete app.umuo.desktop SUFeedURL`，再确认能正常检查更新。如果想把 PM1-07 / PM1-08 那次发版也验一遍，可以在它发布时按同样步骤复测。结果写进 RELEASE.md，并勾掉开发计划阶段 G 的对应项。

改动：`docs/release/RELEASE.md`；`docs/IMPLEMENTATION-PLAN.md`；`docs/CROSS-PLATFORM.md`

验收：

- RELEASE.md 记下 N、N+1 的版本号和逐项结果（验签替换、设置与历史、Key、四项权限的实际功能、LaunchAgent）
- SUFeedURL 覆盖实验的结果（生效或不生效）写进 CROSS-PLATFORM.md 阶段 -1 记录；不生效时注明阶段 0 判据 8 需要换做法
- 实验后 defaults 里已没有 SUFeedURL 键，正式通道恢复正常

验证：真机走查，由维护者执行并记录

<a id="pm1-07"></a>

#### PM1-07 根工具链升级到 Rune 所需版本（仅当 PM1-03 判定 1.98.1 不行）

依赖：PM1-03 · agent 可独立完成：是 · 触发发版：是 · 规模：S

对应 §7 阶段 -1 第 3 条：工具链升级单独作为一次发版。把根 `rust-toolchain.toml` 的 channel 改成 PM1-03 定的最低可用版本，修掉新版 rustfmt 和 clippy 报出的问题（会改到 `crates/*/src`），本机跑 `bun run verify`。合入后删掉 PM1-03 加的 `apps/desktop/rust-toolchain.toml`，回到单一来源。rust-toolchain.toml 和 crates/*/src 都在 release.yml 的触发路径里，所以 release_trigger=true。合入时机：独立 PR、不混入功能改动，在维护者下一次计划发版时单独发一版。这样有回归时只可能是工具链引起的；也避免为它额外让用户多做一次 Keychain 重新授权（见 AGENTS.md「合并即发版」）。阶段 0 不等它：期间 apps/desktop 用临时 toolchain 文件。最迟在阶段 2 切换前要合入：阶段 2 的切换 PR P2-20 依赖本任务，并验收 `apps/desktop/rust-toolchain.toml` 不存在，保证切换后的 release.yml 不用嵌套工具链构建（AGENTS.md「工具链以根 rust-toolchain.toml 为准」）。PM1-03 判定 1.98.1 可用时，本任务直接关闭并视为满足。

改动：`rust-toolchain.toml`；`crates/*/src/**（仅 lint 修正）`；`apps/desktop/rust-toolchain.toml（删除）`

验收：

- `bun run verify` 本机通过；`gh workflow run ci.yml --ref <分支>` 通过
- PR 说明写明随哪次发版合入，以及为什么单独发
- 合入后 `apps/desktop/rust-toolchain.toml` 已删除，desktop.yml 仍然通过
- 发版后在真机上做一次快速走查（NATIVE-WALKTHROUGH 发版前快速走查），没有退步
- PM1-03 判定不需要升级时，CROSS-PLATFORM.md 阶段 -1 记录写明本任务已关闭、视为满足

验证：自动：bun run verify、CI；真机：发版后快速走查

<a id="pm1-08"></a>

#### PM1-08 本机 verify 接入 apps/desktop（根 package.json）

依赖：PM1-02 · agent 可独立完成：是 · 触发发版：是 · 规模：S

AGENTS.md 要求「新增 CI 门禁时同步接入本机 verify」，§8 要求 `bun run verify` 按当前系统跑对应子集。在根 package.json 加 `verify:desktop`，调 `sh apps/desktop/scripts/verify.sh`，并接到 `verify` 链的末尾。package.json 在 release.yml 的触发路径里，所以单列成任务，release_trigger=true：随下一次正常客户端发版攒批合入（可与 PM1-07 同批），不为它单独发版。合入前开发者直接跑 `sh apps/desktop/scripts/verify.sh`。AGENTS.md「开发与验证」同步加一句（.md 不触发发版）。

改动：`package.json`；`AGENTS.md`

验收：

- `bun run verify:desktop` 本机通过；`bun run verify` 依次跑完原有步骤和 desktop 步骤
- PR 说明写明攒批进哪次发版
- AGENTS.md 提到 verify:desktop

验证：自动：本机 bun run verify；CI 通过

<a id="pm1-09"></a>

#### PM1-09 现 SwiftUI 版全量真机走查（对照基线）

依赖：无 · agent 可独立完成：否 · 触发发版：否 · 规模：M

依赖 §11 第 4 条（建议：在阶段 0 之前补做；未拍板，按建议推进）。按 NATIVE-WALKTHROUGH.md 全表（第 1–8 节，不只是快速走查）走一遍当前正式版，逐项记「通过 / 不通过 / 跳过」并附现象。这份记录既是阶段 0 的对照，也是阶段 1 的前置条件（「SwiftUI 版完成一次全量真机走查并记录结果作为对照基线」），阶段 1 退出时要逐项和它比退步。有 macOS 14 设备时至少把第 2、5、6、8 节在 14 上也走一遍。结果写进 NATIVE-WALKTHROUGH.md「结果」一节或带日期的记录。

改动：`docs/release/NATIVE-WALKTHROUGH.md`

验收：

- 每个编号都有结论，不通过的附复现步骤
- 记下版本号、机型、系统版本、显示器数量
- 记录合入 main（文档变更，不触发发版）

验证：真机走查，由维护者执行

<a id="pm1-10"></a>

#### PM1-10 阶段 0 设备与账户：macOS 14、macOS 26、升级演练账户、Windows

依赖：无 · agent 可独立完成：否 · 触发发版：否 · 规模：S

对应 §7 阶段 -1 第 6 条。按方案原文，设备只是阶段 3、4 的前置；但阶段 0 本身就要用到：判据 3 要 macOS 14 与 26 各跑一遍，判据 8 要在测试账户或备用机上做升级演练，Windows 限时验证要 Windows。所以这里先备阶段 0 的部分：(1) Apple Silicon 上能跑 macOS 14 的设备（真机，或 Apple Virtualization 虚拟机；虚拟机里 TCC、VoiceOver、全屏 Space 能不能测要先确认）；(2) macOS 26 主力机；(3) 一个测试用户账户或一台备用 Mac，在上面做 defaults 覆盖和测试 feed，不污染主力环境；(4) Windows 11 x64 真机或虚拟机，装好中文与日文输入法；最好有第二块显示器，用于后面的多显示器项。Omarchy 设备单列为 PM1-12，不挡阶段 0。

改动：`docs/CROSS-PLATFORM.md（设备清单记录）`

验收：

- CROSS-PLATFORM.md 阶段 -1 记录列出四类设备 / 账户的型号与系统版本
- macOS 14 环境里能装上并启动现正式版
- Windows 环境能跑 `rustup` 并编过 apps/desktop（或明确只用 CI，只拿真机做交互验证）

验证：人工：维护者准备并登记

<a id="pm1-11"></a>

#### PM1-11 开工前决定：§11 第 3 条止损数字，并确认第 2、5、6、7 条按建议推进

依赖：PM1-05 · agent 可独立完成：否 · 触发发版：否 · 规模：S

§11「开工前（阶段 -1、0）」这几条要由维护者拍板。第 3 条没有建议值，必须定数：阶段 0 判据 7 的内存倍数（相对 PM1-05 的 phys_footprint 基线）、空闲 CPU 上限、冷启动时间上限（.dmg ≤ 30 MB 已定）；Rune 连续 N 周无法升级且有阻断缺陷就回到方案 A 的 N；阶段 1 允许的本地 Rune 补丁数量；阶段 2 删除 apps/macos 前的观察期。agent 可以根据基线起草候选值和理由，由维护者定。其余几条在文档里写明当前采用的做法：第 2 条（最低系统版本）由阶段 0 在 14 上的结果决定，现在只记录默认守住 14；第 5 条按建议保留 Sparkle.framework；第 6 条按建议允许少量 Swift 桥接；第 7 条没有建议值，要么现在定，要么明确推迟到阶段 0 的 Windows 限时验证结束时再定。结果写回 CROSS-PLATFORM.md §7 阶段 0 判据 7 和 §11，已定的条目按第 1 条的格式标「已定（日期）」。

改动：`docs/CROSS-PLATFORM.md`

验收：

- §7 阶段 0 判据 7 写成具体数字
- §11 第 3 条标为已定，所有数字齐全
- §11 第 2、5、6、7 条各自标明已定、按建议推进或推迟到哪个节点

验证：人工：维护者确认文档改动

<a id="pm1-12"></a>

#### PM1-12 Omarchy 真机准备（阶段 4 前置，不挡阶段 0）

依赖：无 · agent 可独立完成：否 · 触发发版：否 · 规模：S

对应 §7 阶段 -1 第 6 条的 Omarchy 部分、§5。准备一台装 Omarchy（Arch + Hyprland）的 x86_64 真机。版本按 §11 第 17 条的建议起点：未拍板时先装稳定版，并记录版本号。该机只是阶段 4 的前置，不在本阶段出口的依赖里，阶段 4 的根任务直接依赖本任务。

改动：`docs/CROSS-PLATFORM.md（设备清单记录）`

验收：

- CROSS-PLATFORM.md 记下机型、Omarchy 版本与 Hyprland 版本
- 能登录到 Hyprland 会话，托盘区与剪贴板工具可用

验证：人工：维护者准备并登记

<a id="pm1-13"></a>

#### PM1-13 阶段 -1 出口 / 止损判断

依赖：PM1-01, PM1-02, PM1-03, PM1-05, PM1-06, PM1-09, PM1-10, PM1-11 · agent 可独立完成：否 · 触发发版：否 · 规模：S

汇总本阶段产出，判断能否进入阶段 0，结论写进 CROSS-PLATFORM.md 阶段 -1 记录，供阶段 0 的根任务依赖。退出条件：PM1-01、02、03 已合入；PM1-05、06、09、10、11 有记录；PM1-07、PM1-08 是发版批次任务，出口不要求已合入，但要求 PR 已就绪并写明批次（PM1-03 判定不需要升级时，PM1-07 记为已关闭）。另外登记两件留给后续阶段的事：desktop.yml 两个 job 的 check 名称（阶段 0 出口设为 main 必需检查时用）；PM1-07 是阶段 2 切换 PR P2-20 的前置。放弃 / 暂停判据：(1) Rune 在不早于 2026-12-02 的 rev 上，即使用它自己要求的工具链，在 macOS 或 Windows 上也编不过，且不是加本地 `[patch]` 就能解决的 → 不进阶段 0，停在方案 A；(2) 现 SwiftUI 版 Sparkle N → N+1 本身失败 → 先在 SwiftUI 版走正常发版修好更新链，修好前不做任何 Rune 升级演练；(3) SUFeedURL 覆盖无效 → 阶段 0 判据 8 改用别的测试 feed 方案后再开工；(4) 没有 macOS 14 环境或 Windows 环境 → 对应的判据 3、Windows 限时验证不能执行，阶段 0 不得宣告通过；(5) §11 第 3 条数字未定 → 判据 7 无法判断，阶段 0 不得开始性能对比。

改动：`docs/CROSS-PLATFORM.md`

验收：

- CROSS-PLATFORM.md 阶段 -1 记录列出每项的结果和证据链接（PR、Actions 运行、走查记录）
- 明确写出 go / no-go，并逐条说明五条判据都没有触发
- PM1-07、PM1-08 的 PR 链接和所属发版批次已登记（或 PM1-07 已关闭的说明）
- desktop.yml 两个 job 的 check 名称已登记，注明由阶段 0 出口设为必需检查

验证：人工：维护者审阅并签字确认

<a id="p0"></a>

## 阶段 0 原型（唯一能无损回到方案 A 的节点）

在独立 workspace apps/desktop/（不在 release.yml 触发路径内，全阶段 release_trigger=false）里搭 Rune 原型，跑通「托盘 → 全局快捷键 → 读选区 → umuo-app 流式翻译 → 非激活浮窗」的 macOS 与 Windows 两个实现，用同一组 platform trait 检验接口设计；真机逐条回答 §7 的 8 条放弃判据，完成 9 个记录项和 6 项 Windows 限时验证，并把 Bundle ID、配置目录、settings.json、history.db、Keychain、Sparkle、TCC、LaunchAgent、Info.plist 与签名指定要求逐项单列核验。最便宜的放弃判据排在前面（macOS 14 启动冒烟、判据 1/2/5 只依赖外壳），以便尽早止损。阶段产物是一份逐条结论，加上维护者的 go / no-go 决定（P0-48）。这是唯一能无损回到方案 A 的节点：crates/*、根 Cargo.toml/Cargo.lock、package.json、scripts/、.github/scripts/、release.yml、ci.yml 一律不改；原型 CI 只放在 PM1-02 建的独立 .github/workflows/desktop.yml，不进入发版门禁。

**出口条件**

- 8 条放弃判据各有真机结论和证据：判据 1 见 P0-08、P0-25；判据 2 见 P0-09、P0-25；判据 3 见 P0-03、P0-25；判据 4 见 P0-17、P0-25；判据 5 见 P0-10、P0-25；判据 6 见 P0-16、P0-25；判据 7 见 P0-26（阈值取自 PM1-11，测量包注册 ⌥⌘A 且内嵌 Sparkle.framework，冷启动按 PM1-04 口径 5 次取中位数）；判据 8 见 P0-24 与 P0-30 至 P0-34
- 9 个记录项有结果（P0-35、P0-36）：Rune 托盘、App::global_shortcut、system_material、Sparkle 与 Rune 共存、kAEGetURL 冷热启动、Esc 注销、AX 写回、旧 Keychain 条目读取、Rune rev 升级演练耗时
- 6 项 Windows 限时验证有结果（P0-43、P0-44）：选区覆盖率矩阵（含 UIA 超时降级）、一次选区写回（两条路线）、Windows.Media.Ocr 中日英样张、可交互覆盖层三项、低级钩子按键延迟、transcribe.cpp 在 Windows CI 从源码编译；另附 Windows 性能与签名现状记录（P0-45）
- platform trait 复核完成（P0-46）：每个方法写明 macOS 与 Windows 两端的实现位置，desktop.yml 三端 job 保持绿色
- 兼容项逐项有结论：签名指定要求与现正式包逐字相同；升级后 settings.json、history.db、Keychain、四项 TCC 与 LaunchAgent 的结果；macOS 14 能否启动
- P0-47 已把结论回写 docs/CROSS-PLATFORM.md §4、§6（TCC、最低系统版本）和 §7；整个阶段没有改 ci.yml 与 release.yml，合并后 Release 工作流没有被触发
- P0-48 的维护者决定已写入方案并注明日期，决定是以下之一：go、回到方案 A、go 但收窄 Windows、go 但抬高最低版本；阶段 1 的根任务依赖 P0-48

| 编号 | 任务 | 依赖 | agent | 发版 | 规模 |
| --- | --- | --- | --- | --- | --- |
| [P0-01](#p0-01) | apps/desktop 原型骨架：钉 Rune rev、补丁清单与 pin 检查、开发构建隔离 | PM1-13 | 是 | 否 | M |
| [P0-02](#p0-02) | macOS 外壳：托盘与非激活 overlay 浮窗（静态内容） | P0-01 | 是 | 否 | M |
| [P0-03](#p0-03) | 真机：macOS 14 启动冒烟（尽早触发判据 3） | P0-02, PM1-10 | 否 | 否 | S |
| [P0-04](#p0-04) | 非激活撰写窗与输入法（判据 2 的实现） | P0-02 | 是 | 否 | M |
| [P0-05](#p0-05) | 他人全屏 Space 与切换桌面时浮层可见、不抢焦点（判据 1 的实现） | P0-02 | 是 | 否 | M |
| [P0-06](#p0-06) | platform trait 初稿、Capabilities、host.rs 与替身平台 | P0-01 | 是 | 否 | M |
| [P0-07](#p0-07) | macOS 自写 CGEventTap：连按与按住修饰键（判据 5 的实现） | P0-02, P0-06 | 是 | 否 | M |
| [P0-08](#p0-08) | 真机：判据 1 全屏 Space / 切换桌面（macOS 26） | P0-05 | 否 | 否 | S |
| [P0-09](#p0-09) | 真机：判据 2 非激活撰写窗输入法（macOS 26） | P0-04 | 否 | 否 | S |
| [P0-10](#p0-10) | 真机：判据 5 CGEventTap 与 Rune 事件循环共存（macOS 26） | P0-07 | 否 | 否 | S |
| [P0-11](#p0-11) | Rune 无窗口快照测试（浮窗、撰写窗） | P0-02, P0-04 | 是 | 否 | S |
| [P0-12](#p0-12) | macOS 读选区：主线程外 AX、截止时间、安全输入、选区外框与前台应用名（判据 6 的实现） | P0-06 | 是 | 否 | L |
| [P0-13](#p0-13) | 兼容：Keychain 旧条目只读（自写 SecItem，不用 rune::credentials） | P0-06 | 是 | 否 | M |
| [P0-14](#p0-14) | 兼容：配置目录、settings.json 与 history.db 原样打开 | P0-06 | 是 | 否 | S |
| [P0-15](#p0-15) | macOS 主链路：⌃⌃ → 读选区 → umuo-app 流式翻译 → 非激活浮窗 | P0-07, P0-12, P0-13, P0-14 | 是 | 否 | M |
| [P0-16](#p0-16) | 真机：判据 6 主线程外读 AX 且自家 key 面板显示时不崩溃（macOS 26） | P0-04, P0-12 | 否 | 否 | S |
| [P0-17](#p0-17) | 真机：判据 4 VoiceOver 读浮窗正文（macOS 26） | P0-15 | 否 | 否 | S |
| [P0-18](#p0-18) | 记录项实现：组合键 global_shortcut 与全局 Esc 注册 / 注销 | P0-04, P0-06 | 是 | 否 | M |
| [P0-19](#p0-19) | 记录项实现：system_material 玻璃 | P0-04, P0-11 | 是 | 否 | S |
| [P0-20](#p0-20) | 记录项实现：macOS AX 原地写回一次 | P0-12 | 是 | 否 | M |
| [P0-21](#p0-21) | TCC 探针：`--tcc-probe` 逐项触发四项权限 | P0-07, P0-12 | 是 | 否 | M |
| [P0-22](#p0-22) | Sparkle.framework 获取脚本（不依赖 SwiftPM） | P0-01 | 是 | 否 | S |
| [P0-23](#p0-23) | 兼容：组装 umuo.app（Bundle ID、可执行文件名、Info.plist、权利、签名指定要求自检） | P0-15, P0-18, P0-21, P0-22 | 是 | 否 | M |
| [P0-24](#p0-24) | 真机：正式自签名证书签名，指定要求与现正式包逐字相同 | P0-23, PM1-10 | 否 | 否 | S |
| [P0-25](#p0-25) | 真机：判据 3 macOS 14 全量复跑（判据 1、2、4、5、6） | P0-03, P0-04, P0-05, P0-15, P0-23 | 否 | 否 | M |
| [P0-26](#p0-26) | 真机：判据 7 release 包性能对比基线 | P0-23, P0-27, PM1-05, PM1-11 | 否 | 否 | S |
| [P0-27](#p0-27) | 记录项实现：内嵌 Sparkle 与 Rune / winit 事件循环共存 | P0-22, P0-23 | 是 | 否 | M |
| [P0-28](#p0-28) | 记录项实现：自装 kAEGetURL 处理器与 PopClip 来源核验 | P0-15, P0-23 | 是 | 否 | M |
| [P0-29](#p0-29) | 升级演练准备：测试 feed、appcast 生成与演练步骤 | P0-23 | 是 | 否 | M |
| [P0-30](#p0-30) | 真机：判据 8 升级演练（安装段）SwiftUI 现正式版 → Rune 原型 | P0-24, P0-29, PM1-06, PM1-10 | 否 | 否 | M |
| [P0-31](#p0-31) | 兼容（演练）：升级后 settings.json 与 history.db | P0-30 | 否 | 否 | S |
| [P0-32](#p0-32) | 兼容（演练）：升级后 Keychain 旧条目读取 | P0-30 | 否 | 否 | S |
| [P0-33](#p0-33) | 兼容（演练）：升级后四项 TCC 权限 | P0-30, P0-21 | 否 | 否 | S |
| [P0-34](#p0-34) | 兼容（演练）：升级后 LaunchAgent 开机自启 | P0-30 | 否 | 否 | S |
| [P0-35](#p0-35) | 记录项：一次 Rune rev 升级演练并记录耗时 | P0-11, P0-04, P0-05 | 是 | 否 | S |
| [P0-36](#p0-36) | 真机：macOS 记录项走查（macOS 26，dev 身份包） | P0-02, P0-13, P0-15, P0-18, P0-19, P0-20, P0-27, P0-28, P0-29, P0-35 | 否 | 否 | M |
| [P0-37](#p0-37) | Windows 外壳：托盘与可交互覆盖层（含编辑态） | P0-02, P0-06 | 是 | 否 | M |
| [P0-38](#p0-38) | Windows 修饰键手势与组合键：低级键盘钩子 | P0-37 | 是 | 否 | L |
| [P0-39](#p0-39) | Windows 读选区：UIA TextPattern、超时、IsPassword 与前台应用名 | P0-06 | 是 | 否 | M |
| [P0-40](#p0-40) | Windows Ctrl+C 降级、凭据只读与主链路接线 | P0-38, P0-39 | 是 | 否 | M |
| [P0-41](#p0-41) | Windows 选区写回试验：SendInput Unicode 键入 vs 受控粘贴 | P0-40 | 是 | 否 | M |
| [P0-42](#p0-42) | Windows.Media.Ocr 与 Vision 对比工具及中日英样张 | P0-01 | 是 | 否 | M |
| [P0-43](#p0-43) | Windows 限时验证：transcribe.cpp 在 Windows CI 从源码编译 | P0-01 | 是 | 否 | M |
| [P0-44](#p0-44) | 真机：Windows 限时验证走查 | P0-37, P0-38, P0-40, P0-41, P0-42, PM1-10 | 否 | 否 | M |
| [P0-45](#p0-45) | 真机：Windows 原型性能与签名现状记录 | P0-40, PM1-10 | 否 | 否 | S |
| [P0-46](#p0-46) | platform trait 复核：macOS 与 Windows 两个实现对照 | P0-15, P0-20, P0-40, P0-41 | 是 | 否 | M |
| [P0-47](#p0-47) | 阶段 0 结论汇总与方案回写 | P0-03, P0-08, P0-09, P0-10, P0-16, P0-17, P0-24, P0-25, P0-26, P0-31, P0-32, P0-33, P0-34, P0-36, P0-43, P0-44, P0-45, P0-46 | 是 | 否 | M |
| [P0-48](#p0-48) | 阶段 0 出口 / 止损判断（go / no-go） | P0-47 | 否 | 否 | S |

**风险**

- Rune API 名称没有对照所钉 rev 的源码核实：方案写 `rune::Tray`，README 写 `App::tray`；`KeyPolicy::None/OnDemand`、`register_shortcut`、`allow_unmodified_shortcuts`、`App::headless_runtime` 也只在 README 或审查意见里出现过。任务描述里的 API 名一律以所钉 rev 为准
- P0-15 如果必须改 umuo-app 的公共 API，就会碰到 crates/*/src 这条发版触发路径：要么攒批随正常客户端发版合入，要么先在 apps/desktop 内临时复制。阶段 0 默认用后者，以保持「放弃无损」
- desktop CI 只能放在 PM1-02 建的独立 .github/workflows/desktop.yml：release.yml 以 workflow_call 调 ci.yml 当发版门禁，任何任务误改 ci.yml 都会把原型检查塞进发版门禁（P0-01、P0-43 的验收已断言 ci.yml 无改动）
- macOS 26 上判据 1、2、5、6 的首轮结论来自未打包的开发构建，权限挂在 Terminal 名下。打包后的表现由 P0-25（macOS 14）和 P0-36（macOS 26，dev 身份包）复核；如果两者不一致，以打包结果为准
- `--identity dev` 是本拆分新增的，方案里没有。它与正式版同时声明 umuo://，PopClip 深链接测试必须先移走正式版或在演练机上做
- 判据 7 的内存倍数、空闲 CPU 和冷启动上限都依赖 PM1-11 给出数字；数字没定时 P0-26 只能交数据、不能判定。P0-26 的冷启动依赖 P0-18 注册的 ⌥⌘A，体积依赖 P0-27 内嵌的 Sparkle.framework，二者任一缺失测出的数字都不能与基线比较
- §11 第 2 条（macOS 14）、第 7 条（Windows 失败）和第 5 条的失败分支，方案都没给建议，只能按 PM1-11 确认的结果执行，最终在 P0-48 由维护者决定
- 正式证书、EdDSA 私钥和升级演练只能由维护者在本机、测试账户或备用机上完成（P0-24、P0-30 至 P0-34）。演练会改动真实的 /Applications/umuo.app、Keychain 授权和 TCC 状态，收尾必须删除 SUFeedURL 并重装正式版
- sparkle-appcast.ts 把 enclosure 前缀写死为正式仓库，P0-29 只能在生成后替换 URL；SUFeedURL 覆盖在 Sparkle 2.10 上是否生效以 PM1-06 的结论为准
- macOS 判据走查 7 项、Windows 走查 3 项，真机工作量全落在维护者身上（共 18 个 agent_can_do=false 任务），macOS 14、macOS 26、演练机和 Windows 四套环境要按 PM1-10 排期
- Windows 默认键位按 §11 第 11 条的建议起点临时选用，不能当最终结论；Windows 首版范围（§11 第 10、12 条）要等阶段 3 前再定

### 任务详情

<a id="p0-01"></a>

#### P0-01 apps/desktop 原型骨架：钉 Rune rev、补丁清单与 pin 检查、开发构建隔离

依赖：PM1-13 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 PM1-01 建好的占位 workspace 上扩展（不是新建）：bin 名 `umuo`，以 path 依赖引用 `../../crates/umuo-app`、`umuo-core`、`umuo-store`；Rune 按 git rev 钉住，所钉 rev 须包含 2026-12-02 的面板输入法候选窗与非激活光标修复（不能照搬 Hex 的 2026-11-23 rev），`[patch.crates-io]` 按 Rune README 要求填写；在 `apps/desktop/RUNE-PINS.md` 记 rev、选取理由、补丁清单逐条来源。PM1-02 建的独立 CI `.github/workflows/desktop.yml` 里加一步：拉取所钉 rev 的 `scripts/check_rune_pins.py` 并以 `--rune-manifest` 运行。不改 ci.yml：release.yml 以 workflow_call 调 ci.yml 当发版门禁，原型检查不能进入这道门禁。开发构建（cargo run 与 dev 身份包）默认用独立开发配置目录、默认不注册全局快捷键（release 身份包的无参数默认行为在 P0-23 定），沿用 `--hotkeys` / `--no-hotkeys`。阶段 -1 出口 PM1-13 通过才开工（止损关口）。工具链按 PM1-03 / PM1-07 的结论。本任务只改 apps/desktop/ 与 desktop.yml（都不在 release.yml 触发路径内），release_trigger=false。`.github/scripts/**` 与 `.github/workflows/release.yml` 在触发路径内，不得改。

改动：`apps/desktop/Cargo.toml`；`apps/desktop/Cargo.lock`；`apps/desktop/src/main.rs`；`apps/desktop/RUNE-PINS.md`；`.github/workflows/desktop.yml（PM1-02 建的独立 desktop CI，加 pin 检查步骤）`

参照：docs/CROSS-PLATFORM.md §3（Rune 版本）、§7 阶段 -1 第 1 条；.github/workflows/release.yml paths 与 workflow_call ci.yml；anomalyco/rune README（check_rune_pins.py、[patch.crates-io]）；anomalyco/hex Cargo.toml

验收：

- `git diff --stat main` 只涉及 apps/desktop/ 与 .github/workflows/desktop.yml；没有改 ci.yml、crates/*、根 Cargo.toml / Cargo.lock、rust-toolchain.toml、package.json、bun.lock、scripts/、.github/scripts/、release.yml
- desktop.yml 在 macOS arm64 与 Windows x64 上 `cargo check` / `cargo test` 通过
- RUNE-PINS.md 列出的 rev 晚于或等于 2026-12-02 修复提交，列出补丁条目数与每条来源
- check_rune_pins.py 在 desktop.yml 中通过；人为改错一条 patch 时失败
- 开发构建不带参数运行时日志打印开发配置目录，且不注册任何全局快捷键

验证：自动：desktop.yml；合入 main 后确认 Release 工作流未被触发。

<a id="p0-02"></a>

#### P0-02 macOS 外壳：托盘与非激活 overlay 浮窗（静态内容）

依赖：P0-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

起 Rune 事件循环（占主线程），Accessory 激活策略（等价 LSUIElement）。托盘用 Rune 的托盘 API（方案写 `rune::Tray`，README 为 `App::tray`，以所钉 rev 为准），扁平菜单：翻译、撰写、退出。用 `App::overlay` 做非激活浮窗：静态原文 / 译文、复制、关闭、钉住按钮，可访问名称齐全。若 Rune 托盘在 macOS 不可用，参考 Hex `src/macos_rune/status_item.rs` 自写 `NSStatusItem` 并在 RUNE-PINS.md 记原因。这是判据 1、2、5 与 macOS 14 冒烟的共同底座，故意不接流水线以便尽早开测。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/main.rs`；`apps/desktop/src/ui/panel.rs`；`apps/desktop/src/ui/tray.rs`；`apps/desktop/src/platform/macos/mod.rs`

参照：apps/macos/Sources/Umuo/App/StatusBar.swift；apps/macos/Sources/Umuo/Panel/PanelWindow.swift；anomalyco/hex src/macos_rune/status_item.rs；anomalyco/rune examples/overlay

验收：

- macOS CI 编译通过；开发构建可启动并输出托盘已创建日志
- 生成走查清单 `apps/desktop/docs/walkthrough-p0.md` 的「外壳」一节：前台不变（lsappinfo front）、Dock / ⌘Tab 不出现、复制写入剪贴板、托盘深浅色可见
- 托盘实现方式（Rune 托盘 / 自写 NSStatusItem）写进 RUNE-PINS.md

验证：自动：cargo check/test；真机结论在 P0-03、P0-36。

<a id="p0-03"></a>

#### P0-03 真机：macOS 14 启动冒烟（尽早触发判据 3）

依赖：P0-02, PM1-10 · agent 可独立完成：否 · 触发发版：否 · 规模：S

在 PM1-10 准备的 macOS 14 设备上运行 P0-02 的开发构建（release profile），只确认能启动、托盘出现、浮窗能弹出与关闭。Hex 最低 macOS 15、Rune 在 14 无先例，放在最前面是为了让最便宜的放弃判据先出结果。不过时按 §11 第 2 条（方案未给建议，按 PM1-11 确认的结果）把「抬高最低版本并同步 appcast minimumSystemVersion」或「回到方案 A」交维护者，阶段 0 其余任务暂停。

改动：`阶段 0 结论记录（apps/desktop/docs/stage0-results.md，P0-47 汇总）`

参照：docs/CROSS-PLATFORM.md §6 最低系统版本、§11 第 2 条

验收：

- 记录 macOS 14.x 具体版本号、能否启动、崩溃日志（如有）
- 托盘与浮窗各一张截图

验证：真机（维护者，macOS 14）。

<a id="p0-04"></a>

#### P0-04 非激活撰写窗与输入法（判据 2 的实现）

依赖：P0-02 · agent 可独立完成：是 · 触发发版：否 · 规模：M

Rune 做最小非激活撰写窗：多行 TextEdit + 复制按钮，接收键盘输入但不激活应用、不改前台；Esc 关闭并把焦点还给原应用。依赖 P0-01 所钉 rev 中 2026-12-02 的面板输入法候选窗修复。窗口层级参考现 ComposeWindow 的 `.moveToActiveSpace` + `.fullScreenAuxiliary`。也作为判据 6「自家 key 面板显示时主线程外读 AX」的 key 面板。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/ui/compose.rs`

参照：apps/macos/Sources/Umuo/Compose/ComposeWindow.swift；docs/release/NATIVE-WALKTHROUGH.md §4

验收：

- headless 测试断言输入框、复制按钮存在且有可访问名称
- headless 测试经 TextEdit 输入后复制按钮拿到文本
- 走查清单补「撰写窗 / 输入法」一节（拼音、日文、候选窗位置、光标闪烁、前台不变）

验证：自动：cargo test（Rune headless）；真机结论在 P0-09、P0-25。

<a id="p0-05"></a>

#### P0-05 他人全屏 Space 与切换桌面时浮层可见、不抢焦点（判据 1 的实现）

依赖：P0-02 · agent 可独立完成：是 · 触发发版：否 · 规模：M

让 P0-02 的浮窗与一个语音浮层占位（「录音中」胶囊）出现在他人全屏 Space 之上与切换后的桌面，不抢焦点，等价现有 `[.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]`。Rune 未暴露时在 platform/macos 用 objc2 对 Rune 创建的 NSWindow 设置 collectionBehavior，并登记进补丁清单。Hex 在此有未解决问题 #2875。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/ui/voice_hud.rs`；`apps/desktop/src/platform/macos/window_level.rs`

参照：apps/macos/Sources/Umuo/Panel/PanelWindow.swift:22；apps/macos/Sources/Umuo/Voice/VoicePanel.swift:52；anomalyco/hex issue #2875

验收：

- 编译通过；collectionBehavior 设置值有单测或日志断言
- 若用 objc2 补丁，RUNE-PINS.md 有登记
- 走查清单补「全屏 Space」一节

验证：自动：cargo check/test；真机结论在 P0-08、P0-25。

<a id="p0-06"></a>

#### P0-06 platform trait 初稿、Capabilities、host.rs 与替身平台

依赖：P0-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 `apps/desktop/src/platform/mod.rs` 定义阶段 0 用到的最小 trait 集：Selection、SelectionBounds、WriteBack、SecureInput、ModifierHotkeys、Hotkeys、FrontmostApp、Credentials（只读）、CursorPosition，加 `Capabilities`（replace、voice、speak、updater、hotkey_recorder、permissions、deep_link）。`host.rs` 实现 `umuo_app::Host` 四个方法（api_key、frontmost_app_name、write_target_token、write_back），全部委托 platform，回调不等 UI 线程。附 fake 平台供 CI。`default_config_dir` 的 HOME 解析暂在 apps/desktop 内实现后调 `umuo_app::paths::config_dir_for`，不改 crates/umuo-app（移入留到阶段 1 攒批）。Windows 实现（P0-37 起）必须用同一组 trait，最终形状在 P0-46 复核。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/mod.rs`；`apps/desktop/src/platform/fake.rs`；`apps/desktop/src/host.rs`；`apps/desktop/src/paths.rs`

参照：crates/umuo-app/src/host.rs；crates/umuo-app/src/paths.rs；crates/umuo-ffi（default_config_dir）；apps/macos/Sources/Umuo/Platform/SwiftHost.swift；docs/ARCHITECTURE.md §2.1–2.3

验收：

- `impl umuo_app::Host` 编译通过，Host 回调里没有阻塞等待主线程的代码
- fake 单测：api_key 未配置 Ok(None)、读出错 Err；write_back 在 token 不一致时报错
- HOME=/Users/x 时路径以 /Library/Application Support/app.umuo.desktop 结尾（单测）
- Capabilities 关闭 replace 时界面构造不生成替换入口（元素树单测）

验证：自动：cargo test（desktop.yml 的 Linux、macOS、Windows job）。

<a id="p0-07"></a>

#### P0-07 macOS 自写 CGEventTap：连按与按住修饰键（判据 5 的实现）

依赖：P0-02, P0-06 · agent 可独立完成：是 · 触发发版：否 · 规模：M

objc2 + CoreGraphics 自写 CGEventTap，放专用线程的 CFRunLoop，实现 ModifierHotkeys：⌃⌃ 连按（划词）、按住 Fn / 右 Command（语音，原型只显示按下 / 松开）。只监听不吞无关键；`tapIsEnabled` 被禁时重新启用；补齐输入监控授权后不重启即启动监听。不用 Rune 的修饰键 API（没有 Fn）。规则对照 ModifierTap.swift、VoiceModifier.swift，只做原型所需最小部分。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/macos/modifier_tap.rs`

参照：apps/macos/Sources/Umuo/Platform/ModifierTap.swift；apps/macos/Sources/Umuo/Platform/VoiceModifier.swift；anomalyco/hex src/suppression/tap.rs、src/recognition/hotkeys.rs

验收：

- 连按时间窗与按住判定为纯函数并有单测（fake 事件序列）
- tap 被禁后重新启用的逻辑有单测或可注入测试
- 走查清单补「修饰键共存」一节

验证：自动：cargo test；真机结论在 P0-10、P0-25。

<a id="p0-08"></a>

#### P0-08 真机：判据 1 全屏 Space / 切换桌面（macOS 26）

依赖：P0-05 · agent 可独立完成：否 · 触发发版：否 · 规模：S

macOS 26 上用开发构建（Terminal 持有所需授权）验证：Safari / Keynote 全屏时触发，浮窗与语音浮层显示在全屏 Space 之上，原应用不退出全屏且仍是前台；切换桌面后再触发出现在当前桌面。不过即触发放弃判据 1，回到方案 A。macOS 14 上由 P0-25 复跑。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §7 阶段 0 放弃判据 1

验收：

- 每个场景记「通过 / 不通过」并附录屏
- lsappinfo front 显示原应用

验证：真机（维护者，macOS 26）。

<a id="p0-09"></a>

#### P0-09 真机：判据 2 非激活撰写窗输入法（macOS 26）

依赖：P0-04 · agent 可独立完成：否 · 触发发版：否 · 规模：S

在撰写窗里用简体拼音输入「你好世界」、日文输入「こんにちは」，候选窗贴近光标，原应用仍为前台，光标闪烁正常，Esc 后焦点回原应用。不过即放弃（判据 2）。macOS 14 由 P0-25 复跑。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §7 阶段 0 放弃判据 2

验收：

- 两种输入法各附截图，候选窗与光标距离不超过一行
- lsappinfo front 为原应用

验证：真机（维护者，macOS 26）。

<a id="p0-10"></a>

#### P0-10 真机：判据 5 CGEventTap 与 Rune 事件循环共存（macOS 26）

依赖：P0-07 · agent 可独立完成：否 · 触发发版：否 · 规模：S

开发构建加 `--hotkeys`（先退出正式版 umuo）：⌃⌃ 能弹浮窗；按住 Fn 浮层显示按住状态；浮窗显示期间与输入法候选窗打开时，其他应用打字（含 Control、Option 组合）不丢键、不延迟；tap 被系统禁用后自动恢复；撤销再补授输入监控不重启即可监听。不过即放弃（判据 5）。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §7 判据 5；docs/release/NATIVE-WALKTHROUGH.md A1b、§2、§6

验收：

- 五个场景逐项记结果
- 与现正式版主观对比打字无差别

验证：真机（维护者，macOS 26）。

<a id="p0-11"></a>

#### P0-11 Rune 无窗口快照测试（浮窗、撰写窗）

依赖：P0-02, P0-04 · agent 可独立完成：是 · 触发发版：否 · 规模：S

用 `App::headless_runtime` / headless `--snap` 对浮窗与撰写窗做元素树断言与 PNG 快照，作为 rev 升级演练（P0-35）的差异基准，也是 §8「Rune 无窗口测试替代 PanelLayoutSelfTest」的样例。发行构建不开 `tooling` feature。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/tests/ui_snapshot.rs`；`apps/desktop/tests/snapshots/`

参照：docs/CROSS-PLATFORM.md §8；apps/macos/Sources/Umuo/SelfTest/；anomalyco/rune README Headless 一节

验收：

- CI 无显示环境下通过
- 元素树断言覆盖译文、复制、关闭且都有可访问名称
- 改长译文后测试失败（快照有约束力）
- `cargo tree -e features --release` 不含 tooling

验证：自动：desktop.yml。

<a id="p0-12"></a>

#### P0-12 macOS 读选区：主线程外 AX、截止时间、安全输入、选区外框与前台应用名（判据 6 的实现）

依赖：P0-06 · agent 可独立完成：是 · 触发发版：否 · 规模：L

objc2 在专用线程读系统级焦点元素（AXUIElementCreateSystemWide），取选中文本与选区外框（字符范围 / 文本标记范围，取不到退回鼠标旁），每次调用带截止时间，超时降级。移植 `AX.isSecureInput`（`IsSecureEventInputEnabled()` + 角色 / 子角色），命中则拒绝读取。FrontmostApp 用焦点控件所属进程的 localizedName。实现 Selection、SelectionBounds、SecureInput、FrontmostApp、CursorPosition。⌘C 降级取词不在本阶段。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/macos/ax.rs`；`apps/desktop/src/platform/macos/frontmost.rs`

参照：apps/macos/Sources/Umuo/Platform/AX.swift；apps/macos/Sources/Umuo/Platform/Selection.swift；apps/macos/Sources/Umuo/Platform/FrontmostApp.swift；apps/macos/Tests/UmuoTests/FocusIdentityTests.swift

验收：

- 超时与降级逻辑用替身单测覆盖（模拟挂起的 AX 调用在截止时间内返回降级结果）
- 所有 AX 调用都经专用线程（代码审查 + 日志带线程名）
- 走查清单补「读选区」一节（Safari、Notes、VS Code、终端、密码框、SIGSTOP 目标）

验证：自动：cargo test；真机结论在 P0-16、P0-25。

<a id="p0-13"></a>

#### P0-13 兼容：Keychain 旧条目只读（自写 SecItem，不用 rune::credentials）

依赖：P0-06 · agent 可独立完成：是 · 触发发版：否 · 规模：M

`platform/macos/keychain.rs` 自写只读：`kSecClassGenericPassword`，service `app.umuo.desktop`，account 为供应商 id，不设 `kSecUseDataProtectionKeychain`；进程级关闭交互，静默读，`interactionNotAllowed`（errSecInteractionNotAllowed / errSecAuthFailed）报「读不出」而不是「未配置」。不用 `rune::credentials`（一个 service 只存一条、读删不能指定 account）。写入、删后重建、AccessGate、重新授权入口留阶段 1。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/macos/keychain.rs`

参照：apps/macos/Sources/Umuo/Platform/Keychain.swift；apps/macos/Sources/Umuo/App/KeychainReauth.swift；docs/CROSS-PLATFORM.md §6 Keychain

验收：

- 查询字典构造有单测，与 Keychain.swift 的 query(account) 字段逐项一致
- 三种结果（读出 / 读不出 / 未配置）映射到 Host::api_key 的 Ok(Some) / Err / Ok(None) 有单测
- `grep -r rune::credentials apps/desktop/src/platform/macos` 为空

验证：自动：cargo test；真机读取旧条目结论在 P0-36，升级后读取在 P0-32。

<a id="p0-14"></a>

#### P0-14 兼容：配置目录、settings.json 与 history.db 原样打开

依赖：P0-06 · agent 可独立完成：是 · 触发发版：否 · 规模：S

开发构建用显式参数（如 `--use-real-config`）开启真实配置目录模式，开发构建默认仍用开发目录；release 身份包无参数即用真实目录（P0-23）。经 `umuo_app::paths::config_dir_for` 与 umuo-app / umuo-store 的现有打开路径读写 settings.json 与 history.db：保留未知字段、不新建表、不改已发布迁移、旧收藏与用量表只保留。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/main.rs`；`apps/desktop/tests/compat_config.rs`；`apps/desktop/tests/fixtures/`

参照：crates/umuo-app/src/paths.rs；crates/umuo-store；docs/CROSS-PLATFORM.md §6 目录、数据

验收：

- 夹具测试：带未知字段的 settings.json 与旧版 history.db 经原型打开、改一个设置、关闭后，未知字段仍在，schema 版本不变，旧收藏表与用量表行数不变
- 开发构建默认运行不读写 ~/Library/Application Support/app.umuo.desktop（测试断言路径）

验证：自动：cargo test；升级后真机核验在 P0-31。

<a id="p0-15"></a>

#### P0-15 macOS 主链路：⌃⌃ → 读选区 → umuo-app 流式翻译 → 非激活浮窗

依赖：P0-07, P0-12, P0-13, P0-14 · agent 可独立完成：是 · 触发发版：否 · 规模：M

接起修饰键、读选区、Key、配置：触发后调 umuo-app 流水线，Rune 视图直接订阅 Rust 事件通道（不经 PanelStreamSink）渲染流式译文；浮窗定位到选区外框下方；按触发序号丢弃过期结果；关闭按钮关闭（Esc 在 P0-18）。译文写入历史，来源应用名正确。这是 §7 阶段 0 主链路的 macOS 版。若发现必须改 umuo-app 公共 API，先在 apps/desktop 内临时复制，不改 crates/*/src（那会触发发版，只能攒批随正常发版合入）。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/app.rs`；`apps/desktop/src/ui/panel.rs`

参照：crates/umuo-app/src（流水线与事件协议）；apps/macos/Sources/Umuo/Panel/PanelController.swift；apps/macos/Sources/Umuo/Panel/PanelSession.swift；docs/ARCHITECTURE.md §2.2

验收：

- 本地桩供应商 + Rune headless 的集成测试覆盖「事件 → 视图状态」映射与过期结果丢弃
- 走查清单补「主链路」一节

验证：自动：cargo test（本地桩隔离真实端点）；真机结论在 P0-17、P0-25、P0-36。

<a id="p0-16"></a>

#### P0-16 真机：判据 6 主线程外读 AX 且自家 key 面板显示时不崩溃（macOS 26）

依赖：P0-04, P0-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

撰写窗（key 面板）显示时，反复触发系统级 AX 焦点读取 50 次不崩溃；Safari、Notes、VS Code、终端能读到选区与外框；密码框拒绝读取；对 SIGSTOP 的目标触发时事件循环不卡死，按截止时间降级。不过即放弃（判据 6）。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §7 判据 6；docs/release/NATIVE-WALKTHROUGH.md §2

验收：

- 50 次触发无崩溃，日志显示读取在非主线程
- 四个应用逐项记结果，密码框与挂起目标各一条结论

验证：真机（维护者，macOS 26）。

<a id="p0-17"></a>

#### P0-17 真机：判据 4 VoiceOver 读浮窗正文（macOS 26）

依赖：P0-15 · agent 可独立完成：否 · 触发发版：否 · 规模：S

开 VoiceOver 触发主链路：VO 能读到原文与译文，复制、关闭、钉住按钮能聚焦、朗读可访问名称并可操作。顺带记录增强对比度与减少动态效果下的表现（记录项）。不过即放弃（判据 4）。macOS 14 由 P0-25 复跑。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §7 判据 4；docs/release/NATIVE-WALKTHROUGH.md §8

验收：

- VO+方向键遍历到译文并朗读内容（录屏）
- 每个按钮朗读出名称并可按 VO+空格操作

验证：真机（维护者，macOS 26）。

<a id="p0-18"></a>

#### P0-18 记录项实现：组合键 global_shortcut 与全局 Esc 注册 / 注销

依赖：P0-04, P0-06 · agent 可独立完成：是 · 触发发版：否 · 规模：M

用 `App::global_shortcut` 注册 ⌥⌘A 打开撰写窗：已保存的键位字符串先经 `umuo_core::hotkey` 的 `parse_hotkey` / `parse_combo` 解析再映射到 Rune 类型。全局 Esc 只在浮层可见时用运行时 `register_shortcut` 注册（开 `.allow_unmodified_shortcuts()`），隐藏时 `unregister_shortcut`。API 名以所钉 rev 为准。属记录项，失败只调整平台层做法。P0-23 的 release 身份包靠本任务注册 ⌥⌘A，P0-26 的冷启动测量依赖它。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/hotkeys.rs`

参照：crates/umuo-core/src/hotkey.rs；apps/macos/Sources/Umuo/Platform/GlobalHotkeys.swift；apps/macos/Sources/Umuo/Platform/HotkeyCombo.swift；apps/macos/Sources/Umuo/Platform/EscapeRouter.swift

验收：

- 单测覆盖 3 个以上现正式版真实键位字符串的映射
- 开关浮窗 20 次后注册 / 注销计数平衡（单测或日志断言）
- 走查清单补「组合键 / Esc」一节

验证：自动：cargo test；真机结论在 P0-36。

<a id="p0-19"></a>

#### P0-19 记录项实现：system_material 玻璃

依赖：P0-04, P0-11 · agent 可独立完成：是 · 触发发版：否 · 规模：S

给浮窗与撰写窗套 `El::system_material`（Glass、Popover），macOS 26 叠原生 NSGlassEffectView，旧系统回落系统材质；深浅色跟随系统。属记录项。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/ui/panel.rs`；`apps/desktop/src/ui/compose.rs`

参照：apps/macos/Sources/Umuo/Theme/；anomalyco/rune README（El::system_material）

验收：

- 编译通过；headless 快照在 P0-11 中更新
- 走查清单补「玻璃观感」一节（与现正式版同屏对比、增强对比度）

验证：自动：cargo test；真机结论在 P0-36。

<a id="p0-20"></a>

#### P0-20 记录项实现：macOS AX 原地写回一次

依赖：P0-12 · agent 可独立完成：是 · 触发发版：否 · 规模：M

按 AXWriteBack.swift 的守卫思路最小实现 WriteBack：用 write_target_token 核验控件身份，AX 写回选区，失败如实报错，不用 ⌘V 兜底；安全输入拒绝。只覆盖 TextEdit、Notes、Safari 文本框，完整守卫阶段 1 移植。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/macos/write_back.rs`

参照：apps/macos/Sources/Umuo/Platform/AXWriteBack.swift；apps/macos/Tests/UmuoTests/WriteBackTests.swift；docs/release/NATIVE-WALKTHROUGH.md §3

验收：

- token 不一致拒绝写回、安全输入拒绝写回有替身单测
- 走查清单补「AX 写回」一节

验证：自动：cargo test；真机结论在 P0-36。

<a id="p0-21"></a>

#### P0-21 TCC 探针：`--tcc-probe` 逐项触发四项权限

依赖：P0-07, P0-12 · agent 可独立完成：是 · 触发发版：否 · 规模：M

加 `--tcc-probe` 子命令，依次：AX 读焦点元素（辅助功能）、启动 CGEventTap（输入监控）、`CGPreflightScreenCaptureAccess` 只查后调系统 `screencapture -i`（屏幕录制）、录音 1 秒（麦克风，用 cpal 或 objc2 AVAudioEngine；若需 Swift 桥接按 §11 第 6 条建议允许），逐项输出成功 / 失败 / 未授权。打进 P0-23 的包内，供升级演练（P0-33）用实际功能验证 TCC，不看系统设置开关。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/probe.rs`；`apps/desktop/src/platform/macos/capture.rs`；`apps/desktop/src/platform/macos/audio.rs`

参照：apps/macos/Sources/Umuo/Platform/ScreenCapture.swift；apps/macos/Sources/Umuo/Voice/SystemVoiceRecorder.swift；docs/CROSS-PLATFORM.md §6 权限（TCC）

验收：

- 探针输出为机器可读（每项一行 JSON），未授权时不弹窗（只查不弹）
- CI 中以 fake 平台运行探针输出格式测试

验证：自动：cargo test；真机使用在 P0-33。

<a id="p0-22"></a>

#### P0-22 Sparkle.framework 获取脚本（不依赖 SwiftPM）

依赖：P0-01 · agent 可独立完成：是 · 触发发版：否 · 规模：S

在 `apps/desktop/scripts/fetch-sparkle.sh` 下载 Sparkle 2.10.0（与 apps/macos/Package.swift 的 exact 版本一致）官方发布包，校验 SHA-256 后解出 Sparkle.framework 与 `sign_update`，供 P0-23 打包与 P0-27 共存测试；避免从 apps/macos/.build 隐式取用而在干净 CI 失败。不改 scripts/sparkle-appcast.ts（发版触发路径）。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/scripts/fetch-sparkle.sh`

参照：apps/macos/Package.swift:15；docs/release/RELEASE.md（sign_update 来源）

验收：

- 干净的 macOS CI runner 上脚本成功并产出 framework
- SHA-256 不符时脚本失败
- 版本号与 Package.swift 一致（脚本内断言）

验证：自动：desktop.yml 的 macOS job。

<a id="p0-23"></a>

#### P0-23 兼容：组装 umuo.app（Bundle ID、可执行文件名、Info.plist、权利、签名指定要求自检）

依赖：P0-15, P0-18, P0-21, P0-22 · agent 可独立完成：是 · 触发发版：否 · 规模：M

新写 `apps/desktop/scripts/bundle-macos.sh`，只读复用 `apps/macos/packaging/` 的 Info.plist、umuo.entitlements、icon.icns、umuo-signing.pem（本阶段不搬动）。两种身份：`--identity dev`（本拆分新增，方案未写；Bundle ID 加 `.dev` 后缀，供在主力机上走查，不污染正式版的 TCC 与 Keychain）与 `--identity release`（`app.umuo.desktop`、包名 `umuo.app`、CFBundleExecutable `umuo`，供升级演练与性能；无参数启动即用真实配置目录并经 P0-18 的 `App::global_shortcut` 注册 ⌥⌘A，因为 Sparkle 重启与 LaunchAgent 拉起都不带参数，P0-26 的冷启动脚本也靠合成 ⌥⌘A 判定可响应）。版本号 X.Y.Z 可参数指定。保留 LSUIElement、CFBundleURLTypes(umuo)、NSMicrophoneUsageDescription 与九种语言 InfoPlist.strings、CFBundleLocalizations、LSMinimumSystemVersion；SUFeedURL / SUPublicEDKey 写法同 bundle.sh 200–201 行；hardened runtime、audio-input 权利；可选内嵌 Sparkle（保留 disable-library-validation；P0-27 接入后 release 身份默认打开，P0-26 测体积时必须打开，因为 §11 第 5 条建议长期内嵌 Sparkle）；与 release.yml 一致产出 `umuo.app.tar.gz`（Sparkle enclosure 格式）与 `umuo-v<版本>.dmg`（P0-26 量体积）。自检沿用 bundle.sh 287–291 行的断言，新增「`codesign -d -r-` 与给定参考包逐字相同」断言（无正式证书时标跳过，ad-hoc 签名跑完其余自检）。正式证书签名由维护者在 P0-24 完成。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/scripts/bundle-macos.sh`；`apps/desktop/packaging/README.md`

参照：apps/macos/scripts/bundle.sh:200-201,287-291；apps/macos/packaging/；docs/CROSS-PLATFORM.md §6 身份、Info.plist 与权利、§11 第 5 条

验收：

- CI 上 ad-hoc 模式组装并通过除指定要求外全部自检
- release 身份下 plutil 读出 CFBundleIdentifier=app.umuo.desktop、CFBundleExecutable=umuo、包名 umuo.app
- dev 身份 Bundle ID 不等于 app.umuo.desktop（断言）
- 产出 umuo.app.tar.gz 与 .dmg
- release 身份包无参数启动时日志显示真实配置目录，并显示 ⌥⌘A 已经 `App::global_shortcut` 注册成功；dev 身份两者都相反
- apps/macos/ 下无改动

验证：自动：desktop.yml 的 macOS job 跑 ad-hoc 组装与自检。

<a id="p0-24"></a>

#### P0-24 真机：正式自签名证书签名，指定要求与现正式包逐字相同

依赖：P0-23, PM1-10 · agent 可独立完成：否 · 触发发版：否 · 规模：S

维护者在本机（证书与私钥只在维护者 Keychain）用 `--identity release` 与正式 `umuo Self-Signed` 证书组装原型，执行 `codesign -d -r-` 与 /Applications/umuo.app 逐字比对。这是 TCC 与 Keychain 沿用的前提（§6）；不同即先修打包，不进入升级演练。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §6 权限（TCC）；docs/release/RELEASE.md 签名一节

验收：

- `diff <(codesign -d -r- 原型) <(codesign -d -r- /Applications/umuo.app)` 为空（附输出）
- codesign -dv 含 runtime 与 audio-input 权利

验证：真机（维护者本机）。

<a id="p0-25"></a>

#### P0-25 真机：判据 3 macOS 14 全量复跑（判据 1、2、4、5、6）

依赖：P0-03, P0-04, P0-05, P0-15, P0-23 · agent 可独立完成：否 · 触发发版：否 · 规模：M

在 macOS 14 设备上用 `--identity dev` 组装包复跑 P0-08、P0-09、P0-10、P0-16、P0-17 的全部场景（14 上没有 Liquid Glass，记录回落材质）。任一不过：按 §11 第 2 条（方案未给建议，按 PM1-11 确认的结果）把「抬高最低版本并同步 appcast minimumSystemVersion」或「回到方案 A」交维护者，结论写进 §6 最低系统版本。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §6 最低系统版本、§7 判据 3、§11 第 2 条

验收：

- macOS 14.x 走查表每项标「通过 / 不通过」并附截图或录屏
- 明确写出判据 3 结论

验证：真机（维护者，macOS 14）。

<a id="p0-26"></a>

#### P0-26 真机：判据 7 release 包性能对比基线

依赖：P0-23, P0-27, PM1-05, PM1-11 · agent 可独立完成：否 · 触发发版：否 · 规模：S

按走查手册「性能测量」（PM1-04 写入的方法与采样次数，冷启动为 5 次取中位数，不另定次数）测 release 身份原型包四项：空闲 `phys_footprint`、空闲 CPU、.dmg 体积、冷启动到可响应快捷键（PM1-04 脚本合成 ⌥⌘A 等撰写窗出现，⌥⌘A 由 P0-18 注册、P0-23 在 release 身份包无参数启动时打开），与 PM1-05 基线并列。测量用的包必须内嵌 Sparkle.framework（P0-27 接入；§11 第 5 条建议长期内嵌 Sparkle，不带它的体积与内存没有意义）。阈值用 PM1-11 按 §11 第 3 条定下的数字，.dmg ≤ 30 MB 已定。任一超阈值即放弃（判据 7）；PM1-11 数字未定时只交数据、不判定。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/release/NATIVE-WALKTHROUGH.md 性能测量；docs/CROSS-PLATFORM.md §7 判据 7、§11 第 3 条、§11 第 5 条

验收：

- 四项按 PM1-04 写定的次数（冷启动 5 次）取中位数，与 PM1-05 基线并列成表，采样次数与基线一致
- 记录所测包内含 Contents/Frameworks/Sparkle.framework（ls 输出）且日志显示 ⌥⌘A 已注册
- 逐项对照 PM1-11 的阈值标通过 / 不通过；.dmg ≤ 30 MB

验证：真机（维护者，release 包）。

<a id="p0-27"></a>

#### P0-27 记录项实现：内嵌 Sparkle 与 Rune / winit 事件循环共存

依赖：P0-22, P0-23 · agent 可独立完成：是 · 触发发版：否 · 规模：M

用 objc2 创建 `SPUStandardUpdaterController`，托盘加「检查更新」；按 Sparkle 官方顺序由内向外签名，并让 bundle-macos.sh 的 release 身份默认内嵌 Sparkle.framework（P0-26 量体积与内存时用这个包）。验证与 Rune 事件循环共存（不卡死、不抢主线程与菜单）。按 §11 第 5 条建议保留 Sparkle；不通过只记录（失败分支方案未给建议）并把自研更新器（§4 最低清单）作后备写进结论，是否走后备或回到 A 由维护者在 P0-48 决定，本身不触发放弃。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/macos/updater.rs`；`apps/desktop/scripts/bundle-macos.sh`

参照：apps/macos/Sources/Umuo/App/AppUpdater.swift；apps/macos/Tests/UmuoTests/AppUpdaterTests.swift；docs/CROSS-PLATFORM.md §4 自动更新、§11 第 5 条

验收：

- `codesign --verify --deep --strict` 在 ad-hoc 包上通过
- release 身份默认组装的包含 Contents/Frameworks/Sparkle.framework（自检断言）
- SUFeedURL 指向测试 feed 时可构造 updater（日志）
- 走查清单补「Sparkle 共存」一节

验证：自动：desktop.yml 的 macOS job 组装；真机结论在 P0-36。

<a id="p0-28"></a>

#### P0-28 记录项实现：自装 kAEGetURL 处理器与 PopClip 来源核验

依赖：P0-15, P0-23 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 Rune 事件循环启动前用 objc2 装 `kAEGetURL` 处理器，取 `keySenderAuditTokenAttr` 并按 ExternalURL.swift 规则核验 PopClip 代码签名要求；冷启动若被 AppKit 覆盖，再在 willFinishLaunching 重装一次（不能只在那里装）。不用 `App::on_open_url`。只认 `translate`，核验通过进浮窗，其余记日志忽略；未核验来源不读 Key。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/macos/deep_link.rs`

参照：apps/macos/Sources/Umuo/App/ExternalURL.swift；apps/macos/Tests/UmuoTests/ExternalURLTests.swift；scripts/popclip/

验收：

- URL 解析与来源判定为纯函数并移植 ExternalURLTests 的核心用例
- `grep -r on_open_url apps/desktop/src` 为空
- 走查清单补「深链接冷 / 热启动」一节

验证：自动：cargo test；真机结论在 P0-36。

<a id="p0-29"></a>

#### P0-29 升级演练准备：测试 feed、appcast 生成与演练步骤

依赖：P0-23 · agent 可独立完成：是 · 触发发版：否 · 规模：M

写 `apps/desktop/scripts/drill-appcast.ts`（只读 import scripts/sparkle-appcast.ts 的 `createAppcast`，不改它，它在发版触发路径内；其 enclosure 前缀写死为正式仓库 releases，故生成后把 enclosure URL 换成测试位置，签名针对包内容不受影响）与 `apps/desktop/docs/drill-upgrade.md`：独立测试 feed（测试仓库或独立 release，绝不用 releases/latest 与官网 /download/macos/appcast.xml）；EdDSA 签名命令由维护者执行，私钥不进仓库、日志或命令行参数；`defaults write app.umuo.desktop SUFeedURL <测试 feed>` 的设置与收尾（删键、重装正式版）；P0-31 至 P0-34 的核验步骤与前后对比命令（jq、sqlite3 count、pgrep、探针）。演练在测试账户或备用机做，覆盖 SUFeedURL 生效与否以 PM1-06 结论为准。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/scripts/drill-appcast.ts`；`apps/desktop/docs/drill-upgrade.md`

参照：scripts/sparkle-appcast.ts；docs/release/RELEASE.md；docs/CROSS-PLATFORM.md §6 Sparkle、§7 判据 8

验收：

- 用测试密钥生成的 appcast 经 createAppcast 自带的公钥验签通过，enclosure 指向测试位置（测试）
- 文档里 feed 地址不等于两个正式 feed（脚本断言）
- scripts/ 与 package.json 无改动

验证：自动：bun test（apps/desktop 内）。

<a id="p0-30"></a>

#### P0-30 真机：判据 8 升级演练（安装段）SwiftUI 现正式版 → Rune 原型

依赖：P0-24, P0-29, PM1-06, PM1-10 · agent 可独立完成：否 · 触发发版：否 · 规模：M

维护者在测试账户或备用机按 drill-upgrade.md：发布 P0-24 正式签名、版本号更高的原型包与 EdDSA 签名的测试 appcast，设 SUFeedURL 覆盖，由现正式版 Sparkle 检查并安装，记录验签、替换、重启。对照 PM1-06 的 SwiftUI N → N+1 记录。演练结束删 SUFeedURL、重装正式版。P0-31 至 P0-34 在同一台机、同一次演练中紧接执行。不过即放弃（判据 8）。

改动：`测试仓库 / 测试 release（仓库外）`；`apps/desktop/docs/stage0-results.md`

参照：apps/desktop/docs/drill-upgrade.md；docs/CROSS-PLATFORM.md §7 判据 8

验收：

- Sparkle 发现新版本、验签通过、/Applications/umuo.app 被替换并重启（Sparkle 日志或截图）
- 记录实际测试 feed 地址
- 收尾后 `defaults read app.umuo.desktop SUFeedURL` 报不存在，正式版已重装

验证：真机（维护者，测试账户或备用机）。

<a id="p0-31"></a>

#### P0-31 兼容（演练）：升级后 settings.json 与 history.db

依赖：P0-30 · agent 可独立完成：否 · 触发发版：否 · 规模：S

与 P0-30 同机同次：升级前后各跑一次 jq（未知字段）与 sqlite3（各表行数、schema 版本）对比；release 身份原型被 Sparkle 无参数重启后即用真实配置目录（P0-23 定），读到同一份设置与历史。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §6 目录、数据

验收：

- 未知字段、历史条数、schema 版本前后一致
- 原型界面能显示已配置供应商与目标语言

验证：真机（维护者，同 P0-30）。

<a id="p0-32"></a>

#### P0-32 兼容（演练）：升级后 Keychain 旧条目读取

依赖：P0-30 · agent 可独立完成：否 · 触发发版：否 · 规模：S

与 P0-30 同机同次：两个以上供应商的 Key，升级后先静默读（应「读不出」而非「未配置」），经一次 Keychain 授权后逐个能读出。自签名期间每版本需重新授权一次属预期。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §6 Keychain；apps/macos/Sources/Umuo/App/KeychainReauth.swift

验收：

- 每个供应商记录「授权前 / 授权后」实际行为
- Host::api_key 全程不弹框不阻塞（日志）

验证：真机（维护者，同 P0-30）。

<a id="p0-33"></a>

#### P0-33 兼容（演练）：升级后四项 TCC 权限

依赖：P0-30, P0-21 · agent 可独立完成：否 · 触发发版：否 · 规模：S

与 P0-30 同机同次：用包内 `--tcc-probe` 与实际功能（⌃⌃ 划词、AX 读选区、screencapture -i、录音）验证辅助功能、输入监控、屏幕录制、麦克风，不看系统设置开关。结论（沿用 / 需重新授权）由 P0-47 写回 §6 权限一节，并给出 `tccutil reset` 恢复步骤。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §6 权限（TCC）；docs/release/NATIVE-WALKTHROUGH.md A1b

验收：

- 四项各给「沿用 / 需重新授权」结论并附探针输出
- 失效时记录 TCC csreq 与新包签名对比

验证：真机（维护者，同 P0-30）。

<a id="p0-34"></a>

#### P0-34 兼容（演练）：升级后 LaunchAgent 开机自启

依赖：P0-30 · agent 可独立完成：否 · 触发发版：否 · 规模：S

与 P0-30 同机同次：升级前在正式版打开自启；升级后 `~/Library/LaunchAgents/app.umuo.desktop.plist` 内容与 Label 不变、仍指向 /Applications/umuo.app/Contents/MacOS/umuo；注销再登录后只启动一个实例。原型不实现自启开关，只验证旧 plist 能拉起新包。

改动：`apps/desktop/docs/stage0-results.md`

参照：apps/macos/Sources/Umuo/Platform/Autostart.swift；docs/CROSS-PLATFORM.md §6 开机自启

验收：

- 升级前后 plist diff 为空
- 登录后 `pgrep -x umuo` 只有一个进程

验证：真机（维护者，同 P0-30）。

<a id="p0-35"></a>

#### P0-35 记录项：一次 Rune rev 升级演练并记录耗时

依赖：P0-11, P0-04, P0-05 · agent 可独立完成：是 · 触发发版：否 · 规模：S

把 P0-01 所钉 rev 升到 Rune dev 上较新的 rev：更新补丁清单、跑 check_rune_pins.py、跑 P0-11 快照比较差异、修编译错误。记录起止 rev、耗时、补丁清单变化、编译错误数、快照差异。真机复测判据 1、2 并入 P0-36。演练后可回退原 rev。作为 §3「每次升级 rev 是独立 PR」与 §11 第 3 条「连续 N 周无法升级」的成本依据。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/Cargo.toml`；`apps/desktop/Cargo.lock`；`apps/desktop/RUNE-PINS.md`

参照：docs/CROSS-PLATFORM.md §3 Rune 版本、§9 风险第 1 行

验收：

- 演练记录含上述六项数据
- 新 rev 上 check_rune_pins.py 通过或写明原因

验证：自动：desktop.yml。

<a id="p0-36"></a>

#### P0-36 真机：macOS 记录项走查（macOS 26，dev 身份包）

依赖：P0-02, P0-13, P0-15, P0-18, P0-19, P0-20, P0-27, P0-28, P0-29, P0-35 · agent 可独立完成：否 · 触发发版：否 · 规模：M

按走查清单逐项记结果：Rune 托盘（深浅色、菜单）；⌥⌘A 组合键与已存键位；Esc 注销后 Safari / Finder 正常收到 Esc；system_material 与现正式版同屏对比；Sparkle「检查更新」窗口与浮窗、快捷键共存（feed 用 P0-29 的测试 feed）；PopClip 冷 / 热启动深链接翻译（dev 身份包与正式版都声明 umuo://，测试前退出并移走正式版，或改在演练机上做）、终端 `open 'umuo://translate?text=x'` 被忽略；TextEdit / Notes / Safari 的 AX 写回与撤销；现正式版存的旧 Keychain 条目读取；新 rev（P0-35）上复测判据 1、2。记录项不过只调整平台层做法，不触发放弃。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §7 阶段 0 记录项；docs/release/NATIVE-WALKTHROUGH.md §1–§4

验收：

- 每个记录项有「通过 / 不通过 / 调整方案」与证据
- 不通过项写出平台层替代做法

验证：真机（维护者，macOS 26）。

<a id="p0-37"></a>

#### P0-37 Windows 外壳：托盘与可交互覆盖层（含编辑态）

依赖：P0-02, P0-06 · agent 可独立完成：是 · 触发发版：否 · 规模：M

与 macOS 共用 P0-02 的视图代码，Windows 上用 Rune 托盘与 `App::overlay`：默认 `KeyPolicy::None`（按钮可点、不激活、不改前台）；OCR 原文编辑需键盘时用 `KeyPolicy::OnDemand`，不能运行时切换就为编辑态另建覆盖层，退出后把前台还给原应用；自家覆盖层设 `WDA_EXCLUDEFROMCAPTURE`。API 名以所钉 rev 为准。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/windows/mod.rs`；`apps/desktop/src/platform/windows/overlay.rs`；`apps/desktop/src/ui/panel.rs（cfg 最小化，入口由 Capabilities 驱动）`

参照：anomalyco/hex src/windows/rune.rs、src/rune_hud.rs；docs/CROSS-PLATFORM.md §4 非激活浮窗

验收：

- Windows CI 编译通过
- 视图层没有新增 `cfg(target_os)` 分支（grep 断言，平台差异走 Capabilities）
- 走查清单补「Windows 覆盖层三项」一节

验证：自动：desktop.yml 的 Windows job；真机结论在 P0-44。

<a id="p0-38"></a>

#### P0-38 Windows 修饰键手势与组合键：低级键盘钩子

依赖：P0-37 · agent 可独立完成：是 · 触发发版：否 · 规模：L

实现与 macOS 相同的 ModifierHotkeys / Hotkeys trait：组合键用 `App::global_shortcut`（RegisterHotKey）；修饰键手势自建 `WH_KEYBOARD_LL`，钩子在专用线程消息循环，回调只记状态不做 I/O，前台切换与定时器重装（看门狗），单按 / 连按 Alt、Win 吞松开事件并排除 AltGr，按住说话加超时兜底；不用 Rune 的 `global_double_press`。内置钩子回调耗时采样。默认键位按 §11 第 11 条建议起点临时取「连按 Ctrl、Ctrl+Alt 组合」，结论注明非最终。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/windows/hotkeys.rs`；`apps/desktop/src/platform/windows/ll_hook.rs`

参照：anomalyco/hex src/windows/input/（rearm.rs、watchdog.rs）；docs/CROSS-PLATFORM.md §4 按住 / 连按修饰键、§11 第 11 条

验收：

- 连按 / 按住 / AltGr 排除判定为纯函数，单测在 Linux fake 上也能跑
- 看门狗重装逻辑有可注入时钟的单测
- 回调耗时采样输出 p50 / p99 到日志

验证：自动：cargo test；真机延迟与吞键在 P0-44。

<a id="p0-39"></a>

#### P0-39 Windows 读选区：UIA TextPattern、超时、IsPassword 与前台应用名

依赖：P0-06 · agent 可独立完成：是 · 触发发版：否 · 规模：M

实现与 macOS 相同的 Selection、SelectionBounds、SecureInput、FrontmostApp：UIA 调用放专用 MTA 线程，设 `IUIAutomation2` 连接与事务超时并加截止时间；读空（Chromium / Electron 首次请求才建无障碍树）或超时返回降级信号；`IsPassword` 拒绝；前台应用名取 exe 的 FileDescription，取不到用 exe 名；外框用 TextRange。内置覆盖率矩阵记录模式（目标、是否读到、耗时）。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/windows/uia.rs`；`apps/desktop/src/platform/windows/frontmost.rs`

参照：anomalyco/hex src/accessibility/uia.rs；docs/CROSS-PLATFORM.md §4 读选区

验收：

- 超时与读空降级用替身单测覆盖
- 矩阵记录输出为 CSV / JSON

验证：自动：cargo test；真机矩阵在 P0-44。

<a id="p0-40"></a>

#### P0-40 Windows Ctrl+C 降级、凭据只读与主链路接线

依赖：P0-38, P0-39 · agent 可独立完成：是 · 触发发版：否 · 规模：M

UIA 降级时发键前等修饰键松开（最多 2 秒），SendInput Ctrl+C，按 `GetClipboardSequenceNumber` 判断，`LLKHF_INJECTED` 排除自己的合成键，读后还原剪贴板（原型最小守卫）。Credentials 用 `rune::credentials` 只读，目标名 `app.umuo.desktop/<供应商 id>`。接 umuo-app 流式翻译，跑通 Windows 主链路：选中 → 连按 Ctrl → 覆盖层流式译文，原应用保持前台。配置目录按 §6 用 `%APPDATA%\umuo`（apps/desktop 内实现，不改 umuo-app）。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/windows/clipboard.rs`；`apps/desktop/src/platform/windows/credentials.rs`；`apps/desktop/src/app.rs`

参照：anomalyco/hex src/keyboard.rs、src/windows/paste.rs；apps/macos/Sources/Umuo/Platform/ClipboardCopyGuard.swift；docs/CROSS-PLATFORM.md §4 降级取词、API Key、§6 目录

验收：

- 本地桩供应商集成测试在 desktop.yml 的 Windows job 通过
- 剪贴板序列号判定与修饰键等待有单测
- 主链路与 macOS 走同一 Host 实现（代码审查）

验证：自动：desktop.yml 的 Windows job；真机在 P0-44。

<a id="p0-41"></a>

#### P0-41 Windows 选区写回试验：SendInput Unicode 键入 vs 受控粘贴

依赖：P0-40 · agent 可独立完成：是 · 触发发版：否 · 规模：M

实现两条写回路线供真机比较：SendInput 逐字 Unicode 键入；写剪贴板（排除历史与云同步）后 Ctrl+V，1 秒后按序列号未变才还原。控件身份用 RuntimeId / `CompareElements` 核验；支持时试 `ValuePattern.SetValue` 整框替换。首版是否只做浮窗「替换原文」依 §11 第 10 条，本任务只出数据。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/windows/write_back.rs`

参照：apps/macos/Sources/Umuo/Platform/ControlledPaste.swift；anomalyco/hex src/windows/paste.rs；docs/CROSS-PLATFORM.md §4 原地写回、§11 第 10 条

验收：

- 身份不一致拒绝写回有替身单测
- 两条路线可由参数切换

验证：自动：cargo test；真机结果表在 P0-44。

<a id="p0-42"></a>

#### P0-42 Windows.Media.Ocr 与 Vision 对比工具及中日英样张

依赖：P0-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 `apps/desktop/tools/ocr_compare/` 写比较工具：Windows 端调 Windows.Media.Ocr（每引擎一种语言，手动选），macOS 端调 Vision（objc2 或小 Swift 脚本，按 §11 第 6 条建议允许），对人工标注算字符准确率。准备 6 张以上中、日、英样张（截图、小字、混排）。不改 scripts/。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/tools/ocr_compare/`；`apps/desktop/tests/fixtures/ocr/`

参照：apps/macos/Sources/Umuo/Platform/OCR.swift；docs/CROSS-PLATFORM.md §4 OCR

验收：

- 字符准确率计算有单测
- desktop.yml 的 Windows 与 macOS job 均能编译该工具

验证：自动：cargo test；真机对比在 P0-44。

<a id="p0-43"></a>

#### P0-43 Windows 限时验证：transcribe.cpp 在 Windows CI 从源码编译

依赖：P0-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 PM1-02 建的独立 `.github/workflows/desktop.yml` 的 Windows job 里加 feature 门控构建（不改 ci.yml：release.yml 以 workflow_call 调 ci.yml 当发版门禁，原型检查不得进入）：`transcribe-cpp = "=0.4.1"`，开 vulkan feature，`GGML_NATIVE=OFF`，最小冒烟（初始化，无 Vulkan 回落 CPU）。不跟 Hex 的 fork 补丁，不处理 macOS 的 xcframework。失败按 §7「Windows 限时验证失败不触发回到 A」处理，只重估 Windows 范围；是否进一步视为收益不成立按 §11 第 7 条（按 PM1-11 确认的结果）。本任务只改 apps/desktop/ 与 desktop.yml（都不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/Cargo.toml（可选 feature voice）`；`apps/desktop/src/voice_probe.rs`；`.github/workflows/desktop.yml（Windows job 加 voice feature 构建步骤）`

参照：anomalyco/hex Cargo.toml（transcribe-cpp vulkan）；docs/CROSS-PLATFORM.md §4 本地转写；.github/workflows/release.yml（workflow_call ci.yml）

验收：

- desktop.yml 的 Windows x64 job `cargo build --features voice` 成功并记构建耗时
- 构建日志可见 GGML_NATIVE=OFF
- 冒烟在无 Vulkan runner 回落 CPU 正常退出
- 默认构建不受影响
- ci.yml 与 release.yml 无改动

验证：自动：desktop.yml 的 Windows job。

<a id="p0-44"></a>

#### P0-44 真机：Windows 限时验证走查

依赖：P0-37, P0-38, P0-40, P0-41, P0-42, PM1-10 · agent 可独立完成：否 · 触发发版：否 · 规模：M

在 PM1-10 的 Windows 设备上逐项：(1) 选区读取覆盖率矩阵（Edge、Chrome、VS Code、Word、记事本、Windows Terminal；TextPattern / 降级 / 耗时；挂起进程时超时降级）；(2) 一次选区写回，两条路线 × 记事本、Word、Edge 结果表（成败、长文本耗时、撤销栈、身份核验）；(3) Windows.Media.Ocr 中日英样张对比 Vision，记缺语言组件时的提示；(4) 覆盖层三项：点复制后原应用仍前台、Esc 能关闭、编辑框能用微软拼音；(5) 低级钩子按键延迟 p99 与打字主观对比、吞键与 AltGr。transcribe.cpp 一项由 P0-43 的 CI 给出。任一失败按 §7 只重估 Windows 范围、不自动回到 A；是否视为方案 B 收益不成立按 §11 第 7 条（PM1-11 确认的结果）由 P0-48 决定。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §7 Windows 限时验证、§11 第 7 条

验收：

- 五项各有表格或录屏证据
- 每项给「达标 / 不达标 / 收窄建议」

验证：真机（维护者，Windows）。

<a id="p0-45"></a>

#### P0-45 真机：Windows 原型性能与签名现状记录

依赖：P0-40, PM1-10 · agent 可独立完成：否 · 触发发版：否 · 规模：S

测 release 构建空闲内存（Private Working Set）、空闲 CPU、安装体积、冷启动，采样次数与 PM1-04 同口径（5 次取中位数）；记录未签名 exe 在 Smart App Control 开 / 关与 SmartScreen 下的表现，Defender 对低级钩子 + SendInput 是否报警，为阶段 3 前 §11 第 9 条签名决定提供材料。记录项，不触发放弃。

改动：`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §9 Windows 代码签名、§11 第 9 条

验收：

- 四项性能按 PM1-04 口径取中位数
- SAC 开 / 关启动结果截图
- Defender 扫描结果

验证：真机（维护者，Windows）。

<a id="p0-46"></a>

#### P0-46 platform trait 复核：macOS 与 Windows 两个实现对照

依赖：P0-15, P0-20, P0-40, P0-41 · agent 可独立完成：是 · 触发发版：否 · 规模：M

以 macOS（P0-15、P0-20）与 Windows（P0-40、P0-41）两个实现检验 P0-06 的 trait：列出每个 trait 方法两端实现位置、只在一端有实现的原因、需要调整的签名（如截止时间参数、降级信号、身份 token 形态），并在 apps/desktop 内完成调整，fake 与两端实现同步改。作为阶段 1 平台层的起点。本任务只改 apps/desktop/（不在 release.yml 触发路径内），release_trigger=false。

改动：`apps/desktop/src/platform/mod.rs`；`apps/desktop/src/platform/macos/`；`apps/desktop/src/platform/windows/`；`apps/desktop/docs/trait-review.md`

参照：docs/CROSS-PLATFORM.md §3 platform/mod.rs、§7 阶段 0 第一段

验收：

- trait-review.md 覆盖每个 trait 方法
- 调整后 desktop.yml 三端 job 通过

验证：自动：desktop.yml（Linux fake、macOS、Windows）。

<a id="p0-47"></a>

#### P0-47 阶段 0 结论汇总与方案回写

依赖：P0-03, P0-08, P0-09, P0-10, P0-16, P0-17, P0-24, P0-25, P0-26, P0-31, P0-32, P0-33, P0-34, P0-36, P0-43, P0-44, P0-45, P0-46 · agent 可独立完成：是 · 触发发版：否 · 规模：M

汇总 stage0-results.md：8 条放弃判据逐条结论与证据（判据 1：P0-08/P0-25；2：P0-09/P0-25；3：P0-03/P0-25；4：P0-17/P0-25；5：P0-10/P0-25；6：P0-16/P0-25；7：P0-26；8：P0-24、P0-30 至 P0-34）；9 个记录项结果（P0-35、P0-36）；Windows 限时验证 6 项（P0-43、P0-44）与 P0-45 记录；trait 复核（P0-46）。回写 docs/CROSS-PLATFORM.md：§6 权限（TCC 结论、指定要求断言）、§6 最低系统版本、§4 各 Windows 行与 Sparkle 共存结论、§7 阶段 0 结论小节。只改 docs/ 与 apps/desktop/docs/（`**.md` 被 release.yml 排除），release_trigger=false。

改动：`docs/CROSS-PLATFORM.md（§4、§6、§7）`；`apps/desktop/docs/stage0-results.md`

参照：docs/CROSS-PLATFORM.md §6、§7

验收：

- 8 条判据每条有结论与证据链接
- §6 TCC 一段的「由阶段 0 覆盖安装演练得出」已替换为实测结论
- PR 只改 .md 文件，合并后 Release 工作流未触发

验证：文档评审（维护者）；desktop.yml 保持绿色。

<a id="p0-48"></a>

#### P0-48 阶段 0 出口 / 止损判断（go / no-go）

依赖：P0-47 · agent 可独立完成：否 · 触发发版：否 · 规模：S

维护者依据 P0-47 做决定：任一放弃判据（1–8）不过 → 回到方案 A（apps/desktop 保留为归档或删除，crates 未改，无损）；判据 3 不过按 §11 第 2 条在「抬高最低版本」与「回到 A」间选择；判据 7 按 PM1-11 定的阈值；Sparkle 共存不过按 §11 第 5 条决定自研或回到 A；其他记录项不过 → 调整平台层做法继续；Windows 限时验证不过 → 按 §7 不自动回到 A，默认收窄 Windows 范围，但维护者可按 §11 第 7 条判定方案 B 收益不成立而回到 A。go 时同时确认：阶段 1 前置（全量走查基线 PM1-09、走查手册改写）、§11 第 8 条纯规则下沉做法。阶段 1 的根任务必须依赖本任务。

改动：`docs/CROSS-PLATFORM.md §7 阶段 0 结论小节（记录决定）`

参照：docs/CROSS-PLATFORM.md §7、§11

验收：

- 决定（go / 回到 A / go 但收窄 Windows / go 但抬高最低版本）写入方案并注明日期
- 列出进入阶段 1 时带入的平台层调整与已知限制

验证：维护者评审。

<a id="p1"></a>

## 阶段 1 macOS 对齐

阶段 1 macOS 对齐：在阶段 0 go（P0-48）之后，在独立 workspace apps/desktop/ 里做出与现 SwiftUI 版功能等价的 Rune 版 macOS 客户端，这一阶段不发布。开工时先记下 §9 的冻结约定：SwiftUI 版从阶段 1 起只修缺陷、不加功能（P1-01）。再按 §11 第 8 条建议，把纯规则连同测试下沉到 umuo-app，SwiftUI 版不改调。这批改动命中发版触发路径，要和 PM1-08（根 package.json 接入 verify:desktop）攒成一批，随正常发版合入。然后在 P0 原型基础上，把 platform/macos 的每项能力补成正式实现，并实现 Rune 界面。三个浮层做完后过第二止损点（VoiceOver 走查与 Rune 本地补丁数），通过后才做设置、历史、引导和快捷面板。阶段出口（P1-62）要满足 §7 阶段 1 的全部退出条件：
- PRD-CONFORMANCE 各项都有 Rune 证据。R1 记组装包与测试 feed 上的证据，R2 由阶段 2 的 P2-21 补证；
- 测试对照表结案；
- 走查与 PM1-09 基线逐项对比，退步项经维护者确认；
- 九语言切换与读屏通过；
- 多供应商 Key 升级通过；
- PopClip 冷启动能翻译，终端 open 被忽略。

**出口条件**

- PRD-CONFORMANCE 中 T1–T6、O1–O3、V1–V7、B1–B7 每条都有 Rune 版实现证据，指向具体 Rust 文件与测试。R1 记组装包与测试 feed 上的证据（P1-23、P1-24、P1-57），R2（正式密钥、GitHub Releases 分发、N → N+1）注明「阶段 2 P2-21 补证」。C5–C7、R3、R5 注明不适用，R4 指向 P1-60 的性能复测（P1-61）
- apps/macos/Tests/UmuoTests 下 24 个测试文件和 FakePasteboard 替身都按 suite 标注了去处：已移植、由某个 Rust 测试覆盖，或因系统控件消失作废；用例数相对 514 的变化写明原因（P1-01、P1-61）
- SwiftUI 版从阶段 1 起只修缺陷的约定已写进 AGENTS.md 与 CROSS-PLATFORM.md，阶段内每次 SwiftUI 缺陷修复都检查过已下沉规则是否要同步（P1-01、P1-61）
- 按改写后的走查手册全量走查 Rune 组装包（macOS 26 全量，macOS 14 复跑），与 PM1-09 基线逐项对比，退步项逐条列出并经维护者确认接受（P1-60、P1-62）
- 九种界面语言运行时切换、系统语言回落英文、读屏播报用当前语言，都在真机通过（P1-59）
- 用现正式版存两个以上供应商的 Key，覆盖安装后逐个读取、改写、删除其一，其余不受影响；四项 TCC、LaunchAgent、settings.json 与 history.db 同时验证通过（P1-57）
- PopClip 冷启动发来的链接能翻译，终端执行 open 'umuo://translate?text=x' 被忽略且不读 Key（P1-58）
- 第二止损点（P1-47）通过：VoiceOver 走查通过，本地 Rune 补丁数不超过 PM1-11 定下的 §11 第 3 条数字
- release 包四项性能对比 PM1-05 基线，不超过 PM1-11 定下的阈值（P1-60）
- apps/desktop 的 cargo test、无窗口快照与包内 --selftest 已接入本机 verify 与 apps/desktop CI，并保持绿色。根 package.json 的 verify:desktop 已随 PM1-08 与 P1-06 至 P1-16 那一批合入 main（P1-56）

| 编号 | 任务 | 依赖 | agent | 发版 | 规模 |
| --- | --- | --- | --- | --- | --- |
| [P1-01](#p1-01) | 阶段 1 开工：确认 §11 第 8 条、记下 SwiftUI 冻结约定、建 Swift 测试迁移对照表 | P0-48 | 是 | 否 | S |
| [P1-02](#p1-02) | 改写真机走查手册中依赖系统控件的条目为 Rune 版期望 | P0-48, PM1-09 | 是 | 否 | M |
| [P1-03](#p1-03) | 界面语言：核实 rune-i18n，转换 xcstrings，运行时切换与九语言测试 | P0-48 | 是 | 否 | M |
| [P1-04](#p1-04) | 应用外壳：启动顺序、Host 全量接线、单实例与启动参数 | P0-48 | 是 | 否 | M |
| [P1-05](#p1-05) | Capabilities 入口显隐的元素树测试基建 | P0-48 | 是 | 否 | S |
| [P1-06](#p1-06) | 规则下沉：撰写调度（ComposeQueue / ComposeRules / ComposeSession 决策） | P1-01 | 是 | 是 | M |
| [P1-07](#p1-07) | 规则下沉：浮窗几何、触发先后、OCR 触发与语音胶囊（PanelRules） | P1-01 | 是 | 是 | M |
| [P1-08](#p1-08) | 规则下沉：快捷键冲突、录键格式与按平台默认键位 | P1-01 | 是 | 是 | M |
| [P1-09](#p1-09) | 规则下沉：Esc 认领规则（Claims） | P1-01 | 是 | 是 | S |
| [P1-10](#p1-10) | 规则下沉：朗读规则（SpeechRules）按平台分表 | P1-01 | 是 | 是 | S |
| [P1-11](#p1-11) | 规则下沉：设置输入规则与「改了就存」队列 | P1-01 | 是 | 是 | M |
| [P1-12](#p1-12) | 规则下沉：语音交付决策（VoiceDeliveryRules） | P1-01 | 是 | 是 | M |
| [P1-13](#p1-13) | 规则下沉：剪贴板借用与受控粘贴规则、剪贴板 trait 与替身 | P1-01 | 是 | 是 | M |
| [P1-14](#p1-14) | 规则下沉：语音模型下载、校验、续传与资源管理 | P1-01 | 是 | 是 | L |
| [P1-15](#p1-15) | 兼容：配置目录解析移入 umuo-app 并按平台分支 | P1-01 | 是 | 是 | S |
| [P1-16](#p1-16) | 兼容：LaunchAgent 开机自启（自写，不用 rune::login_item） | P1-01, P1-04 | 是 | 是 | M |
| [P1-17](#p1-17) | 兼容：Keychain 完整读写（在 P0-13 只读之上） | P1-04, P1-11 | 是 | 否 | L |
| [P1-18](#p1-18) | 兼容：升级后 Keychain 重新授权提示 | P1-17 | 是 | 否 | S |
| [P1-19](#p1-19) | 兼容：settings.json 与 history.db 旧数据回归 | P1-04, P1-15 | 是 | 否 | S |
| [P1-20](#p1-20) | 兼容：已存快捷键字符串到 Rune / CGEventTap 的映射表 | P1-08 | 是 | 否 | S |
| [P1-21](#p1-21) | 兼容：四项 TCC 权限检测、请求、引导与补启动 | P1-04 | 是 | 否 | M |
| [P1-22](#p1-22) | 兼容：umuo:// 深链接完整规则（在 P0-28 之上） | P1-04, P1-09 | 是 | 否 | M |
| [P1-23](#p1-23) | 兼容：组装包与现正式包 Info.plist 逐键差分、随包许可声明 | P1-03 | 是 | 否 | S |
| [P1-24](#p1-24) | 兼容：Sparkle 更新器正式接入（在 P0-27 之上） | P1-04, P1-23 | 是 | 否 | M |
| [P1-25](#p1-25) | 平台：AX 读选区完整化（黑名单、安全输入、前台应用名） | P1-04 | 是 | 否 | M |
| [P1-26](#p1-26) | 平台：⌘C 降级取词 | P1-13, P1-25 | 是 | 否 | M |
| [P1-27](#p1-27) | 平台：选区外框完整化 | P1-07, P1-25 | 是 | 否 | S |
| [P1-28](#p1-28) | 平台：原地写回与守卫（在 P0-20 之上） | P1-25 | 是 | 否 | M |
| [P1-29](#p1-29) | 平台：受控粘贴（撰写窗粘回） | P1-26 | 是 | 否 | S |
| [P1-30](#p1-30) | 平台：组合键快捷键、全局 Esc 与开发构建四条规则 | P1-04, P1-09, P1-20 | 是 | 否 | M |
| [P1-31](#p1-31) | 平台：修饰键手势完整化（在 P0-07 之上） | P1-20, P1-21 | 是 | 否 | M |
| [P1-32](#p1-32) | 平台：浮窗自动收起（切应用 / 点击外部） | P1-04 | 是 | 否 | S |
| [P1-33](#p1-33) | 平台：截图框选与 OCR | P1-21, P1-30 | 是 | 否 | M |
| [P1-34](#p1-34) | 平台：朗读 | P1-10 | 是 | 否 | S |
| [P1-35](#p1-35) | 平台：录音与电平 | P1-14, P1-21 | 是 | 否 | M |
| [P1-36](#p1-36) | 兼容：麦克风设备选择 voiceInputDevice 迁移 | P1-35 | 是 | 否 | S |
| [P1-37](#p1-37) | 平台：本地转写（transcribe-cpp 源码构建，Metal）与 V1 评测工具去处 | P1-14 | 是 | 否 | L |
| [P1-38](#p1-38) | 平台：语音交付到原输入框 | P1-12, P1-25, P1-29 | 是 | 否 | M |
| [P1-39](#p1-39) | 界面：托盘菜单 | P1-03, P1-05 | 是 | 否 | S |
| [P1-40](#p1-40) | 界面：翻译浮窗状态与会话、触发编排 | P1-04, P1-07, P1-25, P1-28 | 是 | 否 | L |
| [P1-41](#p1-41) | 界面：翻译浮窗视图与词卡（Rune overlay） | P1-03, P1-27, P1-30, P1-32, P1-34, P1-40 | 是 | 否 | L |
| [P1-42](#p1-42) | 界面：撰写窗 | P1-03, P1-06, P1-29 | 是 | 否 | M |
| [P1-43](#p1-43) | 界面：语音会话编排 | P1-12, P1-14, P1-30, P1-31, P1-35, P1-38 | 是 | 否 | L |
| [P1-44](#p1-44) | 界面：语音浮层 | P1-03, P1-43 | 是 | 否 | M |
| [P1-45](#p1-45) | 外观与无障碍：三种外观、增强对比度、减少动态效果、读屏标注 | P1-41, P1-42, P1-44 | 是 | 否 | M |
| [P1-46](#p1-46) | 真机：第二止损点 VoiceOver、增强对比度、减少动态效果走查 | P1-45 | 否 | 否 | S |
| [P1-47](#p1-47) | 第二止损点判断（VoiceOver 与 Rune 本地补丁数） | P1-46, PM1-11 | 否 | 否 | S |
| [P1-48](#p1-48) | 界面：设置状态与后端 | P1-11, P1-17, P1-47 | 是 | 否 | L |
| [P1-49](#p1-49) | 界面：设置窗口与通用、翻译、引擎三页 | P1-16, P1-48 | 是 | 否 | L |
| [P1-50](#p1-50) | 界面：设置高级、权限、关于三页与快捷键录制器 | P1-08, P1-21, P1-24, P1-30, P1-31, P1-48 | 是 | 否 | M |
| [P1-51](#p1-51) | 界面：历史窗口 | P1-19, P1-47 | 是 | 否 | M |
| [P1-52](#p1-52) | 界面：首次引导状态 | P1-21, P1-47, P1-48 | 是 | 否 | M |
| [P1-53](#p1-53) | 界面：首次引导视图 | P1-49, P1-52 | 是 | 否 | M |
| [P1-54](#p1-54) | 界面：快捷面板 | P1-05, P1-47 | 是 | 否 | M |
| [P1-55](#p1-55) | 静态界面预览参数（--preview-* 系列） | P1-41, P1-42, P1-44, P1-49 | 是 | 否 | M |
| [P1-56](#p1-56) | 包内 --selftest 平台探针与 apps/desktop verify 子集 | P1-17, P1-23, P1-30, P1-33, P1-34, PM1-08 | 是 | 否 | M |
| [P1-57](#p1-57) | 真机：覆盖安装兼容演练（多供应商 Key、TCC、LaunchAgent、数据） | P1-16, P1-18, P1-19, P1-21, P1-23, P1-24 | 否 | 否 | M |
| [P1-58](#p1-58) | 真机：PopClip 冷启动与非 PopClip 来源被忽略 | P1-22, P1-23 | 否 | 否 | S |
| [P1-59](#p1-59) | 真机：九语言切换、回落英文与读屏播报 | P1-39, P1-45, P1-49 | 否 | 否 | S |
| [P1-60](#p1-60) | 真机：Rune 版全量走查与基线对比（macOS 26 全量 + macOS 14 复跑） | P1-02, P1-50, P1-51, P1-53, P1-54, P1-55, P1-56, P1-37, P1-36 | 否 | 否 | L |
| [P1-61](#p1-61) | 验收清单与测试对照表结案 | P1-15, P1-23, P1-24, P1-39, P1-43, P1-50, P1-51, P1-53, P1-54, P1-56, P1-57, P1-58, P1-59, P1-60 | 是 | 否 | M |
| [P1-62](#p1-62) | 阶段 1 出口 / 止损判断 | P1-47, P1-61, PM1-05, PM1-09 | 否 | 否 | S |

**风险**

- 发版触发与攒批：P1-06 到 P1-16 会改 crates/umuo-app/src、crates/umuo-app/Cargo.toml 或 crates/umuo-ffi/src；PM1-08 会改根 package.json。这些路径都在 release.yml 的触发范围内，每合入一次就发一个正式版，并让用户重新授权一次 Keychain。所以这些 PR 必须攒成一批，随下一次正常客户端发版一起推送。apps/desktop 侧依赖它们的任务要叠在这批分支上开发，包括 P1-17、P1-19、P1-20、P1-27、P1-40、P1-42、P1-43，以及要等 PM1-08 合入的 P1-56。如果阶段 1 期间一直没有 SwiftUI 缺陷修复版可搭车，就要由维护者专门安排一次发版，否则 P1-56 与阶段出口都会卡住。
- §11 第 8 条按建议推进：只下沉规则，SwiftUI 版不改调。如果维护者改为让 SwiftUI 版经 FFI 改用这些规则，P1-06 到 P1-14 每项都要加 umuo-ffi 导出和 Swift 改动，规模各升一档，还可能给在售版本带来回归。
- §11 第 6 条按建议允许少量 Swift 桥接（P1-33 OCR、P1-34 朗读）；若坚持全部用 objc2，这两项各升一档。§11 第 5 条按建议保留 Sparkle；若 P0-47 判定 Sparkle 与 Rune 不能共存，P1-24 只产出自研设计，需维护者另立任务，这会影响 P1-50 的关于页、P1-57 的演练，以及 R1 的阶段 1 证据。
- P1-47 和 P1-62 的判定依赖 PM1-11 把 §11 第 3 条定成具体数字（补丁数、性能阈值、连续无法升级的周数）。数字没定，关口就无法判定。
- 以下 API 本次只核实到存在，或只引自方案，没有读源码确认行为：rune-i18n 的运行时切换、rune::tooling::headless_run、register_shortcut / allow_unmodified_shortcuts、rune::Tray 在 macOS 上是否可用、Hex 的 src/macos_rune/status_item.rs。P1-03、P1-30、P1-39、P1-56 开头要先核实，不符时按方案的后备路线做，规模可能上升。
- P1-14 把模型下载从 URLSession 移到 Rust 后，系统代理、PAC 与企业证书的行为可能变化。umuo-core 的 proxy.rs 支持到什么程度，本次没有核对。
- P1-37 改为从源码构建 transcribe-cpp 后，.dmg 体积和 CI 构建时长可能明显增加，可能碰到判据 7 的 .dmg ≤ 30 MB 上限。scripts/asr-runner.swift 要到阶段 2 才删除，期间两套评测入口并存。
- 真机工作量集中在维护者身上：P1-46、P1-57 到 P1-60 都需要 macOS 26 真机，P1-60 还需要 macOS 14，P1-57 需要测试账户和正式自签名证书，P1-58 需要 PopClip。编码 agent 无法替代，需要预先排期；P1-60 可以按走查章节拆成多次执行。
- 迁移期两套实现并存。P1-01 已记下 SwiftUI 版只修缺陷的约定，但执行靠人：修 SwiftUI 缺陷时若漏了同步已下沉的 Rust 规则，两边行为会漂移。P1-61 会做一次核对，但发现得晚。
- 跨阶段同步（本阶段修不了，需在阶段 2 修补）：(1) 组装脚本名已统一为 P0-23 的 apps/desktop/scripts/bundle-macos.sh，P2-05、P2-07 的 touches 仍写 bundle.sh，需同步改，并且不要再新建 check-bundle.sh；(2) R1 的正式链路（release.yml、正式 appcast）和 R2 改由阶段 2 补证，P2-28 的验收要加上 R1、R2 的正式证据（P2-20 / P2-21）。
- 测试对照表（P1-01）按 suite 建表。有几个 suite 放在名字对不上的文件里，比如 KeychainLockTests 在 SettingsRulesTests.swift，StatusBarTests 在 QuickTests.swift。DraftFieldTests、AppShellTests 的具体去处本次没有逐条读内容，留给 P1-01 判定。

### 任务详情

<a id="p1-01"></a>

#### P1-01 阶段 1 开工：确认 §11 第 8 条、记下 SwiftUI 冻结约定、建 Swift 测试迁移对照表

依赖：P0-48 · agent 可独立完成：是 · 触发发版：否 · 规模：S

阶段 1 根任务之一，必须在阶段 0 出口（P0-48 go）之后开工。只改文档，分三步。
(1) 在方案 §11 记下第 8 条按建议执行：只把规则与测试移进 umuo-app，SwiftUI 版原样不动。
(2) 按 §9，在 AGENTS.md 与 CROSS-PLATFORM.md（§9）记下 SwiftUI 版从阶段 1 起只修缺陷、不加功能。还要写明：修 SwiftUI 缺陷时，先检查对应规则是否已下沉到 umuo-app（P1-06 至 P1-16）；已下沉的，同一 PR 或同一发版批次里同步改 Rust 规则与测试，并在对照表「状态」列备注。阶段 2 的 P2-01 再把它升级为完全冻结。
(3) 按 suite 而不是按文件建对照表。范围是 apps/macos/Tests/UmuoTests 下 24 个测试文件和 FakePasteboard.swift 替身，每个 suite 写清去处（umuo-app 单测 / apps/desktop 平台替身测试 / Rune 无窗口测试 / 因系统控件消失作废）和负责的 P1 任务 id。注意有几个 suite 放在名字对不上的文件里：
- AutostartTests、KeychainLockTests 在 SettingsRulesTests.swift；
- KeychainReauth、StatusBarTests、OnboardingLaunchTests 在 QuickTests.swift；
- ControlledPasteTests、PasteboardSnapshotBudgetTests 在 VoiceDeliveryTests.swift；
- VoiceModelStoreTests、SystemVoiceRecorderTests、VoiceRulesTests 在 VoiceTests.swift；
- TriggerGateTests、OcrTriggerTests、VoiceCapsuleTests 在 PanelRulesTests.swift；
- ThemeTests、OnboardingTests 在 RulesTests.swift。
表内带「状态」列，后续任务完成时更新；记下基线用例数 514。

改动：`AGENTS.md（SwiftUI 版只修缺陷的约定）`；`docs/CROSS-PLATFORM.md（§8、§9、§11 第 8 条）`；`docs/desktop/TEST-MIGRATION.md（新）`；`apps/macos/Tests/UmuoTests/*.swift（只读）`

参照：apps/macos/Tests/UmuoTests/；docs/CROSS-PLATFORM.md §9

验收：

- 每个 suite 恰有一个去处和一个负责任务 id
- 用例总数与 514 对得上
- §11 第 8 条标为已按建议执行
- AGENTS.md 与 CROSS-PLATFORM.md §9 写明：SwiftUI 版从阶段 1 起只修缺陷；修缺陷时检查已下沉到 umuo-app 的规则是否需要同步

验证：文档审阅：用脚本 grep @Suite / struct，与表内条目逐一比对，无遗漏；AGENTS.md 的改动由维护者审阅

<a id="p1-02"></a>

#### P1-02 改写真机走查手册中依赖系统控件的条目为 Rune 版期望

依赖：P0-48, PM1-09 · agent 可独立完成：是 · 触发发版：否 · 规模：M

阶段 1 前置条件（§7 阶段 1）。以 PM1-09 已记下的 SwiftUI 版全量走查基线为底，改写 NATIVE-WALKTHROUGH.md 中依赖系统控件的期望，至少包括：
- §1 外观（系统样式）；
- 「静态界面预览」一节，改为 Rune 版 --preview-* 参数（见 P1-55）；
- 设置的 Form(.grouped) 分组与侧栏；
- 历史窗的系统工具栏；
- 模型组合框；
- 托盘菜单不再显示 ⌘, / ⌘Q 标注；
- Liquid Glass 改为 system_material（按 P0-19 结论）。
每条改动都并列写出旧期望，供 P1-60 判定是否属于退步。不依赖控件的行为条目不改。只改文档。

改动：`docs/release/NATIVE-WALKTHROUGH.md`

参照：docs/release/NATIVE-WALKTHROUGH.md

验收：

- §1 与「静态界面预览」已改写
- 每条改写都保留旧期望对照
- 维护者审阅通过

验证：文档审阅（维护者确认）

<a id="p1-03"></a>

#### P1-03 界面语言：核实 rune-i18n，转换 xcstrings，运行时切换与九语言测试

依赖：P0-48 · agent 可独立完成：是 · 触发发版：否 · 规模：M

§4「界面语言」一行要求在阶段 1 开头确认 rune-i18n 的目录格式和运行时切换能力，需读 anomalyco/rune 的 crates/rune-i18n（catalog.rs、locale.rs、system.rs）。
- 写一次性脚本，把 Localizable.xcstrings（457 键）转成 rune-i18n 目录。键名不变，因为 umuo-app 的结构化错误键与之一一对应。
- 宿主把当前界面语言传给 Rust，支持运行时切换，系统语言不在九种内时回落英文；菜单栏标题和读屏播报都用当前语言。
- 移植 L10nTests（ResolveLocaleTests、CatalogTests），改成九语言键齐全测试与回落测试。
若 rune-i18n 不支持运行时切换，本任务内给出替代做法并写回方案。InfoPlist.strings 不在本任务范围（沿用 P0-23）。

改动：`apps/desktop/i18n/（新）`；`apps/desktop/scripts/xcstrings-to-rune（新）`；`apps/desktop/src/l10n.rs`；`apps/macos/Sources/Umuo/Resources/Strings/Localizable.xcstrings（只读）`；`apps/macos/Sources/Umuo/Models/L10n.swift（参照）`；`apps/macos/Sources/Umuo/Models/Languages.swift（参照）`；`apps/macos/Sources/Umuo/Models/ResourceBundle.swift（参照）`；`apps/macos/Tests/UmuoTests/L10nTests.swift（迁移）`

参照：anomalyco/rune crates/rune-i18n；apps/macos/Sources/Umuo/Models/L10n.swift

验收：

- 457 键在九种语言下全部转换，键名不变
- 运行时切换语言后，无窗口测试的元素树文本随之改变
- 系统语言不在九种内时回落英文
- 键齐全测试已接入 apps/desktop 的 cargo test

验证：cargo test（apps/desktop，CI 跑 macOS 与 Windows）

<a id="p1-04"></a>

#### P1-04 应用外壳：启动顺序、Host 全量接线、单实例与启动参数

依赖：P0-48 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 P0-06（platform trait、host.rs）和 P0-15（主链路）原型之上补成正式外壳：
- 启动顺序：读设置 → Host → 快捷键 → 托盘 → 引导判定。
- impl umuo_app::Host 的全部回调都委托给 platform（api_key、frontmost_app_name、write_target_token、write_back）；同步回调不等主线程（架构 §2.3）。
- 单实例：第二次启动只唤起已运行的实例。
- 启动参数：--settings、--hotkeys / --no-hotkeys（开发构建默认不注册快捷键）。
移植 AppModel、UmuoApp/main、HotkeyPolicy、SwiftHost 的职责与 AppShellTests。具体平台能力由后续任务填充。

改动：`apps/desktop/src/main.rs`；`apps/desktop/src/app.rs`；`apps/desktop/src/host.rs`；`apps/macos/Sources/Umuo/App/AppModel.swift（参照）`；`apps/macos/Sources/Umuo/App/UmuoApp.swift（参照）`；`apps/macos/Sources/Umuo/main.swift（参照）`；`apps/macos/Sources/Umuo/App/HotkeyPolicy.swift（参照）`；`apps/macos/Sources/Umuo/Platform/SwiftHost.swift（参照）`；`apps/macos/Sources/Umuo/Models/JSONValue.swift（参照，确认不再需要）`；`apps/macos/Tests/UmuoTests/AppShellTests.swift（迁移）`

参照：docs/ARCHITECTURE.md §2.1–2.3

验收：

- Host 的四个回调都有实现，并在替身平台上有单测
- 第二次启动不产生新进程
- 开发构建不带 --hotkeys 时不注册任何全局快捷键
- AppShellTests 的用例在对照表中结案

验证：cargo test（替身平台）；本机 dev 构建冒烟

<a id="p1-05"></a>

#### P1-05 Capabilities 入口显隐的元素树测试基建

依赖：P0-48 · agent 可独立完成：是 · 触发发版：否 · 规模：S

在 P0-11 的无窗口快照测试之上加通用辅助函数，用来渲染菜单、设置、引导、快捷面板并导出元素树。再加一条参数化测试：任一 Capabilities 项关闭时，对应入口在这四处都不出现（§3 原则「界面入口由 Capabilities 驱动」）。后续视图任务复用这套辅助。Rune 的 tooling feature 只在 dev / test 启用，发行包不开（§8）。

改动：`apps/desktop/tests/support/`；`apps/desktop/Cargo.toml（tooling feature 仅 dev）`

验收：

- 辅助函数可被各视图测试复用
- 关闭任一 Capability 的参数化测试框架就绪，各视图落地后各自补用例
- release 构建不含 tooling feature

验证：cargo test；用 cargo tree -e features 检查 release 构建

<a id="p1-06"></a>

#### P1-06 规则下沉：撰写调度（ComposeQueue / ComposeRules / ComposeSession 决策）

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：M

把撰写窗的翻译调度与提交规则移到 umuo-app::compose，包括：
- 只有与当前输入和语言一致的译文可以提交；
- 截断的译文拒绝交付；
- 关闭自动翻译或输入变化时清空排队；
- 新请求等到首个事件之前，禁止提交旧结果；
- 短词走普通译文。
移植 ComposeRulesTests、ComposeSessionTests 的决策部分、QueueTests 的 ComposeQueueTests 与 DraftFieldTests（按 P1-01 判定）。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08（根 package.json 的 verify:desktop）攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/compose.rs（新）`；`crates/umuo-app/src/lib.rs`；`apps/macos/Sources/Umuo/Compose/ComposeQueue.swift（参照）`；`apps/macos/Sources/Umuo/Compose/ComposeRules.swift（参照）`；`apps/macos/Sources/Umuo/Compose/ComposeSession.swift（参照）`；`apps/macos/Tests/UmuoTests/ComposeTests.swift`；`apps/macos/Tests/UmuoTests/QueueTests.swift`；`apps/macos/Tests/UmuoTests/DraftFieldTests.swift`

验收：

- 迁移的用例在 Rust 中全部通过
- umuo-app 不引入平台依赖，Linux CI 通过
- SwiftUI 版代码未改

验证：bun run test:rust（含 Linux CI）

<a id="p1-07"></a>

#### P1-07 规则下沉：浮窗几何、触发先后、OCR 触发与语音胶囊（PanelRules）

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：M

把 PanelRules 的几何规则移入 umuo-app::panel，与已有的 should_auto_hide / plan_replace / selection_block_notice 并列（这三个不重做）。几何规则包括：
- 贴选区、输入框或框选区域的下方或上方；
- 取不到外框时退回鼠标旁；
- 多屏时收拢到屏幕边界内；
- 间隔 8 点；
- 按光标上下的空间决定高度。
TriggerGate、OcrTrigger、VoiceCapsule 的规则一并移入。移植 PanelRulesTests.swift 的四个 suite。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/panel.rs`；`apps/macos/Sources/Umuo/Panel/PanelRules.swift（参照）`；`apps/macos/Tests/UmuoTests/PanelRulesTests.swift`

验收：

- 四个 suite 的用例在 Rust 中通过
- 坐标类型与平台无关（逻辑点 + 屏幕矩形列表）

验证：bun run test:rust

<a id="p1-08"></a>

#### P1-08 规则下沉：快捷键冲突、录键格式与按平台默认键位

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：M

把 HotkeyConflict、HotkeyFormat（录键 → 字符串、连按修饰键录制）移入 umuo-app。
- 冲突表与系统保留键按平台分表：macOS 表与现状一致；Windows 表依 §11 第 11 条待定，先放占位并标注。
- 组合键解析继续用 umuo_core::hotkey 的 parse_combo / normalize_combo 与 DoubleTap，不重做。
- settings.rs 的默认键位函数按平台分支，macOS 值不变；默认键位只影响新装，不改写旧设置。
移植 RulesTests 的 HotkeyConflictTests、SettingsRulesTests 的 HotkeyFormatTests 与 DoubleTapRecorderTests。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/hotkey_rules.rs（新）`；`crates/umuo-app/src/settings.rs`；`apps/macos/Sources/Umuo/Settings/HotkeyConflict.swift（参照）`；`apps/macos/Sources/Umuo/Settings/HotkeyFormat.swift（参照）`；`apps/macos/Tests/UmuoTests/RulesTests.swift`；`apps/macos/Tests/UmuoTests/SettingsRulesTests.swift`

验收：

- 迁移用例通过
- macOS 默认键位与现版本逐项相同（快照测试）
- 读取旧设置后，旧值不被默认值改写

验证：bun run test:rust

<a id="p1-09"></a>

#### P1-09 规则下沉：Esc 认领规则（Claims）

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：S

把 EscapeRouter.Claims 的认领与优先级规则移入 umuo-app：
- 浮窗让出 Esc 时，语音仍可取消；
- 框选期间让出 Esc；
- PopClip 等待 Start 时可以取消；
- 只有可见时才需要注册 Esc。
AppKit / Rune 的注册部分在 P1-30。移植 EscapeRouterTests。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/escape.rs（新）`；`apps/macos/Sources/Umuo/Platform/EscapeRouter.swift（Claims 部分参照）`；`apps/macos/Tests/UmuoTests/EscapeRouterTests.swift`

验收：

- EscapeRouterTests 的用例在 Rust 中通过
- 对外提供「是否需要注册 Esc」与「Esc 归谁」两个纯函数

验证：bun run test:rust

<a id="p1-10"></a>

#### P1-10 规则下沉：朗读规则（SpeechRules）按平台分表

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：S

把 SpeechRules（按语言挑选发音人、排除趣味发音人的名单）移入 umuo-app。macOS 名单单独成表，其他平台用空表加回落规则（§4 朗读行）。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/speech_rules.rs（新）`；`apps/macos/Sources/Umuo/Platform/Speech.swift（SpeechRules 部分参照）`

验收：

- macOS 的挑选结果与现版本一致（表驱动测试）
- 非 macOS 平台走回落规则

验证：bun run test:rust

<a id="p1-11"></a>

#### P1-11 规则下沉：设置输入规则与「改了就存」队列

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：M

把以下规则移入 umuo-app：
- SettingsRules：SettingsValues.swift 中的取值约束；端点地址拒绝内嵌凭据；Key 重存时「删后重建、失败回滚旧值」的决策。
- SettingsQueue：合并与去抖规则。
「只提交 patch」的约定继续由 settings_patch.rs 承担。移植 SettingsRulesTests 的 SettingsRulesTests suite 与 QueueTests 的 SettingsQueueTests。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/settings_rules.rs（新）`；`crates/umuo-app/src/settings_patch.rs`；`apps/macos/Sources/Umuo/Settings/SettingsValues.swift（参照）`；`apps/macos/Sources/Umuo/Settings/SettingsQueue.swift（参照）`；`apps/macos/Tests/UmuoTests/SettingsRulesTests.swift`；`apps/macos/Tests/UmuoTests/QueueTests.swift`

验收：

- 迁移用例通过
- Key 重存的回滚决策有单测（删除成功、重建失败 → 写回旧值）

验证：bun run test:rust

<a id="p1-12"></a>

#### P1-12 规则下沉：语音交付决策（VoiceDeliveryRules）

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：M

把 VoiceDeliveryRules / VoiceDeliveryRoute 的决策移入 umuo-app::voice：
- 要求同元素、同窗口、上下文一致，且不是安全输入；
- 终端与只读控件拒绝；
- 不合成回车；
- 可写控件写入选区，否则降级。
先核对 umuo-ffi 已导出的 VoiceDeliveryRefusal，复用它而不重复定义。平台采集在 P1-38。移植 VoiceDeliveryRulesTests 与 VoiceRulesTests 中的交付决策部分。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/voice/delivery.rs（新）`；`crates/umuo-ffi/src/voice.rs（核对，不改行为）`；`apps/macos/Sources/Umuo/Voice/VoiceDelivery.swift（决策部分参照）`；`apps/macos/Tests/UmuoTests/VoiceDeliveryTests.swift`；`apps/macos/Tests/UmuoTests/VoiceTests.swift`

验收：

- 迁移用例通过
- VoiceDeliveryRefusal 只有一处定义

验证：bun run test:rust

<a id="p1-13"></a>

#### P1-13 规则下沉：剪贴板借用与受控粘贴规则、剪贴板 trait 与替身

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：M

把取词降级与受控粘贴的纯规则移入 umuo-app：
- 进程级互斥；
- 快照与还原判定；
- 读取期间版本号变化就重读（2026-11-13 lateCopy 竞态）；
- 只有观察到用户操作才放弃；
- 源应用只写了非文本内容时还原；
- 轮询时间预算；
- 粘贴 1 秒后，仅在剪贴板未被改动时还原。
定义剪贴板 trait 与替身（替代 FakePasteboard）。移植 ClipboardFallbackTests（含 SelectionOwnerTests）、PasteBackTests、ControlledPasteTests、PasteboardSnapshotBudgetTests。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/clipboard.rs（新）`；`apps/macos/Sources/Umuo/Platform/ClipboardCopyGuard.swift（参照）`；`apps/macos/Sources/Umuo/Platform/Pasteboard.swift（参照）`；`apps/macos/Sources/Umuo/Platform/ControlledPaste.swift（参照）`；`apps/macos/Tests/UmuoTests/ClipboardFallbackTests.swift`；`apps/macos/Tests/UmuoTests/PasteBackTests.swift`；`apps/macos/Tests/UmuoTests/FakePasteboard.swift`；`apps/macos/Tests/UmuoTests/VoiceDeliveryTests.swift`

验收：

- lateCopy 竞态能在替身上确定性复现，并且测试通过
- 迁移用例全部通过
- trait 不含平台类型

验证：bun run test:rust

<a id="p1-14"></a>

#### P1-14 规则下沉：语音模型下载、校验、续传与资源管理

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：L

把 VoiceModelStore 的下载管理移入 umuo-app 的 voice_session/model.rs（§4 语音模型行），包括：
- 用 .partial 文件加 Range 续传；
- 超长或 SHA-256 不符就删除；
- 校验通过后原子改名；
- 可取消，并发进度事件；
- 空闲 300 秒卸载的计时；
- 0600 临时文件按进程清扫，跳过仍在运行的进程。
现版本下载走 URLSession，沿用系统代理；改由 Rust 发起后，复用 umuo-core 的 proxy.rs / transport 处理代理，不足处补测试。改写 model.rs 的头注释，不再写「下载是宿主的事」。移植 VoiceModelStoreTests 与 VoiceAudioFiles 的清扫规则。新增依赖会改 crates/umuo-app/Cargo.toml。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/voice_session/model.rs`；`crates/umuo-app/Cargo.toml`；`apps/macos/Sources/Umuo/Voice/VoiceModelStore.swift（参照）`；`apps/macos/Sources/Umuo/Voice/VoiceAudioFiles.swift（参照）`；`apps/macos/Tests/UmuoTests/VoiceTests.swift`

验收：

- 本地 HTTP 桩覆盖续传、哈希不符、超长和取消
- 清扫跳过活进程的用例通过
- 代理设置生效有测试

验证：bun run test:rust（用本地桩，不连真实端点）

<a id="p1-15"></a>

#### P1-15 兼容：配置目录解析移入 umuo-app 并按平台分支

依赖：P1-01 · agent 可独立完成：是 · 触发发版：是 · 规模：S

依据 §3 / §6，把 default_config_dir 的 HOME 解析从 umuo-ffi/src/engine.rs 移入 umuo-app::paths：
- macOS 分支结果不变：~/Library/Application Support/app.umuo.desktop；
- Windows（%APPDATA%\umuo、%LOCALAPPDATA%\umuo）与 Omarchy（$XDG_CONFIG_HOME）先给函数与测试；
- umuo-ffi 改为调用它。
保留「目录以 /Library/Application Support/app.umuo.desktop 结尾」的自检。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/paths.rs`；`crates/umuo-ffi/src/engine.rs`

验收：

- macOS 路径与现版本逐字相同（测试）
- SwiftUI 版行为不变
- apps/desktop 改用 umuo-app 的函数

验证：bun run test:rust；bun run verify:macos 不回归

<a id="p1-16"></a>

#### P1-16 兼容：LaunchAgent 开机自启（自写，不用 rune::login_item）

依赖：P1-01, P1-04 · agent 可独立完成：是 · 触发发版：是 · 规模：M

依据 §4 / §6，把 plist 读写与迁移写成平台无关模块放进 umuo-app，以便在 Linux CI 上单测。要求：
- 沿用同一文件 ~/Library/LaunchAgents/app.umuo.desktop.plist 和同一 Label；
- RunAtLoad，不开 KeepAlive，ProcessType 为 Interactive；
- isEnabled 以磁盘为准，且必须指向当前可执行文件；
- checkLaunchPath 拒绝 /Volumes 与 AppTranslocation；
- migrateRenamedExecutable（umuo-desktop → umuo）原样移植。
apps/desktop/platform/macos 只做 launchctl 接线，并接到设置通用页的开关。移植 SettingsRulesTests 中的 AutostartTests。
发版说明：本任务改到 crates/umuo-app/src（或 crates/*/Cargo.toml、crates/umuo-ffi/src），命中 release.yml 的触发路径。按 §11 第 8 条建议，只下沉规则与测试，SwiftUI 版不经 FFI 改调。PR 不单独合入：与同批规则下沉任务（P1-06 至 P1-16）和 PM1-08 攒成一批，随阶段 1 期间下一次正常客户端发版（SwiftUI 版缺陷修复）一次推送。apps/desktop 侧依赖这批改动的 PR 叠在该批分支上开发。

改动：`crates/umuo-app/src/autostart.rs（新）`；`apps/desktop/src/platform/macos/autostart.rs`；`apps/macos/Sources/Umuo/Platform/Autostart.swift（参照）`；`apps/macos/Tests/UmuoTests/SettingsRulesTests.swift`

验收：

- AutostartTests 的用例在 Rust 中通过
- plist 输出与现版本逐字相同（快照）
- 指向旧可执行文件名的 plist 会被改写

验证：bun run test:rust；cargo test（apps/desktop）

<a id="p1-17"></a>

#### P1-17 兼容：Keychain 完整读写（在 P0-13 只读之上）

依赖：P1-04, P1-11 · agent 可独立完成：是 · 触发发版：否 · 规模：L

依据 §6 Keychain 条，在 P0-13 的 SecItem* 只读实现上补齐：
- 保存时删后重建，以刷新访问分区；失败回滚旧值（决策用 P1-11）；
- 删除；
- 所有调用经 AccessGate 串行；
- 静默读：进程级关闭交互，返回 interactionNotAllowed，Host 回调不等授权；
- 用户发起的授权入口；
- 「读不出」与「未配置」分开上报。
沿用 service app.umuo.desktop、account 为供应商 id、旧文件 Keychain，不设 data protection。不用 rune::credentials（§4）。移植 SettingsRulesTests 的 KeychainLockTests，测试用替身隔离用户 Keychain。

改动：`apps/desktop/src/platform/macos/keychain.rs`；`apps/macos/Sources/Umuo/Platform/Keychain.swift（参照）`；`apps/macos/Tests/UmuoTests/SettingsRulesTests.swift`

验收：

- KeychainLockTests 在替身上通过
- 重建失败时旧值仍在（替身测试）
- Key 不进日志、配置与历史

验证：cargo test（替身）；dev 构建本机冒烟（测试账户）

<a id="p1-18"></a>

#### P1-18 兼容：升级后 Keychain 重新授权提示

依赖：P1-17 · agent 可独立完成：是 · 触发发版：否 · 规模：S

移植 KeychainReauth：
- 启动后在后台静默读当前供应商的 Key，需要授权时弹出「umuo 已更新」提示；
- 每个版本最多提示一次，首次引导期间不弹；
- 点「授权读取」发起系统授权，失败则打开设置。
已提示版本号的存放位置与 SwiftUI 版相同，保证从 SwiftUI 版升级到 Rune 版时按同一规则只提示一次。移植 QuickTests.swift 中的 KeychainReauth suite。

改动：`apps/desktop/src/reauth.rs`；`apps/macos/Sources/Umuo/App/KeychainReauth.swift（参照）`；`apps/macos/Tests/UmuoTests/QuickTests.swift`

验收：

- 每个版本只提示一次、引导期间不弹的用例通过
- 存放键名与 SwiftUI 版一致

验证：cargo test

<a id="p1-19"></a>

#### P1-19 兼容：settings.json 与 history.db 旧数据回归

依赖：P1-04, P1-15 · agent 可独立完成：是 · 触发发版：否 · 规模：S

在 P0-14（原样打开）之上加自动回归。用现正式版生成的 settings.json（含未知字段、退役键位、旧收藏与用量表）和 history.db 做 fixture。Rune 版启动、读写、关闭后应满足：
- 未知字段保留；
- 已发布的迁移不重跑、不改写；
- 旧收藏与用量表的数据保留；
- 历史可以搜索和删除。

改动：`apps/desktop/tests/compat_data.rs（新）`；`apps/desktop/tests/fixtures/`；`crates/umuo-store（只读）`

验收：

- fixture 由现正式版真实生成
- 四项断言全部通过

验证：cargo test（apps/desktop）

<a id="p1-20"></a>

#### P1-20 兼容：已存快捷键字符串到 Rune / CGEventTap 的映射表

依赖：P1-08 · agent 可独立完成：是 · 触发发版：否 · 规模：S

依据 §4 组合键行，已存的键位字符串经 umuo_core::hotkey 解析后，映射到 Rune 的键类型与 CGEventTap 键码。HotkeyCombo 的键码表与 KeyEvent 的布局缓存移植为 Rust 单测（KeyEventLayoutTests、KeyEventCacheTests）。覆盖三种情况：退役键位不注册也不参与冲突判断（O3、B5）、手写别名、清空值。

改动：`apps/desktop/src/platform/macos/hotkey_map.rs`；`apps/desktop/tests/compat_hotkeys.rs`；`apps/macos/Sources/Umuo/Platform/HotkeyCombo.swift（参照）`；`apps/macos/Sources/Umuo/Platform/KeyEvent.swift（参照）`；`apps/macos/Tests/UmuoTests/KeyEventTests.swift`

验收：

- 键码表里的每个键都有测试
- 退役键位（如 ocrSilent）不注册

验证：cargo test

<a id="p1-21"></a>

#### P1-21 兼容：四项 TCC 权限检测、请求、引导与补启动

依赖：P1-04 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 P0-21 探针之上做正式逻辑，覆盖辅助功能、屏幕录制、输入监控、麦克风四项权限：
- 检测只查不弹（CGPreflightScreenCaptureAccess 等），用户点了才请求；
- 可以跳转到系统设置；
- 授权后补启动监听：输入监控用 tapIsEnabled 核对，无需重启；
- 保留「开关亮着但实际不可用」的检测，以及 tccutil reset 恢复指引。
供权限页与引导的权限步使用。

改动：`apps/desktop/src/platform/macos/permissions.rs`；`apps/macos/Sources/Umuo/Settings/Pages/PermissionsPage.swift（逻辑参照）`

验收：

- 只查接口不触发系统弹窗（代码审查 + 替身）
- 补授权后监听自动启动

验证：cargo test（替身）；真机验证在 P1-57 演练与 P1-60 走查中进行

<a id="p1-22"></a>

#### P1-22 兼容：umuo:// 深链接完整规则（在 P0-28 之上）

依赖：P1-04, P1-09 · agent 可独立完成：是 · 触发发版：否 · 规模：M

依据 §4 深链接行与 PopClip 规则，在 P0-28 自装的 kAEGetURL 处理器与来源核验之上补齐：
- 只认 translate；
- 来源未核验的链接不进流水线、不读 Key；
- 冷启动收到的链接先暂存，等内核就绪再翻译；
- 等待 Start 期间 Esc 可以取消（Claims 见 P1-09）；
- 不经过取词黑名单。
规则部分与平台无关，可以单测。Info.plist 的 CFBundleURLTypes 原样保留，由 P0-23 的自检覆盖。移植 ExternalURLTests。

改动：`apps/desktop/src/external_url.rs（规则）`；`apps/desktop/src/platform/macos/deep_link.rs`；`apps/macos/Sources/Umuo/App/ExternalURL.swift（参照）`；`apps/macos/Tests/UmuoTests/ExternalURLTests.swift`；`scripts/popclip/umuo.popclipext（只读）`

验收：

- ExternalURLTests 的用例通过
- 来源未核验的链接不读 Key（替身断言）

验证：cargo test；真机验证见 P1-58

<a id="p1-23"></a>

#### P1-23 兼容：组装包与现正式包 Info.plist 逐键差分、随包许可声明

依赖：P1-03 · agent 可独立完成：是 · 触发发版：否 · 规模：S

扩展 P0-23 的 apps/desktop/scripts/bundle-macos.sh，不另写脚本，也不改用其他脚本名。脚本名统一为 bundle-macos.sh，阶段 2 的 P2-05、P2-07 的 touches 需同步改成这个名字。
只做 P0-23 没有的两部分：
(1) 加一个差分步骤：对现正式包的 Info.plist 逐键差分，输出预期差异清单，每条写明原因；
(2) 随包第三方许可声明：只读调用 scripts/third-party-licenses.ts，不改它，改它会触发发版。
以下断言沿用 P0-23，本任务不重写：
- Info.plist 各键（LSUIElement、CFBundleURLTypes、NSMicrophoneUsageDescription、CFBundleLocalizations、SUFeedURL、SUPublicEDKey、X.Y.Z 版本号）；
- 九语言 InfoPlist.strings；
- hardened runtime 与 audio-input 权利；
- codesign -d -r- 指定要求逐字相同。
内嵌 Sparkle 需要的 disable-library-validation 按 P0-27 结论处理，已在 P0-23 / P0-27 中的沿用即可。本任务的产物供 P1-24、P1-56、P1-57、P1-58 使用，也是 R1 的组装证据。

改动：`apps/desktop/scripts/bundle-macos.sh（扩展，P0-23 已建）`；`apps/macos/packaging/*（只读）`；`scripts/third-party-licenses.ts（只读调用）`

验收：

- 与现正式包 Info.plist 的逐键差分只剩预期差异，并逐条说明
- 组装包内有随包第三方许可声明，内容与现正式包同一来源
- 身份、权利与指定要求的断言仍是 P0-23 那一份，没有重复实现

验证：ad-hoc 签名组装冒烟 + 自检；正式证书签名在 P1-57 的真机演练中做

<a id="p1-24"></a>

#### P1-24 兼容：Sparkle 更新器正式接入（在 P0-27 之上）

依赖：P1-04, P1-23 · agent 可独立完成：是 · 触发发版：否 · 规模：M

按 P0-27 / P0-47 的共存结论处理。
共存通过时：经 objc2 调 SPUStandardUpdaterController；沿用已记录的自动检查开关和「不自动安装」默认值；appcast、EdDSA 公钥、feed 地址都不变；接上关于页的「检查更新」和托盘的「更新」项。
不通过时：按 §11 第 5 条建议，本任务改为按 §4 自研后备清单写出设计，交维护者决定，不在本任务内自研。
移植 AppUpdaterTests。测试 feed 上的冒烟结果作为 R1 的阶段 1 证据。

改动：`apps/desktop/src/platform/macos/updater.rs`；`apps/macos/Sources/Umuo/App/AppUpdater.swift（参照）`；`apps/macos/Tests/UmuoTests/AppUpdaterTests.swift`

验收：

- AppUpdaterTests 的用例通过
- 检查更新入口按 Capabilities.updater 显隐

验证：cargo test；用 P0-29 的测试 feed 做冒烟

<a id="p1-25"></a>

#### P1-25 平台：AX 读选区完整化（黑名单、安全输入、前台应用名）

依赖：P1-04 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 P0-12 原型之上补齐 T1：
- 按焦点控件所属进程判定取词黑名单，并在读取之前拦截（selection_block_notice）；
- AX.isSecureInput（IsSecureEventInputEnabled 加角色 / 子角色判断）抽成共用函数，覆盖全部调用点：取词、整框替换、浮窗替换、撰写粘贴的最终核验、语音交付；
- frontmost_app_name 用 localizedName；
- FrontmostApp 的 liveToken 口径保持为 pid 的十进制字符串（见 panel.rs 注释）。

改动：`apps/desktop/src/platform/macos/ax.rs`；`apps/desktop/src/platform/macos/selection.rs`；`apps/desktop/src/platform/macos/frontmost.rs`；`apps/macos/Sources/Umuo/Platform/AX.swift（参照）`；`apps/macos/Sources/Umuo/Platform/Selection.swift（参照）`；`apps/macos/Sources/Umuo/Platform/FrontmostApp.swift（参照）`

验收：

- 安全输入检查的五个调用点都经同一函数
- 黑名单应用不读取文本（替身断言）

验证：cargo test（替身）；SelectionSelfTest 的对应项进 P1-56 自检

<a id="p1-26"></a>

#### P1-26 平台：⌘C 降级取词

依赖：P1-13, P1-25 · agent 可独立完成：是 · 触发发版：否 · 规模：M

用 NSPasteboard 实现 P1-13 的剪贴板 trait：
- 用只读事件监听判断用户干预：自家合成的按键带标记、不算干预，自动重复也不算，监听失效时按干预处理；
- 按键只发给已核准的进程，复制前和收结果时都复核来源；
- 撰写窗失败时，不用复制兜底覆盖新内容。

改动：`apps/desktop/src/platform/macos/pasteboard.rs`；`apps/desktop/src/platform/macos/copy_guard.rs`；`apps/macos/Sources/Umuo/Platform/Pasteboard.swift（参照）`；`apps/macos/Sources/Umuo/Platform/ClipboardCopyGuard.swift（参照）`

验收：

- P1-13 的规则用例在真实 trait 实现上的集成测试通过（无权限时可跳过）

验证：cargo test；包内自检的 ClipboardFallback 项（P1-56）

<a id="p1-27"></a>

#### P1-27 平台：选区外框完整化

依赖：P1-07, P1-25 · agent 可独立完成：是 · 触发发版：否 · 规模：S

在 P0-12 的外框读取上补齐 T2 定位：
- 优先用字符范围取外框；
- 网页只给文本标记范围时，先核对文字再读坐标（2026-12-03 的修复）；
- ⌘C 降级时，也在同一来源和同一控件上尝试取坐标；
- 取不到时返回 None，由 P1-07 的几何规则退回鼠标旁。

改动：`apps/desktop/src/platform/macos/ax.rs`

验收：

- 文本不匹配时丢弃文本标记给出的坐标
- 已与 P1-07 的规则接通

验证：cargo test；真机走查 §2.1

<a id="p1-28"></a>

#### P1-28 平台：原地写回与守卫（在 P0-20 之上）

依赖：P1-25 · agent 可独立完成：是 · 触发发版：否 · 规模：M

T4：
- 保留取词时的控件身份凭据（write_target_token）；
- 写回前复核同一控件、同一选区范围，并逐字核对选中文字；应用不报告选区范围时只钉住控件；
- 同一应用内选区或输入框有变化时，报「选区 / 输入框已变」；
- 译文截断或无法确认选区时隐藏替换入口（plan_replace）；
- 静默写回没有 ⌘V 兜底。
移植 WriteBackTests（PanelReplaceGuardTests、SilentWriteBackGuardTests）与 FocusIdentityTests。

改动：`apps/desktop/src/platform/macos/write_back.rs`；`apps/macos/Sources/Umuo/Platform/AXWriteBack.swift（参照）`；`apps/macos/Sources/Umuo/Platform/ReplaceSelection.swift（参照）`；`apps/macos/Tests/UmuoTests/WriteBackTests.swift`；`apps/macos/Tests/UmuoTests/FocusIdentityTests.swift`

验收：

- 迁移用例在替身上通过
- 失败时原文不变

验证：cargo test；真机走查 §3

<a id="p1-29"></a>

#### P1-29 平台：受控粘贴（撰写窗粘回）

依赖：P1-26 · agent 可独立完成：是 · 触发发版：否 · 规模：S

整个事务期间持有剪贴板互斥锁。拿到锁并做完快照后，再次核验目标、取消状态与安全输入。写入时标记 org.nspasteboard.TransientType，1 秒后仅在剪贴板未被改动时还原。不自动发送回车。

改动：`apps/desktop/src/platform/macos/controlled_paste.rs`；`apps/macos/Sources/Umuo/Platform/ControlledPaste.swift（参照）`

验收：

- 安全输入时拒绝并给出原因
- 还原条件用 P1-13 的规则

验证：cargo test；真机走查 §4

<a id="p1-30"></a>

#### P1-30 平台：组合键快捷键、全局 Esc 与开发构建四条规则

依赖：P1-04, P1-09, P1-20 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 P0-18 之上做正式接入：
- 组合键经 App::global_shortcut 注册；若 P0-47 的结论是不行，回落到经 objc2 调 Carbon RegisterEventHotKey。
- 全局 Esc 按 P1-09 的 Claims 处理：可见时才 register_shortcut（allow_unmodified_shortcuts），不需要时立即注销，框选期间让出。
- 四条规则：暂停时注销、逐键清空、录键期间挂起、开发构建默认不注册（--hotkeys / --no-hotkeys）。
- 注册失败时给出提示。
移植 Hotkeys、GlobalHotkeys、EscapeRouter 的 AppKit 部分。

改动：`apps/desktop/src/platform/macos/hotkeys.rs`；`apps/desktop/src/platform/macos/escape.rs`；`apps/macos/Sources/Umuo/Platform/Hotkeys.swift（参照）`；`apps/macos/Sources/Umuo/Platform/GlobalHotkeys.swift（参照）`；`apps/macos/Sources/Umuo/Platform/EscapeRouter.swift（参照）`

验收：

- 四条规则各有测试（替身注册器）
- Esc 注销后不再占用（P0 记录项已实测，这里用替身做回归）

验证：cargo test；HotkeySelfTest 的对应项进 P1-56

<a id="p1-31"></a>

#### P1-31 平台：修饰键手势完整化（在 P0-07 之上）

依赖：P1-20, P1-21 · agent 可独立完成：是 · 触发发版：否 · 规模：M

把 ModifierShortcutRouter 搬到自写的 CGEventTap 上，同一个只读监听里分发两类手势：
- 连按：⌃⌃、⌥⌥，判定用 umuo_core 的 DoubleTap；
- 语音手势：按住 Fn 是整理，按住右 Command 是翻译。按下即开始录音，松开交付；中途按了别的键就取消；只有按下的那个键松开才结束。
用 tapIsEnabled 核对监听状态；输入监控补授权后无需重启，自动补启动（P1-21）。

改动：`apps/desktop/src/platform/macos/modifier_tap.rs`；`apps/macos/Sources/Umuo/Platform/ModifierTap.swift（参照）`；`apps/macos/Sources/Umuo/Platform/VoiceModifier.swift（参照）`

验收：

- 手势状态机与 CGEventTap 解耦，并有单测（区分右 Command 单按与组合键、Fn 被中断）
- 不吞掉其他应用的按键

验证：cargo test；真机走查 §6.5、§6.15

<a id="p1-32"></a>

#### P1-32 平台：浮窗自动收起（切应用 / 点击外部）

依赖：P1-04 · agent 可独立完成：是 · 触发发版：否 · 规模：S

监听前台应用变化和全局鼠标按下，把事件交给 umuo-app::panel::should_auto_hide 判断：
- 参照应用是浮窗出现时的前台应用，截图 OCR 不豁免；
- 钉住时和框选进行中不收起；
- 自动收起不影响之后的快捷键。

改动：`apps/desktop/src/platform/macos/frontmost_watcher.rs`；`apps/desktop/src/platform/macos/outside_click.rs`

验收：

- 监听只在浮窗可见时安装
- 规则复用 should_auto_hide，不另写

验证：cargo test；真机走查 §2.10

<a id="p1-33"></a>

#### P1-33 平台：截图框选与 OCR

依赖：P1-21, P1-30 · agent 可独立完成：是 · 触发发版：否 · 规模：M

O1–O2：
- 框选沿用系统 screencapture -i；
- 屏幕录制权限只查不弹，每个进程只请求一次，授权后提示重启；
- Vision 识别：按 §11 第 6 条建议允许少量 Swift 桥接（由 build.rs 编译，做法同 Hex），否则用 objc2；
- OCR 回调按触发序号丢弃过期结果（P1-07 的 OcrTrigger）；
- 框选期间浮窗不自动收起，并让出 Esc。
CaptureSelfTest 的对应项进 P1-56。

改动：`apps/desktop/src/platform/macos/capture.rs`；`apps/desktop/src/platform/macos/ocr.rs（或 swift 桥接 + build.rs）`；`apps/macos/Sources/Umuo/Platform/ScreenCapture.swift（参照）`；`apps/macos/Sources/Umuo/Platform/OCR.swift（参照）`

验收：

- 丢弃过期结果有测试
- 无权限时不弹系统框

验证：cargo test；真机走查 §5

<a id="p1-34"></a>

#### P1-34 平台：朗读

依赖：P1-10 · agent 可独立完成：是 · 触发发版：否 · 规模：S

T2 / T5：用 AVSpeechSynthesizer 实现朗读，按 §11 第 6 条建议可用 Swift 桥接，否则用 objc2。发音人选择用 P1-10 的规则。供浮窗的朗读按钮和词卡发音使用，入口按 Capabilities.speak 显隐。

改动：`apps/desktop/src/platform/macos/speech.rs`；`apps/macos/Sources/Umuo/Platform/Speech.swift（参照）`

验收：

- 发音人挑选走 P1-10
- 停止与重复朗读的行为与现版本一致

验证：cargo test；SpeechSelfTest 的对应项进 P1-56

<a id="p1-35"></a>

#### P1-35 平台：录音与电平

依赖：P1-14, P1-21 · agent 可独立完成：是 · 触发发版：否 · 规模：M

V3：
- 用 AVAudioEngine 或 cpal 录音（§4 待定，默认 cpal），跟随系统默认输入，16 kHz 单声道；
- 计算 RMS 电平，供波形胶囊使用（VoiceLevel）；
- 临时音频文件权限 0600，录音结束或取消即删除，启动时清扫（规则用 P1-14）；
- 麦克风权限只在用户发起时请求。
移植 SystemVoiceRecorderTests。

改动：`apps/desktop/src/platform/macos/audio.rs`；`apps/macos/Sources/Umuo/Voice/SystemVoiceRecorder.swift（参照）`；`apps/macos/Sources/Umuo/Voice/VoiceLevel.swift（参照）`；`apps/macos/Sources/Umuo/Voice/VoiceAudioFiles.swift（参照）`；`apps/macos/Tests/UmuoTests/VoiceTests.swift`

验收：

- SystemVoiceRecorderTests 的用例通过
- 临时文件权限为 0600

验证：cargo test；真机走查 §6

<a id="p1-36"></a>

#### P1-36 兼容：麦克风设备选择 voiceInputDevice 迁移

依赖：P1-35 · agent 可独立完成：是 · 触发发版：否 · 规模：S

依据 §4：已保存的 voiceInputDevice 是 CoreAudio UID。如果录音改用 cpal，就把 UID 映射到 cpal 设备；映射不到时回落到默认设备，并在设置里提示。除非用户重新选择，否则不改写已存的值。如果 P1-35 仍用 AVAudioEngine，本任务只做校验与回落。

改动：`apps/desktop/src/platform/macos/audio_devices.rs`；`apps/macos/Sources/Umuo/Voice/Microphones.swift（参照）`

验收：

- 已存 UID 映射成功与回落两种情况都有测试
- 已存的值没有被改写

验证：cargo test

<a id="p1-37"></a>

#### P1-37 平台：本地转写（transcribe-cpp 源码构建，Metal）与 V1 评测工具去处

依赖：P1-14 · agent 可独立完成：是 · 触发发版：否 · 规模：L

V1 / V2：
- 用 crates.io 的 transcribe-cpp 0.4.1 从源码构建，替代预编译的 xcframework，开启 Metal；
- mmap 加载、串行推理，空闲 300 秒卸载（计时来自 P1-14）；
- 分发构建设 GGML_NATIVE=OFF；
- 记录 .dmg 体积与构建时长的变化，这会影响判据 7 的 .dmg ≤ 30 MB。
V1 的证据 scripts/asr-runner.swift 依赖即将删除的 xcframework，改写为 apps/desktop 的 cargo example（调用 Rust 转写）；scripts/asr-eval.ts 照常可用。

改动：`apps/desktop/Cargo.toml`；`apps/desktop/src/platform/macos/transcriber.rs`；`apps/desktop/examples/asr_runner.rs（新）`；`apps/macos/Sources/Umuo/Voice/LocalTranscriber.swift（参照）`；`scripts/asr-runner.swift（被替代，阶段 2 删除）`；`scripts/asr-eval.ts（只读）`

验收：

- 4 份 GGUF 权重的转写结果与现版本一致（用 asr-eval 对比）
- .dmg 体积变化写进方案
- CI 能从源码编出

验证：apps/desktop CI（macOS）；本机跑 asr-eval

<a id="p1-38"></a>

#### P1-38 平台：语音交付到原输入框

依赖：P1-12, P1-25, P1-29 · agent 可独立完成：是 · 触发发版：否 · 规模：M

V6：
- 按键瞬间同步记下 pid 与焦点元素；
- 后台只为这个元素采集窗口、选区范围和文本，超过捕获期限的结果舍弃；
- 交付前把采集到的快照交给 P1-12 决策：可写控件写入 AXSelectedText，无法判定时按决策降级（受控粘贴 P1-29 或只复制）；
- 不合成回车。
移植 FocusedFieldDeliveryTests。

改动：`apps/desktop/src/platform/macos/voice_delivery.rs`；`apps/macos/Sources/Umuo/Voice/VoiceDelivery.swift（平台部分参照）`；`apps/macos/Tests/UmuoTests/VoiceDeliveryTests.swift`

验收：

- FocusedFieldDeliveryTests 的用例在替身上通过
- 终端与只读控件拒绝交付

验证：cargo test；真机走查 §6

<a id="p1-39"></a>

#### P1-39 界面：托盘菜单

依赖：P1-03, P1-05 · agent 可独立完成：是 · 触发发版：否 · 规模：S

B5：按 P0-47 对 rune::Tray 在 macOS 上的结论，实现扁平菜单（Action / Check / Separator，不显示 ⌘, / ⌘Q 标注）；如果 rune::Tray 不行，参考 Hex 的 src/macos_rune/status_item.rs 自写 NSStatusItem。菜单栏图标用实心剪影（Resources 里现有的图标），标题用当前界面语言；入口按 Capabilities 显隐。移植 QuickTests.swift 的 StatusBarTests。

改动：`apps/desktop/src/ui/tray.rs`；`apps/macos/Sources/Umuo/App/StatusBar.swift（参照）`；`apps/macos/Tests/UmuoTests/QuickTests.swift`

参照：anomalyco/hex src/macos_rune/status_item.rs

验收：

- StatusBarTests 的用例通过
- Capabilities 显隐用例（P1-05 框架）通过

验证：cargo test（无窗口元素树）

<a id="p1-40"></a>

#### P1-40 界面：翻译浮窗状态与会话、触发编排

依赖：P1-04, P1-07, P1-25, P1-28 · agent 可独立完成：是 · 触发发版：否 · 规模：L

覆盖 T2、O2、B3（取消、超时、截断提示在界面层的呈现；umuo-core 的传输与分片不变）。
(1) 用 Rust 重写 PanelModel / PanelState 的 reducer 与 PanelSession，直接订阅 umuo-app 的事件通道，不经 PanelStreamSink（§3）。要处理：
- 流式输出、结构化错误键、按请求 id 过滤；
- 取消时静默收尾，可重试；
- OCR 原文编辑后重译（retranslateMode）；
- 词卡分支、多目标语言（extraTargetLangs）；
- 复制后显示「已复制」，替换入口按 plan_replace 显隐。
(2) 移植 PanelController / PanelTriggers 的入口编排：划词、无选区时打开撰写窗并保留来源、PopClip、截图。
移植 PanelStateTests 的全部 suite 与 PanelSessionTests。

改动：`apps/desktop/src/ui/panel/state.rs`；`apps/desktop/src/ui/panel/session.rs`；`apps/desktop/src/triggers.rs`；`apps/macos/Sources/Umuo/Panel/PanelModel.swift（参照）`；`apps/macos/Sources/Umuo/Panel/PanelSession.swift（参照）`；`apps/macos/Sources/Umuo/Panel/PanelController.swift（参照）`；`apps/macos/Sources/Umuo/Panel/PanelTriggers.swift（参照）`；`apps/macos/Tests/UmuoTests/PanelStateTests.swift`；`apps/macos/Tests/UmuoTests/PanelSessionTests.swift`

验收：

- PanelStateTests、PanelSessionTests 的用例通过
- 状态层不依赖 Rune 视图类型

验证：cargo test

<a id="p1-41"></a>

#### P1-41 界面：翻译浮窗视图与词卡（Rune overlay）

依赖：P1-03, P1-27, P1-30, P1-32, P1-34, P1-40 · agent 可独立完成：是 · 触发发版：否 · 规模：L

T2 / T5 / O2：在 P0-02、P0-05、P0-19 原型上实现正式的 PanelView、WordCardView、PanelWindow。
- 极简阅读面：原文用次要色，译文加粗；原文超过三行时可展开。
- 右上角放朗读、替换、复制、钉住，其余功能进右键菜单。
- 顶部可拖动、四边可缩放；每次显示时同步保存的布局。
- 显示在他人全屏 Space 之上，不抢焦点。
- 错误显示为警告符号 + 文字 + 重试。
- OCR 原文可编辑，编辑后出现重译按钮；输入法组字中按 Esc 只取消组字。
- system_material 玻璃按 P0 结论使用或回落。
- 定位用 P1-27 + P1-07。
用无窗口快照替代 PanelLayoutSelfTest / PanelSelfTest，覆盖四语言最小尺寸、长原文、长提示、流式更新。

改动：`apps/desktop/src/ui/panel/view.rs`；`apps/desktop/src/ui/panel/word_card.rs`；`apps/macos/Sources/Umuo/Panel/PanelView.swift（参照）`；`apps/macos/Sources/Umuo/Panel/WordCardView.swift（参照）`；`apps/macos/Sources/Umuo/Panel/PanelWindow.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/PanelLayoutSelfTest.swift（替代）`；`apps/macos/Sources/Umuo/SelfTest/PanelSelfTest.swift（替代）`

验收：

- 无窗口快照覆盖 PanelLayoutSelfTest 的全部场景
- 所有按钮都带辅助功能标签

验证：cargo test（无窗口快照）；dev 构建本机冒烟

<a id="p1-42"></a>

#### P1-42 界面：撰写窗

依赖：P1-03, P1-06, P1-29 · agent 可独立完成：是 · 触发发版：否 · 规模：M

T3：在 P0-04 的非激活撰写窗原型上实现正式视图：
- 源语言与目标语言选择；
- 自动翻译开关与「翻译」按钮（⌘T）；
- 复制，以及复制并粘贴（⌘⇧↩，经 P1-29）；
- 译文截断时拒绝交付；
- 输入法候选窗位置正确。
调度用 P1-06。移植 ComposeSessionTests 的视图模型部分。

改动：`apps/desktop/src/ui/compose/`；`apps/macos/Sources/Umuo/Compose/ComposeView.swift（参照）`；`apps/macos/Sources/Umuo/Compose/ComposeController.swift（参照）`；`apps/macos/Sources/Umuo/Compose/ComposeWindow.swift（参照）`；`apps/macos/Tests/UmuoTests/ComposeTests.swift`

验收：

- 无窗口快照与元素树测试通过
- 截断时粘回按钮与快捷键都拒绝

验证：cargo test；真机走查 §4

<a id="p1-43"></a>

#### P1-43 界面：语音会话编排

依赖：P1-12, P1-14, P1-30, P1-31, P1-35, P1-38 · agent 可独立完成：是 · 触发发版：否 · 规模：L

覆盖 V3、V4（按会话号隔离旧结果）、V5、V7。把 VoiceController 的副作用编排直接接到 umuo-app 的 voice_session 状态机上，不经 FFI。流程：
1. 按键 → 录音（P1-35）；
2. 模型下载 / 加载（P1-14、转写器 trait）；
3. 转写；
4. start_voice 后处理：整理或翻译，由按下的键决定；
5. 交付（P1-38）。
其他要求：
- Esc 分阶段取消；
- 失败时保留转写结果，可复制、可重试，不交付也不记历史；
- 成功时写入 voice 场景的历史。
转写器经 trait 注入，测试和第二止损点可以用替身，不必等 P1-37 完成。移植 VoiceControllerTests。

改动：`apps/desktop/src/voice/controller.rs`；`apps/macos/Sources/Umuo/Voice/VoiceController.swift（参照）`；`apps/macos/Sources/Umuo/Voice/VoicePostProcessor.swift（参照）`；`apps/macos/Tests/UmuoTests/VoiceTests.swift`

验收：

- VoiceControllerTests 的用例在替身上通过
- 迟到的事件按会话号隔离

验证：cargo test

<a id="p1-44"></a>

#### P1-44 界面：语音浮层

依赖：P1-03, P1-43 · agent 可独立完成：是 · 触发发版：否 · 规模：M

用 Rune overlay 实现 VoicePanel：
- 底部居中的波形胶囊（RMS）和处理中状态；
- 结果与出错时展开成卡片，可复制、可重试；
- 模型下载进度显示容量与百分比，区分「隐藏进度」与「取消下载」；
- 不抢焦点，显示在他人全屏 Space 之上（判据 1 已在 P0 实测）。
用无窗口快照替代 VoicePanel.layout 与 VoiceSelfTest 的布局部分。

改动：`apps/desktop/src/ui/voice_panel.rs`；`apps/macos/Sources/Umuo/Voice/VoicePanel.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/VoiceSelfTest.swift（替代布局部分）`

验收：

- 长结果撑开窗口的快照测试通过
- 下载进度在四种语言下都不越界

验证：cargo test（无窗口快照）

<a id="p1-45"></a>

#### P1-45 外观与无障碍：三种外观、增强对比度、减少动态效果、读屏标注

依赖：P1-41, P1-42, P1-44 · agent 可独立完成：是 · 触发发版：否 · 规模：M

B6：
- ThemeChoice 三选（跟随系统、浅色、深色），统一一个入口；
- 响应增强对比度与减少动态效果；
- 三个浮层的元素都有辅助功能角色与标签；
- 复制成功等状态变化有读屏播报，用当前界面语言。
移植 RulesTests 的 ThemeTests。本任务也为第二止损点的 VoiceOver 走查做准备。

改动：`apps/desktop/src/theme.rs`；`apps/desktop/src/ui/a11y.rs`；`apps/macos/Sources/Umuo/Theme/Theme.swift（参照）`；`apps/macos/Tests/UmuoTests/RulesTests.swift`

验收：

- ThemeTests 的用例通过
- 元素树测试断言三个浮层的每个可交互元素都有标签

验证：cargo test

<a id="p1-46"></a>

#### P1-46 真机：第二止损点 VoiceOver、增强对比度、减少动态效果走查

依赖：P1-45 · agent 可独立完成：否 · 触发发版：否 · 规模：S

§7 阶段 1 第 3 条：在 macOS 26 真机上用 dev 身份包，对翻译浮窗、撰写窗、语音浮层做三项走查：
- VoiceOver：能读正文、按钮可达、状态有播报；
- 增强对比度；
- 减少动态效果。
对照 PM1-09 的基线，逐项记录结果。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果节）`

验收：

- 三个浮层逐项记录通过 / 不通过及现象

验证：真机走查（macOS 26，VoiceOver）

<a id="p1-47"></a>

#### P1-47 第二止损点判断（VoiceOver 与 Rune 本地补丁数）

依赖：P1-46, PM1-11 · agent 可独立完成：否 · 触发发版：否 · 规模：S

§7 阶段 1 第 3 条的显式关口。出现以下任一情况，就停在方案 A：
- VoiceOver 走查（P1-46）不通过；
- 为绕过 Rune 缺陷打的本地 [patch] 补丁数，超过 PM1-11 定下的 §11 第 3 条数字。
停在方案 A 时，已下沉到 umuo-app 的规则保留，Rune 外壳作废。补丁数用 P0-01 的补丁清单与 pin 检查统计。结论写回方案 §7 / §9。设置、历史、引导、快捷面板的任务都依赖本关口。

改动：`docs/CROSS-PLATFORM.md（§7、§9 结论）`

验收：

- 给出 go / stop 结论与依据
- 补丁清单逐条列出原因

验证：维护者决定

<a id="p1-48"></a>

#### P1-48 界面：设置状态与后端

依赖：P1-11, P1-17, P1-47 · agent 可独立完成：是 · 触发发版：否 · 规模：L

B1 / B2：用 Rust 重写 SettingsModel 与 SettingsBackend，包括：
- 读取当前设置；改了就存（P1-11 的队列），只提交 patch；
- Key 状态分三种：已配置、未配置、读不出；
- 拉取模型列表；Ollama 本地与 Cloud 共用一个入口；自定义端点；试译；
- 配置导入预览与导出，导出时移除地址里内嵌的凭据；
- 快捷键编辑器的状态。
移植 SettingsModelTests 的 SettingsModelTests、HotkeyEditorTests、SettingsEditorsTests。

改动：`apps/desktop/src/ui/settings/model.rs`；`apps/macos/Sources/Umuo/Settings/SettingsModel.swift（参照）`；`apps/macos/Sources/Umuo/Settings/SettingsBackend.swift（参照）`；`apps/macos/Tests/UmuoTests/SettingsModelTests.swift`

验收：

- 迁移用例通过
- Key 永远不回显到界面状态

验证：cargo test（替身 Keychain、本地桩端点）

<a id="p1-49"></a>

#### P1-49 界面：设置窗口与通用、翻译、引擎三页

依赖：P1-16, P1-48 · agent 可独立完成：是 · 触发发版：否 · 规模：L

B1 / B6：用 Rune 视图实现设置窗口的侧栏和三页，窗口默认 820×600，侧栏与详情的语言保持同步。
- 通用页：界面语言、外观、开机自启（P1-16）、目标语言；
- 翻译页：第二目标语言、取词黑名单、各动作的键位展示；
- 引擎页：供应商、Key 行与申请链接、「授权读取」、模型选择、Ollama、自定义端点、试译、导入导出。
移植 SettingsRulesTests 的 SettingsTabsTests，以及 SettingsModelTests 的 SettingsViewRenderTests 与 SettingsPaneLocalizationTests（改为无窗口快照）。

改动：`apps/desktop/src/ui/settings/`；`apps/macos/Sources/Umuo/Settings/SettingsView.swift（参照）`；`apps/macos/Sources/Umuo/Settings/SettingsUI.swift（参照）`；`apps/macos/Sources/Umuo/Settings/SettingsTabs.swift（参照）`；`apps/macos/Sources/Umuo/Settings/SettingsWindow.swift（参照）`；`apps/macos/Sources/Umuo/Settings/Pages/GeneralPage.swift（参照）`；`apps/macos/Sources/Umuo/Settings/Pages/TranslatePage.swift（参照）`；`apps/macos/Sources/Umuo/Settings/Pages/EnginePage.swift（参照）`

验收：

- 每一页在九种语言下都能画出无窗口快照
- Capabilities 关闭的入口不出现

验证：cargo test（无窗口快照）

<a id="p1-50"></a>

#### P1-50 界面：设置高级、权限、关于三页与快捷键录制器

依赖：P1-08, P1-21, P1-24, P1-30, P1-31, P1-48 · agent 可独立完成：是 · 触发发版：否 · 规模：M

实现以下页面与组件：
- 高级页；
- 权限页：显示 P1-21 的权限状态，提供请求入口和「开关亮着但不可用」提示；
- 关于页：版本号与检查更新（P1-24）；
- 快捷键录制器：录键期间挂起全局快捷键、逐键清空、连按修饰键录制，冲突提示用 P1-08。

改动：`apps/desktop/src/ui/settings/advanced.rs`；`apps/desktop/src/ui/settings/permissions.rs`；`apps/desktop/src/ui/settings/about.rs`；`apps/desktop/src/ui/settings/hotkey_recorder.rs`；`apps/macos/Sources/Umuo/Settings/Pages/AdvancedPage.swift（参照）`；`apps/macos/Sources/Umuo/Settings/Pages/PermissionsPage.swift（参照）`；`apps/macos/Sources/Umuo/Settings/Pages/AboutPage.swift（参照）`

验收：

- 录键期间挂起全局快捷键有测试
- 冲突提示文案九种语言齐全

验证：cargo test

<a id="p1-51"></a>

#### P1-51 界面：历史窗口

依赖：P1-19, P1-47 · agent 可独立完成：是 · 触发发版：否 · 规模：M

B4：用 Rust 重写 HistoryModel（直接用 umuo-store / umuo-app::history），加上 Rune 视图：
- 搜索带防抖；
- 删除、清空（需确认，回车为取消）、复制、再次编辑；
- 关闭记录的开关；
- 场景标签与时间格式（HistoryFormat）。
旧收藏数据只保留，不展示。移植 HistoryTests 的四个 suite。

改动：`apps/desktop/src/ui/history.rs`；`apps/macos/Sources/Umuo/History/HistoryModel.swift（参照）`；`apps/macos/Sources/Umuo/History/HistoryView.swift（参照）`；`apps/macos/Sources/Umuo/History/HistoryWindow.swift（参照）`；`apps/macos/Sources/Umuo/History/HistoryFormat.swift（参照）`；`apps/macos/Tests/UmuoTests/HistoryTests.swift`

验收：

- HistoryTests 的用例通过
- 用 P1-19 的 fixture 打开旧库能正常显示

验证：cargo test

<a id="p1-52"></a>

#### P1-52 界面：首次引导状态

依赖：P1-21, P1-47, P1-48 · agent 可独立完成：是 · 触发发版：否 · 规模：M

B5：用 Rust 重写 OnboardingModel 与 Onboarding：
- 五步流程；
- 欢迎页列出读、写、看、说四项能力及当前键位；
- 语言步；
- 模型步：挑选本机模型，选 Ollama 本地时隐藏 Key 行；
- 权限步自动刷新（P1-21）；
- 可以重新开始；
- 首次引导自动弹出的规则。
移植 OnboardingModelTests（含 PickLocalTests）、RulesTests 的 OnboardingTests 与 QuickTests 的 OnboardingLaunchTests。

改动：`apps/desktop/src/ui/onboarding/model.rs`；`apps/macos/Sources/Umuo/Onboarding/OnboardingModel.swift（参照）`；`apps/macos/Sources/Umuo/Onboarding/Onboarding.swift（参照）`；`apps/macos/Tests/UmuoTests/OnboardingModelTests.swift`；`apps/macos/Tests/UmuoTests/RulesTests.swift`；`apps/macos/Tests/UmuoTests/QuickTests.swift`

验收：

- 迁移用例通过
- 权限步按 Capabilities.permissions 显隐

验证：cargo test

<a id="p1-53"></a>

#### P1-53 界面：首次引导视图

依赖：P1-49, P1-52 · agent 可独立完成：是 · 触发发版：否 · 规模：M

用 Rune 视图实现五步引导窗口，文案与设置页一致，语音键位与权限步按 Capabilities 显隐。

改动：`apps/desktop/src/ui/onboarding/view.rs`；`apps/macos/Sources/Umuo/Onboarding/OnboardingView.swift（参照）`；`apps/macos/Sources/Umuo/Onboarding/OnboardingWindow.swift（参照）`

验收：

- 五步在九种语言下都有无窗口快照
- Capabilities 显隐用例通过

验证：cargo test（无窗口快照）

<a id="p1-54"></a>

#### P1-54 界面：快捷面板

依赖：P1-05, P1-47 · agent 可独立完成：是 · 触发发版：否 · 规模：M

B5：用 Rust 重写 QuickModel，加上 Rune 视图（替代 QuickPanel / QuickView）。四个活跃动作分组显示，入口按 Capabilities 显隐。移植 QuickTests 的 QuickModelTests。

改动：`apps/desktop/src/ui/quick.rs`；`apps/macos/Sources/Umuo/Quick/QuickModel.swift（参照）`；`apps/macos/Sources/Umuo/Quick/QuickPanel.swift（参照）`；`apps/macos/Sources/Umuo/Quick/QuickView.swift（参照）`；`apps/macos/Tests/UmuoTests/QuickTests.swift`

验收：

- QuickModelTests 的用例通过
- 退役动作不出现

验证：cargo test

<a id="p1-55"></a>

#### P1-55 静态界面预览参数（--preview-* 系列）

依赖：P1-41, P1-42, P1-44, P1-49 · agent 可独立完成：是 · 触发发版：否 · 规模：M

§8：实现 --preview-ui 系列参数（--preview-window、--preview-voice、--preview-dark、--preview-locale、--preview-ocr），替代 SelfTest/UIPreview.swift。预览用内存里的假设置，不访问用户配置、Keychain 或供应商。走查手册的「静态界面预览」一节（P1-02）按此改写。

改动：`apps/desktop/src/preview.rs`；`apps/macos/Sources/Umuo/SelfTest/UIPreview.swift（参照）`

验收：

- 每个参数都能单独启动预览
- 预览进程不读写配置目录（测试断言）

验证：cargo test；本机启动预览

<a id="p1-56"></a>

#### P1-56 包内 --selftest 平台探针与 apps/desktop verify 子集

依赖：P1-17, P1-23, P1-30, P1-33, P1-34, PM1-08 · agent 可独立完成：是 · 触发发版：否 · 规模：M

这是 §8 两层自检中的第二层。发行包不开 Rune 的 tooling feature，改由 umuo 自己的 --selftest 入口调用 rune::tooling::headless_run（API 先核实）。

自检对已签名的正式组装包（P1-23 的 bundle-macos.sh 产物）运行，覆盖：
- 真实凭据读取；
- Host 回调；
- 快捷键注册；
- 截图权限；
- 朗读；
- 设置目录（以 /Library/Application Support/app.umuo.desktop 结尾）。
无权限的项标记为跳过。对照现 SelfTest/ 下各文件（SelfTest、DataSelfTest、EngineSelfTest、HostSelfTest、HotkeySelfTest、SelectionSelfTest、SettingsSelfTest、SpeechSelfTest、CaptureSelfTest、VoiceSelfTest），逐项写明去处。

接入 verify：
- apps/desktop 的检查（cargo test、无窗口快照、--selftest）汇总在 apps/desktop/scripts/verify.sh。本任务只改 apps/desktop 内的脚本，不改根 package.json。
- 根 package.json 的 verify:desktop 及其接入根 verify 由 PM1-08 完成。PM1-08 改根 package.json，命中 release.yml 的触发路径，因此不单独合入，与 P1-06 至 P1-16 那一批规则下沉一起攒批，随阶段 1 期间下一次正常客户端发版合入 main。
- 本任务要等 PM1-08 已合入（不只是 PR 就绪）才算完成，所以 depends_on 含 PM1-08。

改动：`apps/desktop/src/selftest/`；`apps/desktop/scripts/verify.sh`；`apps/macos/Sources/Umuo/SelfTest/SelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/DataSelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/EngineSelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/HostSelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/HotkeySelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/SelectionSelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/SettingsSelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/SpeechSelfTest.swift（参照）`；`apps/macos/Sources/Umuo/SelfTest/CaptureSelfTest.swift（参照）`

验收：

- 自检项逐一对照现 SelfTest，去处写进 P1-01 的对照表
- ad-hoc 组装包上的自检通过（权限项跳过）
- main 上根 package.json 的 verify 已经调用 verify:desktop（PM1-08 已随规则下沉批次合入），并且 bun run verify 能跑到 apps/desktop/scripts/verify.sh

验证：在 main 上跑 bun run verify，其中包含 apps/desktop 子集；apps/desktop CI 保持绿色

<a id="p1-57"></a>

#### P1-57 真机：覆盖安装兼容演练（多供应商 Key、TCC、LaunchAgent、数据）

依赖：P1-16, P1-18, P1-19, P1-21, P1-23, P1-24 · agent 可独立完成：否 · 触发发版：否 · 规模：M

§7 阶段 1 的退出条件。沿用 P0-30 的测试账户与步骤。
准备：用现正式版存两个以上供应商的 Key，开着开机自启，四项权限都已授予。
覆盖安装：用正式自签名证书签的 Rune 组装包覆盖安装，经测试 feed 的 Sparkle 和手动替换各做一次。
验证：
- 经过一次授权后，逐个读取 Key，改写、删除其中一个，其余不受影响；
- 重新授权提示只出现一次；
- settings.json 与 history.db 正常；
- 四项 TCC 用实际功能验证：⌃⌃ 划词、原地替换、截图翻译、语音；
- LaunchAgent 仍指向可执行文件，登录后只起一个实例。
结果写进 B2、B7。经测试 feed 的 Sparkle 覆盖安装结果，同时作为 R1 的阶段 1 证据写进 R1；R2 的正式 N → N+1 证据由阶段 2 的 P2-21 补。

改动：`docs/PRD-CONFORMANCE.md（B2、B7、R1 测试 feed 证据）`；`docs/release/NATIVE-WALKTHROUGH.md（结果节）`

验收：

- 多个供应商 Key 的读、改、删互不影响
- 四项 TCC 实测有效
- LaunchAgent 有效
- 测试 feed 上的 Sparkle 覆盖安装结果已记入 R1

验证：真机（macOS 26，测试账户，正式自签名证书）

<a id="p1-58"></a>

#### P1-58 真机：PopClip 冷启动与非 PopClip 来源被忽略

依赖：P1-22, P1-23 · agent 可独立完成：否 · 触发发版：否 · 规模：S

§7 阶段 1 的退出条件，验证三项：
- umuo 未运行时，用 PopClip 发送 translate，能冷启动并翻译；
- 终端执行 open 'umuo://translate?text=x' 被忽略，且不读 Key；
- 等待 Start 期间 Esc 可以取消。
结果写进 T6。

改动：`docs/PRD-CONFORMANCE.md（T6）`

验收：

- 三项结果都有记录

验证：真机（macOS 26，装 PopClip）

<a id="p1-59"></a>

#### P1-59 真机：九语言切换、回落英文与读屏播报

依赖：P1-39, P1-45, P1-49 · agent 可独立完成：否 · 触发发版：否 · 规模：S

§7 阶段 1 的退出条件，验证三项：
- 运行时切换九种界面语言，菜单栏、设置、浮窗、引导的文本随之切换；
- 系统语言不在九种内时回落英文；
- VoiceOver 播报用当前语言。
结果写进 B6。

改动：`docs/PRD-CONFORMANCE.md（B6）`

验收：

- 九种语言逐一记录
- 回落与播报通过

验证：真机（macOS 26，VoiceOver）

<a id="p1-60"></a>

#### P1-60 真机：Rune 版全量走查与基线对比（macOS 26 全量 + macOS 14 复跑）

依赖：P1-02, P1-50, P1-51, P1-53, P1-54, P1-55, P1-56, P1-37, P1-36 · agent 可独立完成：否 · 触发发版：否 · 规模：L

按 P1-02 改写后的 NATIVE-WALKTHROUGH，对 Rune 组装包做全量走查（快速走查 A–D 与 §1–§8），并与 PM1-09 的 SwiftUI 基线逐项对比，退步项逐条列出，供维护者确认。
- macOS 14：至少复跑快速走查与 §2、§5、§6、§8（按 §11 第 2 条结论）。
- 性能：release 包四项（空闲 phys_footprint、空闲 CPU、.dmg 体积、冷启动到能响应快捷键），对比 PM1-05 基线与 PM1-11 阈值。这也是 R4 的证据。
可以按走查章节分多次执行。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果节）`；`docs/CROSS-PLATFORM.md（性能对比）`

验收：

- 每条走查项都有通过 / 不通过 / 退步记录
- 退步清单完整
- 四项性能都有数字

验证：真机（macOS 26 与 macOS 14，release 包）

<a id="p1-61"></a>

#### P1-61 验收清单与测试对照表结案

依赖：P1-15, P1-23, P1-24, P1-39, P1-43, P1-50, P1-51, P1-53, P1-54, P1-56, P1-57, P1-58, P1-59, P1-60 · agent 可独立完成：是 · 触发发版：否 · 规模：M

汇总自动测试与真机证据，在 PRD-CONFORMANCE 中逐项补齐：
- T1–T6、O1–O3、V1–V7、B1–B7：每条补上 Rune 版实现证据，指向具体 Rust 文件与测试。
- R1：记组装与测试 feed 上的证据，即 P1-23 的组装与 Info.plist 差分、P1-24 的 Sparkle 接入与测试 feed 冒烟、P1-57 经测试 feed 的覆盖安装。release.yml 与正式 appcast 链路注明「阶段 2 P2-21 补证」。
- R2（正式密钥、GitHub Releases 分发、N → N+1 更新）：注明「阶段 2 P2-21 补证」，阶段 1 不要求证据。
- C5–C7（开源与官网）与客户端迁移无关，注明不适用；R3（Developer ID 暂缓）注明不适用；R4（性能）指向 P1-60；R5（分发渠道）注明在阶段 2 以后。
- P1-01 对照表：每个 suite 标注已移植、由某个 Rust 测试覆盖或作废，用例总数的变化写明原因。
- 核对阶段内每次 SwiftUI 缺陷修复是否都按 P1-01 的约定检查过已下沉规则，并记录结果。
阶段 2 的 P2-28 需在验收里加上 R1、R2 的正式证据（属阶段 2 修补，这里只作交接说明）。

改动：`docs/PRD-CONFORMANCE.md`；`docs/desktop/TEST-MIGRATION.md`

验收：

- T、O、V、B 系列的每个能力编号都有 Rune 证据
- R1 有组装与测试 feed 上的证据（P1-23、P1-24、P1-57），R2 标为「阶段 2 P2-21 补证」
- C5–C7、R3、R5 有不适用说明，R4 指向 P1-60
- 对照表没有未结项

验证：文档审阅

<a id="p1-62"></a>

#### P1-62 阶段 1 出口 / 止损判断

依赖：P1-47, P1-61, PM1-05, PM1-09 · agent 可独立完成：否 · 触发发版：否 · 规模：S

汇总 §7 阶段 1 的退出条件：
- 验收清单每项都有实现证据（P1-61）：R1 只要求组装与测试 feed 上的证据，R2 由阶段 2 的 P2-21 补证，不作为本阶段的阻断项；
- 测试对照表结案；
- SwiftUI 只修缺陷的约定已执行（P1-01）；
- 走查对比与退步项经维护者逐条确认接受（P1-60）；
- 语言切换、回落英文、读屏通过（P1-59）；
- 多供应商 Key 升级通过（P1-57）；
- PopClip 冷启动能翻译，终端 open 被忽略（P1-58）；
- 根 verify 已包含 apps/desktop 的检查（P1-56、PM1-08 已合入）。
放弃判据，出现任一即停：
- 第二止损点（P1-47）未通过；
- 退步项维护者不接受，且无法在 Rune 内修复；
- 本地 Rune 补丁数，或「连续 N 周无法升级 rev 且有阻断缺陷」，超过 §11 第 3 条的数字；
- 性能超出 PM1-11 的阈值。
go 则进入阶段 2；stop 则回到方案 A，保留已下沉的 umuo-app 规则。结论写回方案 §7。

改动：`docs/CROSS-PLATFORM.md（§7 结论）`

验收：

- 给出 go / stop 结论与逐条依据

验证：维护者决定

<a id="p2"></a>

## 阶段 2 macOS 切换

阶段 2 macOS 切换：在 apps/desktop 的 Rune 版已完成阶段 1 对齐并通过第二止损点（P1-62）之后，先用测试 feed 和正式签名身份走通三段 Sparkle 升级演练：SwiftUI N → Rune N+1、Rune N+1 → Rune N+2、Rune N+1 → 版本号更高的 SwiftUI（回滚）。同时完成自启、数据、Keychain、TCC 的兼容验收。然后把发版管线切到 Rune 版，公开发布首个 Rune 版。观察期满且没有阻断缺陷后，删除 apps/macos、umuo-ffi、umuo-bindgen，并清理管线与文档。发版资产（Info.plist、证书、权利、图标、sign_update、appcast 生成、许可声明）在删除前都要迁到不依赖 apps/macos 的位置。dry-run 要用的 appcast 生成和许可声明入口放在 apps/desktop/scripts/，不在发版触发路径里，演练不必等正常发版。依据 docs/CROSS-PLATFORM.md §6、§7 阶段 2、§9、§10。

**出口条件**

- 首个 Rune 版公开发布前，三段升级演练（SwiftUI N → Rune N+1、Rune N+1 → Rune N+2、Rune N+1 → 版本号更高的 SwiftUI）都已在真机上走通，用的是正式自签名证书、正式 Sparkle 私钥和测试 feed，结果表写进 RELEASE.md
- 升级后 settings.json、history.db、多个供应商的 Keychain Key（读、改、删）、四项 TCC 权限（按实际功能验证）、LaunchAgent（开关显示为开、登录后只启动一个实例、关闭后删除 plist）全部保留；Rune 包的 codesign -d -r- 与现正式包逐字相同（P2-09 记录这份比对）
- release.yml 改为构建 Rune 版：附件名和两个 feed 地址不变，保留 client=swiftui 回滚通道，Windows、Linux 的路径已排除，Windows 或 Linux job 失败不挡 macOS 发版；发布后的 feed 冒烟检查通过
- 观察期按 PM1-11 定的时长跑满：期间没有阻断缺陷和升级问题，并且至少经公开 feed 完成过一次 Rune → Rune 线上更新
- apps/macos、crates/umuo-ffi、crates/umuo-bindgen 已删除；sign_update、Sparkle.framework、签名证书、Info.plist、appcast 生成、许可声明的来源都不依赖被删目录；CI、release.yml、根 package.json 的 verify 都是绿色
- AGENTS.md、ARCHITECTURE.md、PRD、PRD-CONFORMANCE 证据、RELEASE.md、NATIVE-WALKTHROUGH.md、README 及八个译本已改为 Rune 版

| 编号 | 任务 | 依赖 | agent | 发版 | 规模 |
| --- | --- | --- | --- | --- | --- |
| [P2-01](#p2-01) | 阶段 2 开工确认：冻结首个 Rune 版候选并落定 §11 相关数值 | P1-62, PM1-11 | 否 | 否 | S |
| [P2-02](#p2-02) | 兼容：打包资产以 apps/desktop/packaging 为唯一来源 | P2-01 | 是 | 否 | S |
| [P2-03](#p2-03) | Rune 版 appcast 生成入口放在 apps/desktop/scripts（不进发版触发路径） | P2-01, P0-22 | 是 | 否 | S |
| [P2-04](#p2-04) | 兼容：appcast minimumSystemVersion 与 Rune 版 LSMinimumSystemVersion 一致 | P2-01, P2-03 | 是 | 否 | S |
| [P2-05](#p2-05) | 随包许可声明以 umuo-desktop 为根生成（放在 apps/desktop/scripts） | P2-01 | 是 | 否 | M |
| [P2-06](#p2-06) | 兼容：观察期数据降级守卫（冻结 history.db 迁移、settings.json 回环） | P2-01 | 是 | 否 | M |
| [P2-07](#p2-07) | Rune 版签名打包 dry-run 工作流（不发布） | P2-02, P2-03, P2-05, PM1-02 | 是 | 否 | M |
| [P2-08](#p2-08) | 测试 feed 与三段演练手册定稿 | P2-01, P0-29, PM1-06 | 是 | 否 | S |
| [P2-09](#p2-09) | 真机：演练一 SwiftUI N → Rune N+1 经 Sparkle 升级（含指定要求比对） | P2-04, P2-06, P2-07, P2-08, PM1-10 | 否 | 否 | M |
| [P2-10](#p2-10) | 兼容（演练一）：配置目录、settings.json、history.db 保留 | P2-09 | 否 | 否 | S |
| [P2-11](#p2-11) | 兼容（演练一）：多个供应商 Key 的读、改、删与重新授权提示 | P2-09, P1-18 | 否 | 否 | S |
| [P2-12](#p2-12) | 兼容（演练一）：四项 TCC 权限按实际功能验证 | P2-09, P1-21 | 否 | 否 | S |
| [P2-13](#p2-13) | 兼容：LaunchAgent 开机自启升级验收 | P2-09, P1-16 | 否 | 否 | M |
| [P2-14](#p2-14) | 兼容（演练一）：Sparkle 偏好与 umuo:// 处理器延续 | P2-09, P1-24, P1-58 | 否 | 否 | S |
| [P2-15](#p2-15) | 真机：演练二 Rune N+1 → Rune N+2 经 Sparkle 升级 | P2-09 | 否 | 否 | M |
| [P2-16](#p2-16) | 真机：演练三 Rune N+1 → 版本号更高的 SwiftUI 版（回滚） | P2-06, P2-09 | 否 | 否 | M |
| [P2-17](#p2-17) | 观察期回滚手册 | P2-16 | 是 | 否 | S |
| [P2-18](#p2-18) | 首个 Rune 版的更新说明 | P2-04, P2-11, P2-12, P2-13 | 是 | 否 | S |
| [P2-19](#p2-19) | 兼容：发布后的 feed 冒烟检查 | P2-03 | 是 | 是 | S |
| [P2-20](#p2-20) | 切换 PR：发版管线改为发 Rune 版（首个 Rune 版公开发布） | P2-02, P2-03, P2-04, P2-05, P2-07, P2-10, P2-11, P2-12, P2-13, P2-14, P2-15, P2-16, P2-17, P2-18, P2-19, P2-24, PM1-02, PM1-08, PM1-07 | 是 | 是 | L |
| [P2-21](#p2-21) | 真机：首个 Rune 版公开发布后经公开 feed 升级确认 | P2-20 | 否 | 否 | S |
| [P2-22](#p2-22) | 观察期：线上 Rune → Rune 更新与问题台账 | P2-21, P2-17 | 否 | 否 | M |
| [P2-23](#p2-23) | 清点 umuo-ffi 测试的去处，改写 umuo-app 中提到 FFI/SwiftUI 的注释 | P2-01, P1-15 | 是 | 是 | M |
| [P2-24](#p2-24) | 删除前改指：签名导入、PopClip 等对 apps/macos 的引用 | P2-02 | 是 | 是 | S |
| [P2-25](#p2-25) | 观察期结束 / 删除前止损判断 | P2-22, P2-23 | 否 | 否 | S |
| [P2-26](#p2-26) | 删除 SwiftUI 客户端、umuo-ffi、umuo-bindgen 并清理管线 | P2-25, P2-23, P2-24, P1-37 | 是 | 是 | L |
| [P2-27](#p2-27) | 开发文档收尾：AGENTS、架构、发布手册、走查手册 | P2-26 | 是 | 否 | M |
| [P2-28](#p2-28) | 产品文档收尾：PRD、验收清单证据、README 及八个译本 | P2-26 | 是 | 否 | M |
| [P2-29](#p2-29) | 阶段 2 出口 / 止损判断 | P2-25, P2-26, P2-27, P2-28 | 否 | 否 | S |

**风险**

- 死锁按方案 (a) 解开：dry-run 要用的 appcast 生成（P2-03）、最低版本断言（P2-04）、许可声明（P2-05）都放到 apps/desktop/scripts/，只复用 scripts/sparkle-appcast.ts、scripts/third-party-licenses.ts 已导出的函数，不改这两个文件。代价是观察期内 Rune 和 SwiftUI 各有一条 appcast 与许可生成路径，到 P2-26 才合并；两条路径的输出结构靠 P2-03 的快照测试保持一致
- apps/desktop/scripts 依赖 scripts/*.ts 的导出函数：观察期内若有人改了这些导出（随 SwiftUI 修复版发出），Rune 路径会一起受影响，必须由 apps/desktop CI 跑到
- P2-07 在非发版工作流里使用正式签名证书和 Sparkle 私钥，必须限定从 main 触发并放在需要审批的 environment 里，否则任何分支都能签出正式公钥会接受的更新包
- 三段演练的测试版本号必须高于线上 Latest，又不能占用以后正式版的号段：release.yml 的版本号由运行序号自动生成，演练号段规划错了，以后的正式版可能被拒发或撞号
- P2-20 一次加齐 Windows、Linux 的排除路径：如果阶段 3、4 实际的目录名与这里的约定不同（例如 platform/windows 改了名），排除就会失效，Windows、Linux 的改动会触发 macOS 发版。阶段 3、4 必须沿用这些路径名，不能随意改
- P2-20 的门禁按方案 A 放在 ci.yml，因此在 macOS 上 apps/desktop 的检查会跑两遍（desktop.yml 一遍、ci.yml 一遍），会多占一些 CI 时间
- 首个 Rune 版对自签名用户仍会触发一次 Keychain 重新授权；如果 Rune → Rune 也触发，每次发版都会打扰用户，需要在 P2-15 查清
- 观察期内禁止新增 history.db 迁移（P2-06），这会限制 Rune 版的功能开发；观察期越长，限制持续越久
- P2-26 删除后，回滚到 SwiftUI 要从旧 commit 恢复构建，成本明显上升；删除前的止损判断（P2-25）是最后一个低成本回退点
- 未核实：P0-22、P0-29 是否已经实现 sign_update 新路径与 enclosure 基址覆盖（若已实现，P2-03 只需挪位置并补测试）；scripts/asr-runner.swift 的去处取决于 P1-37 的结论

### 任务详情

<a id="p2-01"></a>

#### P2-01 阶段 2 开工确认：冻结首个 Rune 版候选并落定 §11 相关数值

依赖：P1-62, PM1-11 · agent 可独立完成：否 · 触发发版：否 · 规模：S

维护者确认 P1-62 的结论是 go，然后把以下几项写进 CROSS-PLATFORM.md 和 RELEASE.md。(1) §11 第 2 条最低系统版本：按 P0-48 的结论，建议守住 macOS 14，阶段 0 没过才抬到 15。(2) §11 第 3 条观察期长度：用 PM1-11 已定的数字。(3) §11 第 5 条：按建议保留 Sparkle.framework，自研只作后备。同时选定首个 Rune 版的候选 commit，SwiftUI 版从此只修阻断缺陷（§9）。dry-run 要用的脚本都放在 apps/desktop/scripts/（P2-03、P2-05），不在发版触发路径里，所以不需要为演练专门安排一次 SwiftUI 发版。后续任务用到的最低版本、观察期、Sparkle 来源都以这里的记录为准。

改动：`docs/CROSS-PLATFORM.md`；`docs/release/RELEASE.md`

参照：docs/CROSS-PLATFORM.md §7、§11；P1-62；PM1-11；P0-48

验收：

- CROSS-PLATFORM.md §11 第 2、3、5 条标注已定值和日期
- RELEASE.md 记下首个 Rune 版候选 commit、最低系统版本、观察期天数
- 引用了 P1-62 的 go 结论

验证：文档审阅；维护者签字确认。

<a id="p2-02"></a>

#### P2-02 兼容：打包资产以 apps/desktop/packaging 为唯一来源

依赖：P2-01 · agent 可独立完成：是 · 触发发版：否 · 规模：S

Info.plist、umuo-signing.pem、umuo.entitlements、icon.icns 决定 TCC、Keychain、Sparkle 的身份能否延续，所以单列成兼容任务。P0-23 和 P1-23 组装包时可能已经复制过一份，本任务把 apps/desktop/packaging 定为正式来源。apps/macos/packaging 的原件保留到 P2-26 再删，在此之前加一致性测试：两边的 umuo-signing.pem、icon.icns 字节相同；两份 Info.plist 只允许已登记的差异（例如可执行文件的构建方式），CFBundleIdentifier、SUFeedURL、SUPublicEDKey、CFBundleURLTypes、LSUIElement、CFBundleLocalizations 必须一致。签名指定要求的逐字比对由 P0-24 和 P2-09 负责，本任务不重复。scripts/make-icons.ts 改为输出到 apps/desktop；它不在发版触发路径里，运行时也不再重写 apps/macos 的资源。

改动：`apps/desktop/packaging/`；`apps/desktop/tests/（一致性测试）`；`scripts/make-icons.ts`

参照：apps/macos/packaging/；scripts/make-icons.ts；P0-23；P1-23；docs/CROSS-PLATFORM.md §6

验收：

- apps/desktop/packaging 下四个文件齐全，pem 与 icns 的 SHA-256 与原件一致
- 一致性测试在 apps/desktop 的 CI 中运行，改动任何身份键都会让它失败
- make-icons.ts 输出到 apps/desktop，运行 bun run icons 不改动 apps/macos/**
- 合入后 Release 工作流没有被触发

验证：apps/desktop CI（PM1-02）运行一致性测试；本地运行 bun run icons 后 git status 只出现 apps/desktop 下的变化；合入后在 Actions 页确认 Release 没有运行。

<a id="p2-03"></a>

#### P2-03 Rune 版 appcast 生成入口放在 apps/desktop/scripts（不进发版触发路径）

依赖：P2-01, P0-22 · agent 可独立完成：是 · 触发发版：否 · 规模：S

处理原先的死锁：dry-run（P2-07）要用 appcast 生成，但改 scripts/sparkle-appcast.ts 会触发发版，只能等正常发版时攒批合入。本任务改为新建 apps/desktop/scripts/appcast.ts（含测试），只从 scripts/sparkle-appcast.ts 导入已有的导出项，不改那个文件。新脚本做四件事。(1) 定位 sign_update：先看环境变量；没有就找 P0-22 获取脚本解出的位置，例如 apps/desktop/.sparkle/bin/sign_update。(2) enclosure 基址默认用正式 Releases 地址，可用参数或环境变量改到测试 feed（P0-29 若已有实现就挪到这里）。(3) minimumSystemVersion 读 apps/desktop/packaging/Info.plist 的 LSMinimumSystemVersion。(4) 生成前先用包内 SUPublicEDKey 验签，并导出验签函数，供 P2-19 使用。apps/desktop/** 要到 P2-20 才进 release.yml 的触发路径，所以本任务随时可以合入，不发版。P2-20 之后，Rune 正式版也调用这个脚本；scripts/sparkle-appcast.ts 只服务 client=swiftui 回滚通道，原样保留到 P2-26。依赖 §11 第 5 条（保留 Sparkle）。

改动：`apps/desktop/scripts/appcast.ts`；`apps/desktop/scripts/appcast.test.ts`；`apps/desktop/scripts/verify.sh（接入测试）`

参照：scripts/sparkle-appcast.ts（signToolCandidates、createAppcast、RELEASES 常量）；P0-22；P0-29

验收：

- 在从未构建过 apps/macos 的干净 checkout 里，运行 P0-22 的脚本后，appcast.ts 能找到 sign_update
- 不传覆盖参数时，生成的 appcast 结构与 sparkle-appcast.ts 的输出一致（快照测试）
- 传入测试基址时 enclosure 指向测试 feed，签名仍先用包内 SUPublicEDKey 验过
- git diff 不涉及 scripts/sparkle-appcast.ts；合入后 Release 工作流没有运行

验证：apps/desktop CI（PM1-02）运行 appcast.test.ts；在 CI 的 macOS runner 上从干净 checkout 生成一次。

<a id="p2-04"></a>

#### P2-04 兼容：appcast minimumSystemVersion 与 Rune 版 LSMinimumSystemVersion 一致

依赖：P2-01, P2-03 · agent 可独立完成：是 · 触发发版：否 · 规模：S

scripts/sparkle-appcast.ts 写死 minimumSystemVersion=14.0.0，release.yml 的发布说明写着「macOS 14+」。Rune 版的 appcast 改由 P2-03 的 apps/desktop/scripts/appcast.ts 生成，取值来自 Info.plist。本任务按 P2-01 记录的 §11 第 2 条结论处理。若守住 14：只加测试，锁定 appcast 值等于 apps/desktop/packaging/Info.plist 的 LSMinimumSystemVersion。若抬高到 15：同时改 Info.plist，停在 macOS 14 的用户就会留在最后一个 SwiftUI 版，不会收到一个启动不了的包。scripts/sparkle-appcast.ts 的 14.0.0 留给 SwiftUI 回滚包，不改。发布说明文案在 P2-20 改，README 在 P2-28 改。不触碰发版触发路径，随时合入。

改动：`apps/desktop/scripts/appcast.test.ts`；`apps/desktop/packaging/Info.plist`

参照：scripts/sparkle-appcast.ts:76；docs/CROSS-PLATFORM.md §6「最低系统版本」

验收：

- 测试断言 appcast 的 minimumSystemVersion 与 Info.plist 的 LSMinimumSystemVersion 一致，只改其中一边就会失败
- 若抬高最低版本：在 macOS 14 上用测试 feed 检查更新时，Sparkle 不提供 Rune 版（由 P2-09 记录）
- 合入后 Release 工作流没有运行

验证：apps/desktop CI；抬高版本时在 macOS 14 真机上核对，并入 P2-09 的记录。

<a id="p2-05"></a>

#### P2-05 随包许可声明以 umuo-desktop 为根生成（放在 apps/desktop/scripts）

依赖：P2-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

scripts/third-party-licenses.ts 以 cargo tree -p umuo-ffi 为根，并断言 uniffi_bindgen、clap 没有进入链接集合。本任务不改这个文件（它在发版触发路径里），而是新建 apps/desktop/scripts/licenses.ts，复用它导出的 parseTree、linkedCrates、render 等函数，以 apps/desktop 的 umuo-desktop 为根（--manifest-path apps/desktop/Cargo.toml）。新脚本要纳入 Rune 及其 [patch] 指向的 git 依赖、源码构建的 transcribe-cpp、内嵌的 Sparkle.framework 的许可。缺少的许可文本放在 apps/desktop/packaging/licenses/，不放 scripts/licenses/**。bindgen 泄漏断言改为 umuo-desktop 的等价断言，例如 Rune 的 tooling feature 不进入发行包（§8）。apps/desktop/scripts/bundle.sh 调用新脚本。apps/desktop/** 要到 P2-20 才进触发路径，所以本任务随时合入，不发版。umuo-ffi 这条根原样保留到 P2-26。P3-37、P4-24 以本任务为准。

改动：`apps/desktop/scripts/licenses.ts`；`apps/desktop/scripts/licenses.test.ts`；`apps/desktop/packaging/licenses/`；`apps/desktop/scripts/bundle.sh`

参照：scripts/third-party-licenses.ts（导出函数）；docs/CROSS-PLATFORM.md §8（tooling feature）

验收：

- Rune 版 umuo.app 内的许可声明列出 Rune、其 git 依赖、transcribe-cpp、Sparkle
- 断言发行包的依赖集合中没有 rune 的 tooling feature
- git diff 不涉及 scripts/third-party-licenses.ts、scripts/licenses/**；合入后 Release 工作流没有运行

验证：apps/desktop CI 运行 licenses.test.ts；组装后检查 .app 里的许可文件。

<a id="p2-06"></a>

#### P2-06 兼容：观察期数据降级守卫（冻结 history.db 迁移、settings.json 回环）

依赖：P2-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

回滚演练和观察期回滚通道的前提是：Rune 版写过的数据，最后一个 SwiftUI 版仍然能读。本任务在 crates/umuo-app/tests/（必要时也在 crates/umuo-store/tests/，两处都不触发发版）加两类守卫测试。(1) history.db：已发布迁移的数量和内容与最后一个 SwiftUI 正式版相同；观察期内禁止新增迁移，注释写明要等 P2-25 判定 go 才能解除。(2) settings.json：用最后一个 SwiftUI 版写出的样本做夹具，经 Rune 版读写一轮后，原有字段的值和 camelCase 键名不变，未知字段保留；Rune 版新增的键只能是可选字段，旧版忽略它们不影响行为。

改动：`crates/umuo-app/tests/`；`crates/umuo-store/tests/`

参照：crates/umuo-store；crates/umuo-app/src/settings*；docs/CROSS-PLATFORM.md §6「数据」

验收：

- 新增迁移会让测试失败，失败信息指向本任务
- settings.json 回环夹具来自真实 SwiftUI 版的样本（去掉 Key 等敏感值）；回环后与原样本做语义 diff，只允许出现新增的可选键
- bun run test:rust 通过

验证：bun run test:rust；故意加一条迁移，确认测试会失败。

<a id="p2-07"></a>

#### P2-07 Rune 版签名打包 dry-run 工作流（不发布）

依赖：P2-02, P2-03, P2-05, PM1-02 · agent 可独立完成：是 · 触发发版：否 · 规模：M

新建 .github/workflows/desktop-package.yml，只能用 workflow_dispatch 触发，且只允许从 main 运行。流程走正式发版的同一条路径：导入正式自签名证书（复用 .github/scripts/import-signing-identity.sh，用 main 上的现有版本，不改它）→ 运行 P0-22 的 Sparkle 获取脚本 → apps/desktop/scripts/bundle.sh --version X.Y.Z（随包许可由 P2-05 生成）→ 在包内运行 --selftest → 用正式 Sparkle 私钥运行 apps/desktop/scripts/appcast.ts（P2-03），enclosure 指向测试 feed → 产物作为 artifact 上传，不建 tag，不建 Release。签名 secrets 放在受保护的 environment 里，运行前需要维护者批准。这样三段演练用的就是 CI 产出的候选包，切换 PR 只需把同一组步骤搬进 release.yml。新工作流文件不在 release.yml 的 paths 里，它依赖的 P2-03、P2-05 也都在 apps/desktop/scripts/，所以全部可以直接合入 main，不发版，也不用等正常发版。

改动：`.github/workflows/desktop-package.yml`

参照：.github/workflows/release.yml（macos job 各步骤）；.github/scripts/import-signing-identity.sh；P1-56

验收：

- 从非 main 分支触发时直接退出
- 产物含 umuo-vX.Y.Z.dmg、umuo.app.tar.gz、appcast.xml，文件名与 release.yml 相同
- appcast 的 edSignature 用包内 SUPublicEDKey 验签通过，enclosure 指向测试 feed
- 运行结束后签名钥匙串被删除，日志里没有 secrets
- 合入后 Release 工作流没有运行

验证：维护者批准一次运行，下载 artifact，用 codesign -dv 和 P2-02 的断言核对；在 Actions 页确认没有生成 Release。

<a id="p2-08"></a>

#### P2-08 测试 feed 与三段演练手册定稿

依赖：P2-01, P0-29, PM1-06 · agent 可独立完成：是 · 触发发版：否 · 规模：S

以 P0-29 的测试 feed 和演练步骤为基础，在 RELEASE.md 新增「Rune 切换演练」一节，写明：测试 feed 的托管位置（单独的仓库或私有 Release，绝不用 releases/latest）；用 defaults write app.umuo.desktop SUFeedURL 指向测试 feed，演练结束后 defaults delete 并重装正式版；在测试账户或备用机上执行；三段演练的版本号规划（N+1、N+2 和回滚用的 SwiftUI 版本号都要高于线上 Latest，又不能与以后的正式版号冲突）。另外给出 P2-09 到 P2-16 共用的结果记录表模板。SUFeedURL 覆盖已由 PM1-06 确认有效。

改动：`docs/release/RELEASE.md`

参照：P0-29；PM1-06；docs/CROSS-PLATFORM.md §7 阶段 0 判据 8

验收：

- 手册每一步都能照做，从准备账户到还原正式版都有命令
- 版本号规划写明不会占用以后正式版的号段
- 结果表模板包含：验签、替换、重启、数据、Keychain、TCC、LaunchAgent、Sparkle 偏好、umuo:// 处理器、指定要求比对

验证：文档审阅；P2-09 执行时按手册走一遍，发现偏差就回写。

<a id="p2-09"></a>

#### P2-09 真机：演练一 SwiftUI N → Rune N+1 经 Sparkle 升级（含指定要求比对）

依赖：P2-04, P2-06, P2-07, P2-08, PM1-10 · agent 可独立完成：否 · 触发发版：否 · 规模：M

按 P2-08 的手册，让线上最新的 SwiftUI 正式版经测试 feed 装上 P2-07 产出的 Rune 候选包。本任务记录升级链本身：发现更新、EdDSA 验签、下载、解包后找到 umuo.app、替换、重启。签名指定要求在阶段 2 的唯一一次真机比对也放在这里：codesign -d -r- 与升级前逐字相同，输出附在结果表里，P2-12 等任务直接引用。数据、Keychain、TCC、自启、Sparkle 偏好的检查分别由 P2-10 至 P2-14 负责，在同一台机器、同一次演练里一起记录，不必重复准备。若 P2-04 抬高了最低版本，另在 macOS 14 机器上确认收不到这次更新。

改动：`docs/release/RELEASE.md（结果表）`

参照：P2-07；P2-08；P0-24；P0-30（原型演练的结果对照）

验收：

- SwiftUI N 的「检查更新」能发现 Rune N+1，验签通过，替换后自动重启为 Rune 版
- /Applications/umuo.app 的 CFBundleShortVersionString 为 N+1；codesign -d -r- 的输出与升级前逐字相同，原文附在结果表
- 结果表附屏幕录像或日志

验证：在 macOS 26 真机（测试账户或备用机）上按手册执行；结果写进 RELEASE.md。

<a id="p2-10"></a>

#### P2-10 兼容（演练一）：配置目录、settings.json、history.db 保留

依赖：P2-09 · agent 可独立完成：否 · 触发发版：否 · 规模：S

在 P2-09 的同一次升级中验证。升级前准备好非默认设置（快捷键、目标语言、供应商、外观、界面语言、语音设备）和多条历史记录，包括旧收藏和用量表的数据。升级后逐项核对：配置目录仍是 ~/Library/Application Support/app.umuo.desktop；设置值不变；历史可浏览、可搜索；旧表数据仍在；settings.json 里的未知字段保留。

改动：`docs/release/RELEASE.md（结果表）`

参照：P1-19；P2-06

验收：

- 每项设置升级前后一致（附 settings.json 升级前后的 diff，只允许新增可选键）
- history.db 的行数和迁移版本升级前后一致
- Rune 版界面里能看到全部历史

验证：真机核对，与 P2-09 同一台机器、同一次执行。

<a id="p2-11"></a>

#### P2-11 兼容（演练一）：多个供应商 Key 的读、改、删与重新授权提示

依赖：P2-09, P1-18 · agent 可独立完成：否 · 触发发版：否 · 规模：S

在 P2-09 的同一次升级中验证。升级前用 SwiftUI 版保存两个以上供应商的 Key。升级后按 RELEASE.md「升级后的 Keychain 访问」核对：静默读取被拒，Host 回调不等待授权；每个版本只弹一次「已更新，需重新授权」提示；点「授权读取」后能读到；界面上「读不出」和「未配置」显示不同；改写和删除其中一个 Key，其余不受影响；日志里不出现 Key。

改动：`docs/release/RELEASE.md（结果表）`

参照：P1-17；P1-18；docs/CROSS-PLATFORM.md §6「Keychain」

验收：

- 每个供应商的 Key 经一次授权后都能读取
- 改写、删除其中一个后，其余仍能读取
- 重新授权提示只出现一次
- console 与 umuo 日志里搜不到 Key 明文

验证：真机核对，与 P2-09 同一台机器、同一次执行。

<a id="p2-12"></a>

#### P2-12 兼容（演练一）：四项 TCC 权限按实际功能验证

依赖：P2-09, P1-21 · agent 可独立完成：否 · 触发发版：否 · 规模：S

在 P2-09 的同一次升级中验证。升级前确认辅助功能、输入监控、屏幕录制、麦克风四项授权都有效。升级后逐项用实际功能验证，不看系统设置里的开关：⌃⌃ 划词、原地替换、截图翻译、按住说话。签名身份是否延续直接引用 P2-09 结果表里的指定要求比对输出，本任务不再比对。哪一项失效，就把对应的 tccutil reset 恢复步骤写进首个 Rune 版的更新说明（P2-18），并确认权限页能识别「开关亮着但实际不可用」。

改动：`docs/release/RELEASE.md（结果表）`

参照：P0-33；P1-21；P2-09；docs/CROSS-PLATFORM.md §6「权限（TCC）」

验收：

- 四项功能逐项实测，结果记入结果表
- 结果表引用 P2-09 的指定要求比对记录（不重新比对）
- 每个失效项都有对应的恢复步骤，权限页能识别「开关亮着但实际不可用」

验证：真机核对，与 P2-09 同一台机器、同一次执行。

<a id="p2-13"></a>

#### P2-13 兼容：LaunchAgent 开机自启升级验收

依赖：P2-09, P1-16 · agent 可独立完成：否 · 触发发版：否 · 规模：M

对应 §7 阶段 2 第 2 条。覆盖两种起点：(a) 现在的 SwiftUI 版开着自启，plist 指向 …/MacOS/umuo；(b) 更早版本留下的 plist 指向 …/MacOS/umuo-desktop，模拟 migrateRenamedExecutable 处理的场景。升级到 Rune 候选包后验证：设置里的开关仍显示为开；注销再登录后只启动一个实例；plist 内容与原来一致（RunAtLoad，不开 KeepAlive，ProcessType 为 Interactive），并指向当前的可执行文件；关闭开关后 plist 被删除。起点 (a) 与 P2-09 同次执行，起点 (b) 需要另做一次。

改动：`docs/release/RELEASE.md（结果表）`

参照：P0-34；P1-16；Autostart.migrateRenamedExecutable（apps/macos/Sources/Umuo）

验收：

- 两种起点下，升级后开关都显示为开
- 登录后 pgrep -x umuo 只有一个进程
- plist 的 ProgramArguments 指向 /Applications/umuo.app/Contents/MacOS/umuo
- 关闭开关后 ~/Library/LaunchAgents 下的 plist 被删除

验证：真机：两种起点各做一次，其中包括一次注销后重新登录。

<a id="p2-14"></a>

#### P2-14 兼容（演练一）：Sparkle 偏好与 umuo:// 处理器延续

依赖：P2-09, P1-24, P1-58 · agent 可独立完成：否 · 触发发版：否 · 规模：S

在 P2-09 的同一次升级中，检查 defaults 域 app.umuo.desktop 里 Sparkle 的用户偏好：自动检查开或关、自动下载、上次检查时间。升级后 Rune 版仍按用户原来的选择工作，「不自动安装」的默认值没有被改写。同时确认 LaunchServices 里 umuo:// 已经归属新包：PopClip 发来的链接能翻译，在终端执行 open 'umuo://translate?text=x' 会被忽略（P1-58 规则在升级后的情况）。

改动：`docs/release/RELEASE.md（结果表）`

参照：P1-24；P1-58；apps/macos/packaging/Info.plist（SU*、CFBundleURLTypes）

验收：

- defaults read app.umuo.desktop 里的 SU* 键升级前后一致
- 设置里的更新开关显示与升级前一致
- PopClip 来源的链接能翻译，非 PopClip 来源被忽略

验证：真机核对，与 P2-09 同一台机器、同一次执行。

<a id="p2-15"></a>

#### P2-15 真机：演练二 Rune N+1 → Rune N+2 经 Sparkle 升级

依赖：P2-09 · agent 可独立完成：否 · 触发发版：否 · 规模：M

首个 Rune 版公开发布前必须走通这一段：Rune 版的更新器一旦有问题，之后发布的任何版本都送不到用户手上（§7 阶段 2 第 1 条）。在已经升级到 Rune N+1 的机器上，经测试 feed 推送 Rune N+2（用 P2-07 再出一个包，可以只改版本号）。自动检查和手动「检查更新」两个入口都要验证，并确认升级后数据、Keychain、TCC 状态与 N+1 一致。

改动：`docs/release/RELEASE.md（结果表）`

参照：P1-24；P2-07

验收：

- 自动检查和手动检查都能发现 N+2，验签、替换、重启都成功
- 升级后快速复核 ⌃⌃ 划词和一个已存 Key 的读取
- Rune → Rune 升级不再弹 Keychain 重新授权提示；若弹出，记录原因并写进更新说明

验证：真机，按 P2-08 的手册执行。

<a id="p2-16"></a>

#### P2-16 真机：演练三 Rune N+1 → 版本号更高的 SwiftUI 版（回滚）

依赖：P2-06, P2-09 · agent 可独立完成：否 · 触发发版：否 · 规模：M

用当前 main 上的 apps/macos/scripts/bundle.sh --version 组装一个版本号高于 Rune N+1 的 SwiftUI 包（正式证书、正式私钥，appcast 用 scripts/sparkle-appcast.ts 生成并把 enclosure 指向测试 feed），经测试 feed 推给已经装上 Rune N+1 的机器，验证「出问题时再发一个 SwiftUI 版」这条回滚路径可用。数据层由 P2-06 的守卫测试保证，本任务在真机上确认：Rune 版写过的 settings.json、history.db 能被 SwiftUI 版读取，Keychain、TCC、LaunchAgent 仍然有效。

改动：`docs/release/RELEASE.md（结果表）`

参照：apps/macos/scripts/bundle.sh；scripts/sparkle-appcast.ts；P2-06

验收：

- SwiftUI 回滚包经 Sparkle 装上并正常启动
- Rune 版期间新增的历史记录和改过的设置在 SwiftUI 版中可见
- 回滚后 Key 读取、⌃⌃ 划词、开机自启都正常

验证：真机，按 P2-08 的手册执行。

<a id="p2-17"></a>

#### P2-17 观察期回滚手册

依赖：P2-16 · agent 可独立完成：是 · 触发发版：否 · 规模：S

依据 P2-16 的结果，在 RELEASE.md 写观察期的回滚流程：什么情况触发回滚（阻断缺陷、升级失败、Keychain 或 TCC 大面积失效）；如何用 release.yml 的 client=swiftui 输入（P2-20 加入）手动发一个版本号更高的 SwiftUI 版；更新说明里要给用户的提示（tccutil、Keychain 重新授权）；数据守卫（P2-06）在观察期内不能解除。

改动：`docs/release/RELEASE.md`

参照：P2-16；.github/workflows/release.yml

验收：

- 手册给出完整命令（gh workflow run release.yml -f client=swiftui -f version=…）
- 写明回滚后再切回 Rune 版的条件

验证：文档审阅；P2-20 合入后对照实际的输入名核对一次。

<a id="p2-18"></a>

#### P2-18 首个 Rune 版的更新说明

依赖：P2-04, P2-11, P2-12, P2-13 · agent 可独立完成：是 · 触发发版：否 · 规模：S

编写 docs/release/first-rune-release.md（.md 文件不触发发版）。首个 Rune 版发布时，由 P2-20 改过的 release.yml 把它拼进发布说明和 Sparkle 更新说明。内容包括：界面框架变化的简短说明；需要重新授权一次 Keychain；P2-12 中失效的权限及 tccutil reset 恢复步骤；阶段 1 中维护者确认接受的退步项（P1-61、P1-62）；系统要求（按 P2-04）；如何回到上一版（指向 GitHub Releases 上最后一个 SwiftUI 版的 .dmg）。

改动：`docs/release/first-rune-release.md`

参照：P1-61；P1-62；release.yml「Publish GitHub release」步骤

验收：

- 每条退步项都能对应到 P1-61 的清单
- 恢复步骤里的命令可以直接复制执行
- Sparkle 更新窗口里的 Markdown 渲染正常（在 P2-15 的测试 feed 上预览一次）

验证：文档审阅；在测试 feed 的 appcast 中预览。

<a id="p2-19"></a>

#### P2-19 兼容：发布后的 feed 冒烟检查

依赖：P2-03 · agent 可独立完成：是 · 触发发版：是 · 规模：S

两个 feed 地址一旦失效就无法补救（§6），所以单列。在 release.yml 的发布步骤之后加一步只读检查。(1) releases/latest/download/appcast.xml 和官网 /download/macos/appcast.xml（302 跳到同一份）都能取到，内容是包含本次版本的 Sparkle RSS。(2) enclosure 的 sparkle:edSignature 用 SUPublicEDKey 验签通过，复用 P2-03 在 apps/desktop/scripts/appcast.ts 导出的验签函数，不改 scripts/sparkle-appcast.ts。(3) 官网 /download/macos 跳转到本次的 .dmg。任一项失败，工作流就标红，提示维护者撤下 Latest 或重发。本任务改 release.yml，与 P2-20 同批合入，P3-39、P4-27 以它为准。

改动：`.github/workflows/release.yml`；`apps/desktop/scripts/appcast.test.ts（验签分支）`

参照：site/worker/src/releases.ts；apps/desktop/scripts/appcast.ts

验收：

- 三项检查都有超时和重试，GitHub CDN 的短暂延迟不会造成误报
- 用错误的公钥时检查失败
- 检查步骤只读，不需要 contents: write 以外的权限

验证：apps/desktop CI 覆盖验签分支；首个 Rune 版发版时（P2-21）观察这一步的运行结果。

<a id="p2-20"></a>

#### P2-20 切换 PR：发版管线改为发 Rune 版（首个 Rune 版公开发布）

依赖：P2-02, P2-03, P2-04, P2-05, P2-07, P2-10, P2-11, P2-12, P2-13, P2-14, P2-15, P2-16, P2-17, P2-18, P2-19, P2-24, PM1-02, PM1-08, PM1-07 · agent 可独立完成：是 · 触发发版：是 · 规模：L

这个 PR 合入 main 就会发出首个 Rune 版。必须在所有演练和兼容任务完成后合入，并与 P2-19、P2-24 攒成一批：维护者在本地合并，一次推送。P2-03、P2-04、P2-05 都在 apps/desktop/ 下，早已合入，不属于这一批。
(1) release.yml 的 push 触发路径：加入 apps/desktop/**（排除测试目录和 **.md），apps/macos/** 先保留。同一次改动里把以后各阶段要排除的路径一次加齐：!apps/desktop/src/platform/windows/**、!apps/desktop/src/platform/linux/**、!apps/desktop/packaging/windows/**、!apps/desktop/packaging/linux/**、!.github/workflows/release-windows.yml、!.github/workflows/release-linux.yml（排除项放在对应的正向模式之后）。这样 P3-04、P4-04 只需加 Cargo 依赖和模块桩，不必再改 release.yml，也省下 W-A、L-A 两次攒批；P3 风险里「本拆分假设 P2-20 …」那条应随之删除（由阶段 3 的修补处理）。
(2) macOS job：改为依次运行 P0-22 的 Sparkle 获取脚本、apps/desktop/scripts/bundle.sh、apps/desktop/scripts/appcast.ts（与 P2-07 是同一组步骤），产物目录改为 apps/desktop/dist.noindex；三个附件名、--latest、签名钥匙串的导入与清理都不变；发布说明接入 P2-18 的文件；系统要求文案按 P2-04。新增 workflow_dispatch 输入 client（rune|swiftui，默认 rune），选 swiftui 时走原来的 apps/macos 步骤和 scripts/sparkle-appcast.ts，保留到 P2-26。
(3) 发版门禁，二选一，建议用 A。A：在 ci.yml 新增一个 macOS job，运行 apps/desktop/scripts/verify.sh，只放 macOS，不放 Windows、Linux；release.yml 已经以 workflow_call 调用 ci.yml，所以它自然成为门禁。B：release.yml 再以 workflow_call 调用 desktop.yml，只启用其中的 macOS job（desktop.yml 需要先加 workflow_call 和平台输入）。无论选哪个，desktop.yml 里的 Windows、Linux job 都不进入 release 的 needs。按 release.yml 注释的要求，同步 ci.yml push 的 paths-ignore，连同 (1) 的排除项一起。
(4) 根 package.json：dev、dev:macos、build、bundle:macos 改指 Rune 版；verify 在 macOS 上包含 apps/desktop 的检查；旧的 verify:macos 保留到 P2-26。
(5) AGENTS.md 加一行：SwiftUI 版停止开发。

改动：`.github/workflows/release.yml`；`.github/workflows/ci.yml`；`.github/workflows/desktop.yml（仅在选方案 B 时）`；`package.json`；`AGENTS.md`

参照：.github/workflows/release.yml（paths、ci job 的 workflow_call）；.github/workflows/ci.yml（macos-app job、paths-ignore、workflow_call）；.github/workflows/desktop.yml（PM1-02）；package.json；P2-07

验收：

- 在功能分支上用 gh workflow run ci.yml 跑通；release.yml 的 macOS job 在分支上因 ref 检查而不出包
- client=swiftui 能构建出与切换前相同的 SwiftUI 包（在分支上 dry-run 构建，不发布）
- 附件名、appcast 地址、--latest 行为与切换前一致（diff release.yml 时逐条说明）
- release.yml 的 paths 已含 Windows、Linux 平台目录、packaging 子目录、release-windows.yml、release-linux.yml 六条排除；ci.yml 的 paths-ignore 同步
- Windows 或 Linux job 失败不挡 macOS 发版：release 的 needs 链里只有 macOS 的门禁 job
- bun run verify 在 macOS 本机通过
- `apps/desktop/rust-toolchain.toml` 不存在，构建用根 rust-toolchain.toml（PM1-03 判定不需要升级时 PM1-07 视为已满足）

验证：分支 CI；把 P2-07 dry-run 的步骤与本 PR 的构建步骤逐条对照；用 actionlint 或人工检查 release 的 needs 链里没有 Windows、Linux job；合入后由 P2-21 做真机确认。

<a id="p2-21"></a>

#### P2-21 真机：首个 Rune 版公开发布后经公开 feed 升级确认

依赖：P2-20 · agent 可独立完成：否 · 触发发版：否 · 规模：S

维护者在本地合并 P2-20 那一批并推送，看着 Release 工作流跑完，包括证书导入（P2-24 改过的脚本）和 P2-19 的冒烟检查。然后找一台没有改过 SUFeedURL、装着上一个 SwiftUI 正式版的真实机器，从公开 feed 升级到 Rune 版，跑一遍 NATIVE-WALKTHROUGH 的「发版前快速走查」（Rune 版条目，P1-02 已改写）。

改动：`docs/release/RELEASE.md（观察期台账）`

参照：docs/release/NATIVE-WALKTHROUGH.md；P1-02

验收：

- Release 工作流全绿（含证书导入和 feed 冒烟检查），Latest 指向 Rune 版，三个附件齐全
- 经公开 feed 升级成功，快速走查全部通过
- 从官网 /download/macos 下载到的是 Rune 版 .dmg

验证：真机走查，结果记入 RELEASE.md 的观察期台账。

<a id="p2-22"></a>

#### P2-22 观察期：线上 Rune → Rune 更新与问题台账

依赖：P2-21, P2-17 · agent 可独立完成：否 · 触发发版：否 · 规模：M

观察期时长按 P2-01 的记录（§11 第 3 条，PM1-11 已定）。期间至少经公开 feed 再发一次 Rune 版，验证线上 Rune → Rune 链路；在 RELEASE.md 的台账里记录收到的缺陷和升级问题，每条标注是否阻断。遇到阻断问题就按 P2-17 的手册回滚。观察期内 P2-06 的守卫测试保持生效，apps/macos、umuo-ffi、umuo-bindgen 不删。

改动：`docs/release/RELEASE.md（观察期台账）`

参照：P2-17；docs/CROSS-PLATFORM.md §7 阶段 2 第 3 条

验收：

- 至少一次经公开 feed 的 Rune → Rune 更新成功
- 台账按日期记录，每条都有「阻断」或「非阻断」的结论
- 记下观察期满的日期

验证：真机验证加台账审阅。

<a id="p2-23"></a>

#### P2-23 清点 umuo-ffi 测试的去处，改写 umuo-app 中提到 FFI/SwiftUI 的注释

依赖：P2-01, P1-15 · agent 可独立完成：是 · 触发发版：是 · 规模：M

删除前确认 crates/umuo-ffi 的每一项测试（engine.rs、ops.rs、voice_session.rs、hotkey.rs、lib.rs）都有去处，三类之一：umuo-app 或 apps/desktop 里已有等价测试；因 FFI 消失而作废（写明理由）；移植到 crates/umuo-app/tests 或 apps/desktop 的测试中。特别核对配置目录自检「以 /Library/Application Support/app.umuo.desktop 结尾」已由 P1-15 移进 umuo-app。另外把 crates/umuo-app 的 Cargo.toml 描述，以及 lib.rs、ops.rs、panel.rs、voice_session/model.rs、crates/umuo-core/src/transport.rs 中提到 umuo-ffi 或 SwiftUI 的文档注释，改成说 Rune 外壳。只改注释也会命中 crates/*/src/**，须与 P2-26 同批合入。对照表追加到 P1-01 建的测试迁移对照表里。

改动：`crates/umuo-app/src/lib.rs`；`crates/umuo-app/src/ops.rs`；`crates/umuo-app/src/panel.rs`；`crates/umuo-app/src/voice_session/model.rs`；`crates/umuo-app/Cargo.toml`；`crates/umuo-core/src/transport.rs`；`crates/umuo-app/tests/`；`docs/（测试对照表）`

参照：crates/umuo-ffi/src/；P1-01；P1-15

验收：

- 对照表覆盖 umuo-ffi 的全部 #[test]，没有未归类的项
- 移植的测试在 bun run test:rust 中通过
- grep -rn 'umuo-ffi\|umuo_ffi\|SwiftUI' crates/umuo-app crates/umuo-core 只剩历史说明

验证：bun run test:rust；对照表审阅。

<a id="p2-24"></a>

#### P2-24 删除前改指：签名导入、PopClip 等对 apps/macos 的引用

依赖：P2-02 · agent 可独立完成：是 · 触发发版：是 · 规模：S

把仍然指向 apps/macos 的非源码引用改到新位置，之后的删除就只剩纯删除。.github/scripts/import-signing-identity.sh 的证书路径改为 apps/desktop/packaging/umuo-signing.pem（P2-02 已保证两份字节相同）；scripts/popclip/umuo.popclipext/Config.yaml 里引用 ExternalURL.swift 的注释改指 Rust 实现；scripts/signing-import.test.ts 同步更新。.github/scripts/** 在触发路径里，须与 P2-20 同批合入。P2-07 的 dry-run 只能从 main 运行，合入前用不到改后的脚本，所以证书导入的端到端确认放在合入后的首次 Release 运行（P2-21）。

改动：`.github/scripts/import-signing-identity.sh`；`scripts/signing-import.test.ts`；`scripts/popclip/umuo.popclipext/Config.yaml`

参照：.github/scripts/import-signing-identity.sh:14；scripts/popclip/umuo.popclipext/Config.yaml:2

验收：

- grep -rn 'apps/macos' .github/scripts scripts/popclip 没有结果
- bun run test:tools 通过
- 合入后首次 Release 运行的证书导入步骤成功（由 P2-21 核对）

验证：bun run test:tools；合入后查看 Release 运行日志。

<a id="p2-25"></a>

#### P2-25 观察期结束 / 删除前止损判断

依赖：P2-22, P2-23 · agent 可独立完成：否 · 触发发版：否 · 规模：S

§7 的第三个止损点。维护者依据 P2-22 的台账判定：观察期满，且没有阻断缺陷和升级问题，才进入删除（go）；否则保留 SwiftUI 回滚通道并延长观察期，或者按 P2-17 回滚到 SwiftUI、停在方案 A（no-go）。判定 go 之后才能解除 P2-06 的迁移冻结。

改动：`docs/CROSS-PLATFORM.md`；`docs/release/RELEASE.md`

参照：P2-22；docs/CROSS-PLATFORM.md §7「止损点有三处」

验收：

- 结论是「go / 延长 / 回滚」三者之一，附台账摘要和日期
- 结论为 go 时，写明可以解除 P2-06 守卫的日期

验证：维护者签字确认。

<a id="p2-26"></a>

#### P2-26 删除 SwiftUI 客户端、umuo-ffi、umuo-bindgen 并清理管线

依赖：P2-25, P2-23, P2-24, P1-37 · agent 可独立完成：是 · 触发发版：是 · 规模：L

P2-25 判定 go 之后执行。删除 apps/macos/（Sources、Tests、Package.swift、Package.resolved、scripts、packaging）、crates/umuo-ffi、crates/umuo-bindgen，从根 Cargo.toml 的 workspace members 中移除并更新 Cargo.lock。同步修改以下各处。release.yml：去掉 apps/macos/** 触发路径和 client=swiftui 分支。ci.yml：删除 macos-app job，并按 release.yml 的 paths 同步 paths-ignore。package.json：删除旧的 verify:macos。scripts/sparkle-appcast.ts 与 scripts/third-party-licenses.ts：把 apps/desktop/scripts 仍在导入的函数挪进 apps/desktop/scripts，再删掉只服务 SwiftUI 的部分（旧 sign_update 候选路径、umuo-ffi 根）及对应测试。P2-06 的迁移冻结按 P2-25 的结论解除。删除前还要核对：V1 评测工具 scripts/asr-runner.swift 已按 P1-37 的结论迁走或改造；P0-22 的脚本仍是 sign_update 的来源（§6）。删除命中触发路径，须与 P2-23 以及下一次真正的客户端改动攒批合入，不单独发一个零改动版本。

改动：`apps/macos/`；`crates/umuo-ffi/`；`crates/umuo-bindgen/`；`Cargo.toml`；`Cargo.lock`；`.github/workflows/release.yml`；`.github/workflows/ci.yml`；`package.json`；`scripts/sparkle-appcast.ts`；`scripts/sparkle-appcast.test.ts`；`scripts/third-party-licenses.ts`；`scripts/third-party-licenses.test.ts`；`apps/desktop/scripts/`；`scripts/asr-runner.swift`；`crates/umuo-app/tests/`

参照：.github/workflows/release.yml；.github/workflows/ci.yml；package.json；scripts/asr-runner.swift；P1-37

验收：

- 在 .github、scripts、crates、apps/desktop/scripts、package.json、Cargo.toml 中 grep -rn 'apps/macos\|umuo-ffi\|umuo_ffi\|umuo-bindgen' 没有结果（.md 除外）
- bun run verify 在 macOS 本机通过；Linux CI 的 --workspace 门禁通过
- 合入后的正式发版绿色；随后在 main 上跑一次 P2-07 dry-run，能出包并签 appcast

验证：分支 CI（gh workflow run ci.yml --ref <分支>）；合入后观察这次正式发版，并在 main 上跑一次 P2-07 dry-run。

<a id="p2-27"></a>

#### P2-27 开发文档收尾：AGENTS、架构、发布手册、走查手册

依赖：P2-26 · agent 可独立完成：是 · 触发发版：否 · 规模：M

按 §10 把开发文档改成 Rune 版。AGENTS.md：分层说明去掉 Swift 与 FFI；UI 约束改为 Rune 与 system_material；更新开发与验证命令；说明 apps/desktop 仍是独立 workspace。ARCHITECTURE.md：§1、§2、§2.1 的 Host 表。RELEASE.md：打包、Sparkle 与 sign_update 的来源（apps/desktop/scripts）、签名、演练与回滚手册定稿，删除 client=swiftui 段落。NATIVE-WALKTHROUGH.md：全部改为 Rune 版期望，包括「静态界面预览」的启动参数（§8）。docs/SWIFTUI-MIGRATION.md 标为历史文档；release.yml 注释中对它的引用已在 P2-26 一并改掉。全是 .md 文件，不触发发版。

改动：`AGENTS.md`；`docs/ARCHITECTURE.md`；`docs/release/RELEASE.md`；`docs/release/NATIVE-WALKTHROUGH.md`；`docs/SWIFTUI-MIGRATION.md`

参照：docs/CROSS-PLATFORM.md §10

验收：

- 文档中没有指向已删除路径的链接（用链接检查脚本或 grep 核对）
- AGENTS.md 里的命令都能在本机运行

验证：grep 已删除的路径；按 AGENTS.md 的命令跑一遍 dev 和 verify。

<a id="p2-28"></a>

#### P2-28 产品文档收尾：PRD、验收清单证据、README 及八个译本

依赖：P2-26 · agent 可独立完成：是 · 触发发版：否 · 规模：M

PRD 中的技术栈与非功能要求改为 Rune，平台范围的改写留给阶段 3、4。PRD-CONFORMANCE 中每条 T*、O*、V*、B*、C*、R* 的证据从 Swift 文件改指 Rust 文件或测试。README 和八个译本更新系统要求（按 P2-04）和从源码构建的说明。若最低系统版本有变，同步改 site/ 中的官网文案（site/ 是独立的 Bun 项目，在其中单独跑 verify）。最后在 CROSS-PLATFORM.md 标注阶段 2 完成。

改动：`docs/PRD.md`；`docs/PRD-CONFORMANCE.md`；`README.md`；`docs/readme/`；`site/（仅在最低系统版本变化时）`；`docs/CROSS-PLATFORM.md`

参照：docs/PRD-CONFORMANCE.md；docs/readme/；site/AGENTS.md

验收：

- PRD-CONFORMANCE 中每条证据的路径都实际存在
- 九种语言 README 的系统要求一致
- 最低系统版本有变时，site 的 bun run verify 通过

验证：用脚本检查证据路径存在；比对九种语言的 README。

<a id="p2-29"></a>

#### P2-29 阶段 2 出口 / 止损判断

依赖：P2-25, P2-26, P2-27, P2-28 · agent 可独立完成：否 · 触发发版：否 · 规模：S

汇总阶段 2 的退出条件，供阶段 3 依赖：三段演练（P2-09、P2-15、P2-16）和兼容项（P2-10 至 P2-14）全部通过；首个 Rune 版已公开发布并经公开 feed 升级（P2-21）；观察期满且 P2-25 判定为 go；旧代码已删除，管线全绿（P2-26）；文档已收尾（P2-27、P2-28）。另外确认 release.yml 已排除 Windows、Linux 路径（P2-20），阶段 3、4 不必再改它。放弃判据：观察期出现无法在 Rune 版修复的阻断缺陷，或 Rune 连续 N 周无法升级且有阻断缺陷（§11 第 3 条，PM1-11 已定 N）。触发时按 P2-17 发一个版本号更高的 SwiftUI 版，回到方案 A；如果已经删了 apps/macos，就从删除前的 commit 恢复。阶段 3 开始前还要决定 §11 第 9 条（Windows 代码签名），本任务只登记，不代为决定。

改动：`docs/CROSS-PLATFORM.md`

参照：docs/CROSS-PLATFORM.md §7、§9、§11

验收：

- 每条退出条件都有对应任务的证据链接
- 逐条写明各放弃判据的当前状态
- 明确写出 go 或 no-go，并注明阶段 3 的前置决定（§11 第 9 条）尚待拍板

验证：维护者审阅并签字。

<a id="p3"></a>

## 阶段 3 Windows（草稿：以 §11 第 9–14 条决定为前提）

> 草稿：前提问题未拍板，开工前需按决定修订。

阶段 3 Windows（草稿，以 §11 第 9–14 条决定为前提）：阶段 2 出口（P2-29）之后，在 apps/desktop 的 Rune 版上把 platform/windows 从阶段 0 原型做成可发布产品。翻译与 OCR 必做，语音、朗读、原地替换、ARM64 按 §11-12 / §11-10 的决定纳入或关闭。安装包为每用户安装，自带 EdDSA 验签的更新器，在首个公开版之前走通 N → N+1。官网与九语言 README 加 Windows 下载入口。全程不碰 macOS 的 Latest Release、Sparkle feed、配置目录、Keychain 与 TCC。Windows 专用代码只进 platform/windows/ 与 packaging/windows/，并从 release.yml 触发路径排除。确实要动共享代码的改动按 W-A、W-B 两个批次随正常 macOS 发版攒批合入。

**出口条件**

- Windows 真机全量走查 W1–W13（P3-47）通过，必含用例都有记录：管理员窗口前台时的划词 / 替换 / 按住说话、多显示器混合 DPI 与 HDR 截图、中日韩 OCR、登录自启实测、引导只检查麦克风隐私开关；性能四项与 macOS 基线并列
- 更新器 N → N+1 演练与篡改拒绝（P3-42）在首个公开 Windows 版之前通过
- 首个公开 Windows 版发布后，releases/latest 仍是 macOS 版本，两个 Sparkle feed 与 /download/macos 不变（P3-39、P3-49）
- 官网 /download/windows 可用，README 九语言同步（P3-50）
- PRD-CONFORMANCE 各能力编号都有 Windows 证据或「不做」说明，PRD、ARCHITECTURE、RELEASE、CROSS-PLATFORM 已更新（P3-48）
- 因 §11 决定为「不做」而关闭的任务（P3-25、P3-29–P3-32、P3-40 等）在 P3-51 记为满足
- P3-51 阶段出口 / 止损判断由维护者签字（go / 收窄 / 暂停 Windows 分发），供阶段 4 依赖

| 编号 | 任务 | 依赖 | agent | 发版 | 规模 |
| --- | --- | --- | --- | --- | --- |
| [P3-01](#p3-01) | 阶段 3 开工：拍板 §11 第 9–14 条并回写方案 | P2-29, P0-47 | 否 | 否 | S |
| [P3-02](#p3-02) | 真机准备：Windows 设备、显示器与测试账户 | P3-01, PM1-10 | 否 | 否 | S |
| [P3-03](#p3-03) | Windows 走查手册：先定条目编号 | P3-01, P1-02 | 是 | 否 | M |
| [P3-04](#p3-04) | 发版隔离：Windows 专用路径排出 release.yml，并一次落下 Windows 依赖与模块桩 | P3-01 | 是 | 是 | S |
| [P3-05](#p3-05) | 兼容：Windows 配置与数据目录（macOS 分支一字不改） | P3-01, P1-15 | 是 | 是 | S |
| [P3-06](#p3-06) | 兼容：Windows 默认键位与系统保留键表 | P3-01, P1-08, P1-20 | 是 | 是 | M |
| [P3-07](#p3-07) | Windows Capabilities 取值、入口显隐、引导与界面语言回落 | P3-01, P1-05, P1-52, P1-03 | 是 | 是 | M |
| [P3-08](#p3-08) | 兼容：凭据管理器存 API Key | P3-04, P0-40, P1-48 | 是 | 否 | M |
| [P3-09](#p3-09) | 单实例与启动参数（Windows） | P3-04, P1-04 | 是 | 是 | S |
| [P3-10](#p3-10) | 兼容：Windows 可执行文件身份（版本资源与应用清单） | P3-01, P3-04 | 是 | 是 | S |
| [P3-11](#p3-11) | 安装包：每用户安装、版本目录与稳定路径 | P3-04, P3-05, P3-10 | 是 | 否 | L |
| [P3-12](#p3-12) | 兼容：Windows 开机自启 | P3-09, P3-11 | 是 | 否 | S |
| [P3-13](#p3-13) | 托盘与菜单（Windows），含「跟随系统」外观 | P3-07, P0-37, P1-39, P1-45 | 是 | 否 | S |
| [P3-14](#p3-14) | 组合键快捷键（Windows） | P3-04, P3-06, P0-38, P1-30 | 是 | 否 | M |
| [P3-15](#p3-15) | 低级键盘钩子产品化：按住与连按修饰键 | P3-04, P3-06, P0-38, P1-31 | 是 | 否 | L |
| [P3-16](#p3-16) | 前台应用名、取词黑名单与前台变化监听 | P3-04, P0-39 | 是 | 是 | M |
| [P3-17](#p3-17) | 可交互覆盖层产品化：键盘策略与归还前台 | P3-04, P0-37, P1-41, P1-42 | 是 | 否 | L |
| [P3-18](#p3-18) | 覆盖层定位：Per-Monitor V2 DPI 与截图排除 | P3-17, P1-07, P1-27 | 是 | 否 | M |
| [P3-19](#p3-19) | 全局 Esc 认领路由（Windows） | P1-09, P3-14, P3-17 | 是 | 否 | S |
| [P3-20](#p3-20) | 读选区产品化：UIA TextPattern、超时与选区外框 | P3-04, P0-39, P3-16 | 是 | 否 | L |
| [P3-21](#p3-21) | 安全输入：UIA IsPassword 覆盖全部调用点 | P3-20 | 是 | 否 | S |
| [P3-22](#p3-22) | Ctrl+C 降级取词与剪贴板守卫（Windows） | P1-13, P0-40, P3-15, P3-20 | 是 | 否 | L |
| [P3-23](#p3-23) | 受控粘贴与剪贴板还原（撰写窗粘回） | P3-21, P3-22, P1-29 | 是 | 否 | M |
| [P3-24](#p3-24) | 自动收起：切换应用与点击外部 | P3-16, P3-17, P1-32 | 是 | 否 | S |
| [P3-25](#p3-25) | 原地写回（按 §11-10 决定） | P3-20, P3-21, P3-23, P0-41, P1-28 | 是 | 否 | L |
| [P3-26](#p3-26) | 提权窗口（UIPI）统一降级与提示 | P3-15, P3-23, P1-03 | 是 | 是 | S |
| [P3-27](#p3-27) | 截图框选：定格帧与 Rune 全屏框选层 | P3-17, P3-18, P1-33 | 是 | 否 | L |
| [P3-28](#p3-28) | OCR：Windows.Media.Ocr 与识别语言选择 | P3-27, P0-42 | 是 | 是 | M |
| [P3-29](#p3-29) | 朗读：WinRT SpeechSynthesizer（按 §11-12 决定） | P3-07, P1-10, P1-34 | 是 | 否 | M |
| [P3-30](#p3-30) | 录音：cpal（WASAPI）、设备选择与麦克风隐私开关（按 §11-12 决定） | P3-07, P1-35, P1-36 | 是 | 否 | M |
| [P3-31](#p3-31) | 本地转写：transcribe-cpp 的 Vulkan 与 CPU 回落（按 §11-12 决定） | P3-30, P3-05, P0-43, P1-37 | 是 | 是 | M |
| [P3-32](#p3-32) | 语音交付到原输入框与语音会话接线（按 §11-12 决定） | P3-15, P3-20, P3-21, P3-23, P3-31, P1-38, P1-43, P1-44 | 是 | 否 | L |
| [P3-33](#p3-33) | 人工：代码签名资格申请与凭据配置（按 §11-9 决定） | P3-01 | 否 | 否 | S |
| [P3-34](#p3-34) | 代码签名接入打包（按 §11-9 决定） | P3-11, P3-33 | 是 | 否 | M |
| [P3-35](#p3-35) | 更新器（一）：清单解析与 EdDSA 验签（纯逻辑） | P3-01, P3-04 | 是 | 否 | M |
| [P3-36](#p3-36) | 更新器（二）：下载、暂存、指针切换与重启 | P3-35, P3-11 | 是 | 否 | L |
| [P3-37](#p3-37) | 随包第三方许可声明（Windows 目标） | P3-11, P2-05 | 是 | 是 | S |
| [P3-38](#p3-38) | Windows 发版工作流与清单签名 | P3-04, P3-11, P3-34, P3-35, P3-37 | 是 | 否 | M |
| [P3-39](#p3-39) | 兼容：Windows 发版不碰 macOS 的 Latest、Sparkle feed 与 /download/macos | P3-38, P2-19 | 是 | 是 | M |
| [P3-40](#p3-40) | ARM64 构建（仅 CPU，按 §11-12 决定） | P3-38, P3-31 | 是 | 否 | S |
| [P3-41](#p3-41) | Windows CI：打包冒烟、--selftest 平台探针与 verify 子集（扩展 desktop.yml，不进发版门禁） | P3-11, P1-56, PM1-02, PM1-08 | 是 | 否 | M |
| [P3-42](#p3-42) | 真机：Windows 更新 N → N+1 演练与篡改拒绝 | P3-02, P3-08, P3-12, P3-36, P3-38, P3-39 | 否 | 否 | M |
| [P3-43](#p3-43) | 真机：提权窗口（管理员窗口前台）划词 / 替换 / 按住说话 | P3-02, P3-03, P3-25, P3-26, P3-32 | 否 | 否 | S |
| [P3-44](#p3-44) | 真机：多显示器混合 DPI 与 HDR 截图、中日韩 OCR | P3-02, P3-03, P3-18, P3-28 | 否 | 否 | S |
| [P3-45](#p3-45) | 真机：登录自启、单实例与凭据管理器 | P3-02, P3-03, P3-08, P3-09, P3-12 | 否 | 否 | S |
| [P3-46](#p3-46) | 真机：签名状态、Smart App Control、SmartScreen 与安全软件误报 | P3-02, P3-34, P3-38 | 否 | 否 | S |
| [P3-47](#p3-47) | 真机：Windows 全量走查、性能四项与读屏 | P3-03, P3-07, P3-13, P3-14, P3-19, P3-22, P3-24, P3-29, P3-40, P3-41, P3-42, P3-43, P3-44, P3-45, P3-46 | 否 | 否 | L |
| [P3-48](#p3-48) | 验收清单与文档：Windows 证据与平台范围 | P3-47 | 是 | 否 | M |
| [P3-49](#p3-49) | 首个公开 Windows 版发布与线上确认 | P3-42, P3-47, P3-48, P3-39 | 否 | 否 | S |
| [P3-50](#p3-50) | 官网 Windows 下载入口与 README 九语言同步 | P3-49 | 是 | 否 | M |
| [P3-51](#p3-51) | 阶段 3 出口 / 止损判断 | P3-40, P3-42, P3-43, P3-44, P3-45, P3-46, P3-47, P3-48, P3-49, P3-50 | 否 | 否 | S |

**风险**

- 本拆分假设 P2-20（切换 PR）会像上一轮草稿那样把 apps/desktop/** 加进 release.yml 的触发路径。若实际不同，P3-04 的排除项与各任务的 release_trigger 判断要按 P2-20 的真实 paths 重核
- release_trigger=false 的 Windows 任务以 P3-04 先合入为前提。若某任务中途要新增 Cargo 依赖或 feature，或要改 platform/mod.rs、ui/、文案目录、build.rs，这部分就会触发 macOS 发版，须转入批次 W-B；P3-04 预加的 windows-rs feature 清单可能不全
- P3-41 的 release_trigger=false 依赖两个前提：desktop.yml 不在 release.yml 触发路径内，且 apps/desktop/scripts/ 按 P2-03 约定被排除在触发路径外。若 P2-20 的真实 paths 覆盖了 apps/desktop/scripts/**，P3-41 改 verify.sh 的部分须转入批次 W-B
- 批次 W-B 要求在 P3-42 升级演练之前随一次正常 macOS 发版合入。若阶段 3 期间没有正常的 macOS 发版，要么等，要么为 Windows 额外发一版（多一次 Keychain 重新授权）
- Windows Release 一旦被误标为 Latest，macOS 的两个 Sparkle feed 与 /download/macos 都会失效（§6 视为不可补救）。P3-39 是唯一防线，P3-38 演练必须在测试仓库进行
- §11 第 9–14 条尚未拍板：P3-25、P3-29–P3-32、P3-40 可能整项关闭；P3-33、P3-34、P3-38、P3-46 的形态取决于签名路线；P3-35、P3-39 取决于清单格式。翻译与 OCR 主链路不依赖这些任务
- Windows 首发即冻结的标识（凭据目标名、%APPDATA% / %LOCALAPPDATA% 分工、AppId、可执行文件名、更新清单地址、内嵌公钥、稳定安装路径）发错后只能靠迁移代码补救
- UIA 读选区、选区写回、Windows.Media.Ocr 质量、EdDSA 更新验签都没有 Hex 先例；Hex 的 Windows 更新器信任的是 Authenticode 签发者而非 EdDSA，只能借鉴其版本目录与指针切换
- 未签名首发时，开启 Smart App Control 的 Windows 11 会直接拦截；全局键盘钩子加 SendInput 可能被安全软件误报（未取证）
- 需要多台真机：Windows 11、最低版本机器、混合 DPI 双屏、HDR 屏、管理员与标准账户；没有设备时，P3-42 至 P3-47 都无法完成
- 已核实：Rune 的 single_instance 在 Windows 上经 windows::claim 实现；KeyPolicy::OnDemand 在 Windows 上只在系统允许取前台时生效。未核实：rune::Tray、App::global_shortcut、register_shortcut / allow_unmodified_shortcuts 在 Windows 上的实际行为，以及 rune::login_item 的真机表现
- 阶段 3 的根任务依赖 P2-29（含 SwiftUI 删除与观察期），Windows 开工可能晚于预期；若维护者想提前，需要另定一个不绕过阶段 2 止损关口的依赖

### 任务详情

<a id="p3-01"></a>

#### P3-01 阶段 3 开工：拍板 §11 第 9–14 条并回写方案

依赖：P2-29, P0-47 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-9][待定 §11-10][待定 §11-11][待定 §11-12][待定 §11-13][待定 §11-14] 维护者依据两份材料拍板：阶段 0 的 Windows 限时验证结论（P0-47 汇总的覆盖率矩阵、写回双通道试验、OCR 样张、覆盖层三项、钩子延迟、transcribe.cpp Windows CI 编译）和阶段 2 出口（P2-29）。逐条写回 docs/CROSS-PLATFORM.md §4「Win 首版」列、§9、§11：(9) 代码签名路线（开源免费签名 / 托管签名 / 未签名首发），未签名时 Windows 版是否改为手动触发发版；(10) 静默替换走键盘通道，还是首版只做浮窗「替换原文」；(11) 默认键位表（建议起点：语音按住右 Ctrl，其余用 Ctrl+Alt 组合），以及是否允许单按 / 连按 Alt、Win 这类要吞键的手势；(12) 语音、朗读、原地替换、ARM64 哪些首版做，Windows 最低系统版本；(13) 更新清单格式（独立 Windows 清单，还是共用 appcast 并标 sparkle:os="windows"，后者须用 Sparkle 2.10 实测），以及清单的 EdDSA 私钥复用 Sparkle 私钥还是另建；(14) umuo:// 首版不注册（建议）。另记下两项：§11-3「Rune 连续 N 周无法升级」在阶段 3 沿用的值；限时验证失败项（§11-7）在阶段 3 收窄后的范围。本阶段各任务以这里的结论为准。结论为「不做」的任务按各自 description 写明的方式关闭，并在 P3-51 记为满足。只改 .md，不触发发版。

改动：`docs/CROSS-PLATFORM.md §4 §9 §11`

参照：docs/CROSS-PLATFORM.md §4 §9 §11；P0-47 阶段 0 结论

验收：

- §11 第 9–14 条每条都有结论与日期；依赖未拍板项的任务不得开工
- §4 Windows 行的「待定」全部改为做 / 晚做 / 不做
- 清单私钥来源、Windows 最低版本、ARM64 结论都已写明

验证：文档评审；维护者在 PR 中确认

<a id="p3-02"></a>

#### P3-02 真机准备：Windows 设备、显示器与测试账户

依赖：P3-01, PM1-10 · agent 可独立完成：否 · 触发发版：否 · 规模：S

阶段 3 各真机任务的前置，由维护者准备并记录：Windows 11 x64 真机（记下 Smart App Control 状态）；P3-01 定下的最低系统版本的机器或虚拟机；混合 DPI（100% + 150%）双显示器和一台 HDR 显示器；标准（非管理员）账户与管理员账户各一个；中日韩输入法与 Windows.Media.Ocr 语言组件；更新演练用的测试 GitHub 仓库或测试清单地址（不得用 youming-ai/umuo 的 Latest）。若 P3-01 决定首版做语音，再加麦克风，以及有 / 无 Vulkan 驱动的机器各一台。

改动：`docs/release/NATIVE-WALKTHROUGH.md（准备节记录设备）`

验收：

- 设备清单与系统版本号写进走查手册「准备」节
- 测试仓库 / 测试清单地址可用，且与正式 Release 隔离

验证：人工核对

<a id="p3-03"></a>

#### P3-03 Windows 走查手册：先定条目编号

依赖：P3-01, P1-02 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 docs/release/NATIVE-WALKTHROUGH.md 新增「Windows 走查」一节，条目 W1–W13：安装卸载、划词与浮窗、撰写窗与粘贴、截图 OCR、语音、快捷键与 Esc、凭据、自启与单实例、更新、提权窗口 / UIPI、多显示器混合 DPI 与 HDR、界面语言与 Narrator / 高对比度 / 减少动画、性能四项。每条写前置条件、操作和期望结果。P3-01 定为「不做」的能力写成「确认入口不存在」。必含：管理员窗口前台时的划词 / 替换 / 按住说话；混合 DPI 与 HDR 截图；中日韩 OCR；登录自启实测；点复制后原应用仍在前台；Esc 能关闭；编辑框可用中文输入法；引导只检查麦克风隐私开关。性能用 release 包测空闲工作集、空闲 CPU、安装包体积、冷启动到可响应快捷键的时间。只改 .md，不触发发版。

改动：`docs/release/NATIVE-WALKTHROUGH.md`

参照：docs/release/NATIVE-WALKTHROUGH.md 现有结构

验收：

- W1–W13 每条都有编号、前置条件、操作和可观察的期望结果
- 覆盖 §7 阶段 3 退出条件的全部必含用例
- 性能一节写明测量方法与工具

验证：文档评审；条目在 P3-42–P3-47 执行

<a id="p3-04"></a>

#### P3-04 发版隔离：Windows 专用路径排出 release.yml，并一次落下 Windows 依赖与模块桩

依赖：P3-01 · agent 可独立完成：是 · 触发发版：是 · 规模：S

阶段 2 切换 PR（P2-20）之后，release.yml 的 push 触发路径预计包含 apps/desktop/**。不处理的话，阶段 3 的 Windows 代码每合入一次，都会给 macOS 用户发一版，并让他们多做一次 Keychain 重新授权。本任务一次做完三件事：(1) 在 release.yml 的 paths 里排除 apps/desktop/src/platform/windows/**、apps/desktop/packaging/windows/**、.github/workflows/release-windows.yml，并同步 ci.yml 的 paths-ignore 约定；(2) 在 apps/desktop/Cargo.toml 一次加齐阶段 3 预计要用的 windows-rs feature（UI Automation、KeyboardAndMouse、DataExchange、Gdi / Dxgi、HiDpi、Media.Ocr、Media.SpeechSynthesis、Security.Credentials、Registry、Threading，若做语音再加 transcribe-cpp 的 vulkan feature）和 cfg(windows) 依赖，后续任务就不必再改 Cargo.toml / Cargo.lock；(3) 在 platform/mod.rs 写 cfg(windows) 的模块声明，并在 platform/windows/ 下建各模块空桩。改 release.yml 本身就会触发发版，所以本任务随批次 W-A 合入：P3-01 之后第一次正常 macOS 客户端发版时攒批，本地合并后一次推送。此后约定：Windows 专用代码只放 platform/windows/ 与 packaging/windows/。

改动：`.github/workflows/release.yml`；`.github/workflows/ci.yml`；`apps/desktop/Cargo.toml`；`apps/desktop/Cargo.lock`；`apps/desktop/src/platform/mod.rs`；`apps/desktop/src/platform/windows/`

参照：.github/workflows/release.yml 现有 paths；.github/workflows/ci.yml

验收：

- 只改 platform/windows 的试验提交不会触发 Release 工作流（用 dry-run 或 paths 过滤校验）
- macOS release 包的二进制里没有 Windows 代码（cfg 编译检查）
- Windows CI job 编译通过，各模块桩可供后续任务填充

验证：apps/desktop 的 macOS + Windows CI 全绿；用脚本或 act dry-run 校验 release.yml 的 paths

<a id="p3-05"></a>

#### P3-05 兼容：Windows 配置与数据目录（macOS 分支一字不改）

依赖：P3-01, P1-15 · agent 可独立完成：是 · 触发发版：是 · 规模：S

P1-15 已把配置目录解析移入 umuo-app，这里补上 Windows 分支：settings.json 与 history.db 放 %APPDATA%\umuo；语音模型、日志与更新暂存放 %LOCALAPPDATA%\umuo。macOS 分支、config_dir_for，以及「目录以 /Library/Application Support/app.umuo.desktop 结尾」的自检都不变。取目录用已有依赖或 SHGetKnownFolderPath，不新增依赖。目录名首发即冻结。改动在 crates/umuo-app/src，随批次 W-B 合入：P3-42 升级演练之前最后一次正常 macOS 客户端发版时攒批，赶不上就顺延，不单独发零改动版本。

改动：`crates/umuo-app/src/paths.rs`；`apps/desktop/src/platform/windows/`

参照：crates/umuo-app/src/paths.rs

验收：

- 现有 macOS 路径断言原样通过
- Windows 路径拼接有单测，注入 APPDATA / LOCALAPPDATA 的值断言结果
- Windows 首次启动后，history.db 由 umuo-store 现有迁移建成，并可读写

验证：bun run test:rust；Windows CI cargo test；走查 W1

<a id="p3-06"></a>

#### P3-06 兼容：Windows 默认键位与系统保留键表

依赖：P3-01, P1-08, P1-20 · agent 可独立完成：是 · 触发发版：是 · 规模：M

[待定 §11-11] P1-08 已把默认键位与冲突表下沉并按平台分支，这里填 Windows 的值。settings.rs 的默认函数按 cfg 给 Windows 表（建议起点：语音按住右 Ctrl，其余用 Ctrl+Alt 组合）。macOS 现值（Ctrl Ctrl、Alt Alt、Alt+Cmd+O、Fn、RightCmd 等）与 settings.rs 现有断言都不变。已保存的键位字符串格式不变：Cmd / Super 记号在 Windows 上映射为 Win 键；默认值只影响新装。补 Windows 系统保留键表（Win+L、Alt+Tab、PrtSc、Win+V 等）和显示名（Ctrl / Alt / Win，不用 ⌃⌥⌘）。若 §11-11 不允许吞键手势，默认表不得用单按 / 连按 Alt、Win。改动在 crates/umuo-app/src，随批次 W-B 攒批合入。

改动：`crates/umuo-app/src/settings.rs`；`crates/umuo-app（P1-08 下沉的冲突 / 格式模块）`；`crates/umuo-core/src/hotkey.rs（只加测试）`

参照：crates/umuo-app/src/settings.rs 默认键位（第 212 行附近）；crates/umuo-core/src/hotkey.rs

验收：

- macOS 默认值断言不变
- cfg(windows) 下的默认值等于 P3-01 定的表，有单测
- 保留键冲突检查有单测
- 含 Cmd 记号的旧字符串在 Windows 上解析为 Win 修饰键

验证：bun run test:rust；Windows CI cargo test

<a id="p3-07"></a>

#### P3-07 Windows Capabilities 取值、入口显隐、引导与界面语言回落

依赖：P3-01, P1-05, P1-52, P1-03 · agent 可独立完成：是 · 触发发版：是 · 规模：M

[待定 §11-10][待定 §11-12][待定 §11-14] 在 platform/windows 填写 Capabilities：replace、voice、speak、updater、hotkey_recorder、permissions、deep_link 等，取值来自 P3-01。deep_link 首版按 §11-14 的建议为 false，不注册 umuo://。权限页与引导的权限步只保留麦克风隐私开关检查，voice 关闭时整步隐藏。Keychain「升级后重新授权提示」在 Windows 上不出现。界面语言按 GetUserDefaultUILanguage 映射到九种语言之一，映射不到时回落英文。元素树测试沿用 P1-05 的基建：逐项关闭能力，断言菜单、设置、引导、快捷面板里都没有对应入口。改 ui/ 共享代码（引导步骤、语言映射）的部分随批次 W-B 攒批合入。

改动：`apps/desktop/src/platform/windows/mod.rs`；`apps/desktop/src/ui/onboarding/`；`apps/desktop/src/ui/（元素树测试）`

参照：docs/CROSS-PLATFORM.md §3 Capabilities、§4 权限行与 Keychain 重新授权行

验收：

- 逐项关闭能力的元素树测试通过
- Windows 引导里没有辅助功能、屏幕录制、输入监控页
- 系统语言不在九种之内时界面显示英文，有单测
- Windows 上不显示 Keychain 重新授权提示

验证：Windows CI 运行 Rune 无窗口元素树测试；走查 W1、W12

<a id="p3-08"></a>

#### P3-08 兼容：凭据管理器存 API Key

依赖：P3-04, P0-40, P1-48 · agent 可独立完成：是 · 触发发版：否 · 规模：M

platform/windows 实现 Credentials：用 rune::credentials，每个供应商一条，目标名 app.umuo.desktop/<供应商 id>，首发后冻结。要移植的行为：「读不出」与「未配置」分开返回；保存失败时回滚旧值；调用串行（AccessGate 的等价物）；Host 的 api_key 回调不弹框、不等 UI 线程；配置、日志、历史都不记录 Key。凭据管理器没有按应用的访问控制，隐私说明要如实写明。解锁弹框是否阻塞列为 P3-45 的真机项。只改 platform/windows/**（P3-04 合入后已从 release.yml 触发路径排除）；若实现中需要新增依赖或改共享代码，该部分随批次 W-B 攒批合入。

改动：`apps/desktop/src/platform/windows/credentials.rs`；`docs/CROSS-PLATFORM.md §6`

参照：rune/crates/rune/src/credentials.rs

验收：

- 三个供应商的 Key 逐个读取、改写、删除其一，其余不受影响（集成测试用临时目标名，结束时清理）
- 目标名格式有单测
- 读失败时界面显示「读不出」，不显示「未配置」

验证：Windows CI 跑替身单测，加一组真实 CredRead/CredWrite 集成测试；走查 W7

<a id="p3-09"></a>

#### P3-09 单实例与启动参数（Windows）

依赖：P3-04, P1-04 · agent 可独立完成：是 · 触发发版：是 · 规模：S

用 Rune 的 single_instance 保证只运行一个实例（已在 open_url/instance.rs 核实：Windows 上经 windows::claim 实现），后启动的实例把 --settings 等启动参数转给已运行的实例；退出前调用 release_instance。id 用 app.umuo.desktop，开发构建另用 id，以便两者并存。--settings、--hotkeys / --no-hotkeys、--preview-* 在 Windows 上的行为保持不变。改 P1-04 共享启动流程的部分随批次 W-B 攒批合入。

改动：`apps/desktop/src/platform/windows/instance.rs`；`apps/desktop/src/main.rs`

参照：rune/crates/rune/src/open_url/instance.rs single_instance / release_instance

验收：

- 连续启动两次只有一个进程，第二次的 --settings 打开已运行实例的设置窗
- 开发构建与正式构建可以并存

验证：Windows CI 两进程集成测试；走查 W8

<a id="p3-10"></a>

#### P3-10 兼容：Windows 可执行文件身份（版本资源与应用清单）

依赖：P3-01, P3-04 · agent 可独立完成：是 · 触发发版：是 · 规模：S

[待定 §11-12] Windows 上相当于 Info.plist 的部分单列为一个任务：可执行文件名 umuo.exe；版本资源（FileDescription、ProductName、X.Y.Z 格式的 ProductVersion，与 macOS 同一版本号来源）；应用清单（dpiAwareness 设为 PerMonitorV2；requestedExecutionLevel 为 asInvoker，不申请 uiAccess；supportedOS 按 P3-01 定的最低版本）；图标。以上首发即冻结。资源由 apps/desktop/build.rs 在 cfg(windows) 下嵌入；改 build.rs 的部分随批次 W-B 攒批合入。清单与 .rc 文件放 packaging/windows/。

改动：`apps/desktop/build.rs`；`apps/desktop/packaging/windows/umuo.manifest`；`apps/desktop/packaging/windows/umuo.rc`；`apps/desktop/packaging/windows/icon.ico`

参照：hex/build.rs

验收：

- 打包自检读出 exe 的 FileDescription、版本号，以及清单里的 DPI 与 asInvoker 设置，并逐项断言
- 版本号与 macOS 构建同源

验证：Windows CI 打包后用 PowerShell 读版本资源与清单并断言；走查 W1

<a id="p3-11"></a>

#### P3-11 安装包：每用户安装、版本目录与稳定路径

依赖：P3-04, P3-05, P3-10 · agent 可独立完成：是 · 触发发版：否 · 规模：L

[待定 §11-12][待定 §11-14] 参考 Hex 的 packaging/windows/hex.iss 写 Inno Setup 安装脚本。PrivilegesRequired=lowest，装在用户目录；版本目录加 current 指针，开始菜单快捷方式与自启项都指向稳定路径。AppId 生成一次后写进注释永久冻结，保证升级是覆盖安装而不是装成第二份。卸载时删除 Run 键与快捷方式，%APPDATA%\umuo 默认保留。按 §11-14 不写 umuo:// 协议键。MinVersion 取 P3-01 定的最低系统版本。安装包语言覆盖九种界面语言里 Inno 支持的部分，其余回落英文（§10）。脚本放 packaging/windows/，不触发发版。

改动：`apps/desktop/packaging/windows/umuo.iss`；`apps/desktop/packaging/windows/build-installer.ps1`

参照：hex/packaging/windows/hex.iss

验收：

- 标准账户能安装、启动、卸载
- 覆盖安装后「应用和功能」里只有一项，设置与历史保留
- 卸载后 Run 键与快捷方式消失，%APPDATA%\umuo 仍在
- 注册表里没有 umuo 协议键

验证：Windows CI 冒烟：静默安装 → 启动探针 → 静默卸载；走查 W1

<a id="p3-12"></a>

#### P3-12 兼容：Windows 开机自启

依赖：P3-09, P3-11 · agent 可独立完成：是 · 触发发版：否 · 规模：S

用 rune::login_item（HKCU Run）实现开机自启，值指向 P3-11 的稳定路径，不指向带版本号的目录。isEnabled 以注册表为准，且必须指向当前的稳定路径；指向别处时视为关闭，并允许修复。用户在任务管理器里禁用时，按 RequiresApproval 显示提示。Rune 自述这部分未做真机验证，由 P3-45 实测。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/autostart.rs`

参照：rune/crates/rune/src/login_item.rs；hex/src/windows/login_item.rs

验收：

- 打开自启后注销再登录，只有一个进程，托盘图标出现
- 关闭自启后 Run 值被删除
- 更新切换版本后，自启仍启动新版本

验证：Windows CI 用替身注册表跑单测；走查 W8

<a id="p3-13"></a>

#### P3-13 托盘与菜单（Windows），含「跟随系统」外观

依赖：P3-07, P0-37, P1-39, P1-45 · agent 可独立完成：是 · 触发发版：否 · 规模：S

在 P0-37 的托盘上补齐：rune::Tray 扁平菜单按 Capabilities 显隐（P3-07）；暂停、设置、历史、更新、退出都可用；菜单文字用当前界面语言；深色和浅色任务栏下图标都清楚。三种外观里的「跟随系统」在 Windows 上读 AppsUseLightTheme，并随系统设置切换；若 Rune 已经处理，只补测试。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/tray.rs`；`apps/desktop/packaging/windows/（托盘图标）`

参照：hex/src/windows/rune.rs

验收：

- 九种语言下菜单文字都正确
- 暂停后组合键与钩子都注销
- 深浅任务栏下图标可辨认，「跟随系统」随设置切换

验证：Windows CI 菜单构造单测；走查 W1、W12

<a id="p3-14"></a>

#### P3-14 组合键快捷键（Windows）

依赖：P3-04, P3-06, P0-38, P1-30 · agent 可独立完成：是 · 触发发版：否 · 规模：M

已保存的键位字符串经 parse_hotkey / parse_combo 映射到 App::global_shortcut（底层是 RegisterHotKey）。落实开发构建的四条规则：暂停时注销；逐键清空的键不注册，也不记为注册失败；录键期间挂起全部快捷键；开发构建默认不注册（--hotkeys / --no-hotkeys）。某个键被其他程序占用时，设置页显示原因，其余键照常工作。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/hotkeys.rs`

验收：

- 五个组合键动作都能触发
- 某个键被占用时设置页给出提示，其余键正常
- 清空的键不注册，也不报错

验证：Windows CI 跑映射与注册计划的单测（替身注册器）；走查 W6

<a id="p3-15"></a>

#### P3-15 低级键盘钩子产品化：按住与连按修饰键

依赖：P3-04, P3-06, P0-38, P1-31 · agent 可独立完成：是 · 触发发版：否 · 规模：L

[待定 §11-11] 在 P0-38 原型上做成产品。WH_KEYBOARD_LL 装在专用线程的消息循环上，回调只记状态、不做 I/O；带 LLKHF_INJECTED 的事件不计入；前台切换与定时器触发重新挂钩（看门狗）；按住说话加超时兜底；排除 AltGr（LCtrl+RAlt）。§11-11 允许吞键手势时，单按 / 连按 Alt、Win 要吞掉松开事件，避免弹出开始菜单；不允许时只支持 Ctrl、Shift 与右侧修饰键，录键器拒绝其余手势。连按判定复用 umuo-app 的规则。不用 Rune 的 global_double_press。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/input/`

参照：hex/src/windows/input/（rearm.rs、watchdog.rs）

验收：

- 连按 Ctrl 触发划词，普通的 Ctrl+C 不误触发
- 按住语音键超过上限时自动结束
- 德语键盘布局下按 AltGr 不触发任何动作
- 钩子被系统摘除后，看门狗在约定时间内重装

验证：Windows CI 用合成事件序列跑单测（含 INJECTED、AltGr、自动重复）；走查 W6（含钩子延迟测量）

<a id="p3-16"></a>

#### P3-16 前台应用名、取词黑名单与前台变化监听

依赖：P3-04, P0-39 · agent 可独立完成：是 · 触发发版：是 · 规模：M

实现 FrontmostWatcher 和 Host 的前台应用名：取焦点控件所属进程的 exe 的 FileDescription，取不到用 exe 名；前台变化用 SetWinEventHook(EVENT_SYSTEM_FOREGROUND) 监听。默认黑名单补上 Windows 项（密码管理器、远程桌面客户端等，名单写进 PR），按 cfg 放在 umuo-app 的 default_selection_blacklist 里。在 PR 与 §4 写明「读取之前拦截」在 Windows 上是否成立，即黑名单判定是否先于任何 UIA 读取调用。改 crates/umuo-app/src 的部分随批次 W-B 攒批合入。

改动：`apps/desktop/src/platform/windows/frontmost.rs`；`crates/umuo-app/src/settings.rs（default_selection_blacklist 的 Windows 分支）`；`docs/CROSS-PLATFORM.md §4`

参照：crates/umuo-app/src/settings.rs default_selection_blacklist

验收：

- 黑名单里的应用在前台时，日志里没有 UIA 读取调用
- 历史记录的来源应用显示 FileDescription 名称
- 前台切换事件能驱动自动收起

验证：bun run test:rust；Windows CI 名称解析单测；走查 W2

<a id="p3-17"></a>

#### P3-17 可交互覆盖层产品化：键盘策略与归还前台

依赖：P3-04, P0-37, P1-41, P1-42 · agent 可独立完成：是 · 触发发版：否 · 规模：L

在 P0-37 原型上，把翻译浮窗、撰写窗和 OCR 编辑态做成产品。默认 KeyPolicy::None：可点击、不激活窗口、不改变前台。需要键盘时用 KeyPolicy::OnDemand + request_keys；在 Windows 上，request_keys 只在系统允许本进程取前台时生效，点击则一定生效。若策略不能在运行时切换，就为编辑态另建一个覆盖层，退出编辑后把前台还给原应用。视图复用 P1-41 / P1-42。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/overlay.rs`

参照：rune/crates/rune/src/overlay/options.rs KeyPolicy；hex/src/rune_hud.rs

验收：

- 点复制后 GetForegroundWindow 不变
- 撰写窗里能用微软拼音和日文输入法输入，候选窗位置正确
- 退出 OCR 编辑后前台回到原应用

验证：Windows CI 跑无窗口元素树测试；走查 W2、W3、W12

<a id="p3-18"></a>

#### P3-18 覆盖层定位：Per-Monitor V2 DPI 与截图排除

依赖：P3-17, P1-07, P1-27 · agent 可独立完成：是 · 触发发版：否 · 规模：M

浮窗按选区外框或鼠标位置定位，在混合 DPI 的多显示器上换算正确；几何规则复用 umuo-app::panel 的 PanelRules（P1-07）。所有自家浮层都设置 WDA_EXCLUDEFROMCAPTURE，截图时不会被截进去。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/overlay.rs`；`apps/desktop/src/platform/windows/monitors.rs`

验收：

- 在 100% 与 150% 两块显示器之间，浮窗都出现在选区旁且不越出屏幕
- 截图里没有 umuo 的浮层

验证：bun run test:rust（PanelRules）；Windows CI 坐标换算单测；走查 W11

<a id="p3-19"></a>

#### P3-19 全局 Esc 认领路由（Windows）

依赖：P1-09, P3-14, P3-17 · agent 可独立完成：是 · 触发发版：否 · 规模：S

有浮层认领时才注册 Esc，无人认领即注销：用 register_shortcut / unregister_shortcut 并开 allow_unmodified_shortcuts，路由用 P1-09 的 Claims。输入法组字中按 Esc 只取消组字；截图框选期间浮窗让出 Esc。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/escape.rs`

验收：

- 浮窗关闭后，前台应用能收到 Esc
- 多个浮层同时可见时，按最近认领的顺序处理
- 组字中按 Esc 不关闭撰写窗

验证：bun run test:rust（Claims）；走查 W6

<a id="p3-20"></a>

#### P3-20 读选区产品化：UIA TextPattern、超时与选区外框

依赖：P3-04, P0-39, P3-16 · agent 可独立完成：是 · 触发发版：否 · 规模：L

在 P0-39 原型上做成产品。UIA 调用放在专用 MTA 线程，设置 IUIAutomation2 的连接超时与事务超时，并加截止时间；超时或读空（Chromium / Electron 首次请求时才建无障碍树）即降级到 P3-22。SelectionBounds 用 TextRange 的外框，取不到时退回鼠标旁。读取时记下 RuntimeId，供写回与语音交付的守卫使用。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/selection.rs`；`apps/desktop/src/platform/windows/uia/`

参照：hex/src/accessibility/uia.rs（超时与独立线程的做法）

验收：

- 更新记事本、Edge、Chrome、VS Code、Word、Windows Terminal 的覆盖率矩阵
- 目标进程挂起时，在截止时间内降级，界面不卡
- 浮窗出现在选区下方；取不到外框时出现在鼠标旁

验证：Windows CI 用替身 UIA 测超时；走查 W2

<a id="p3-21"></a>

#### P3-21 安全输入：UIA IsPassword 覆盖全部调用点

依赖：P3-20 · agent 可独立完成：是 · 触发发版：否 · 规模：S

用焦点元素的 IsPassword 判断密码框。覆盖全部调用点：取词、整框替换、浮窗替换、撰写粘贴的最终核验、语音交付，与 macOS AX.isSecureInput 的调用点一一对应。在 §4 写明 Windows 没有全局安全输入状态。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/secure_input.rs`；`docs/CROSS-PLATFORM.md §4`

验收：

- 在网页密码框和 Win32 密码框上，取词、替换、粘贴、语音交付都被拒绝，并说明原因
- 调用点对照表写进 PR

验证：Windows CI 替身测试，逐个调用点断言会走到检查；走查 W3

<a id="p3-22"></a>

#### P3-22 Ctrl+C 降级取词与剪贴板守卫（Windows）

依赖：P1-13, P0-40, P3-15, P3-20 · agent 可独立完成：是 · 触发发版：否 · 规模：L

按 P1-13 的规则做 Windows 适配：进程级剪贴板互斥锁；用 GetClipboardSequenceNumber 判断是否被改动；用低级钩子只读监听用户干预（排除 LLKHF_INJECTED 与自动重复，监听失效时按有干预处理）；发键前等用户松开修饰键，最多 2 秒；读取期间序列号变化就重读；源应用只写入非文本时还原原剪贴板；临时内容排除剪贴板历史与云同步。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/clipboard.rs`；`apps/desktop/src/platform/windows/copy_guard.rs`

参照：hex/src/windows/paste.rs；hex/src/keyboard.rs

验收：

- 降级取词后原剪贴板被还原，Win+V 历史里看不到临时内容
- 取词过程中用户按键或点击，不会覆盖用户的新内容
- 按住 Ctrl 发起划词不产生误触

验证：bun run test:rust（规则）；Windows CI 用替身剪贴板测适配层；走查 W2

<a id="p3-23"></a>

#### P3-23 受控粘贴与剪贴板还原（撰写窗粘回）

依赖：P3-21, P3-22, P1-29 · agent 可独立完成：是 · 触发发版：否 · 规模：M

整个事务持有剪贴板锁；等锁与快照之后，再次核验目标窗口与取消状态，并检查 IsPassword；写入的内容标为临时内容（排除历史与云同步）；用 SendInput 发 Ctrl+V，终端发 Ctrl+Shift+V；1 秒后仅在序列号未变时还原；远程桌面客户端延迟粘贴与还原。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/paste.rs`

参照：hex/src/windows/paste.rs；hex/src/paste/clipboard_restore.rs

验收：

- 记事本、Edge、VS Code、Windows Terminal 都能粘贴，原剪贴板随后被还原
- 粘贴前用户改了剪贴板，则不还原
- 目标是密码框时拒绝并说明原因

验证：bun run test:rust；Windows CI 替身测试；走查 W3

<a id="p3-24"></a>

#### P3-24 自动收起：切换应用与点击外部

依赖：P3-16, P3-17, P1-32 · agent 可独立完成：是 · 触发发版：否 · 规模：S

前台变化（P3-16）或全局鼠标按下（WH_MOUSE_LL，回调只记状态）时收起浮窗；钉住或框选进行中不收；自动收起不作废之后的快捷键。规则复用 umuo-app::panel。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/outside_click.rs`

验收：

- 切到其他应用后浮窗收起
- 在源应用内点浮窗外的位置，浮窗收起
- 钉住后切换应用不收起

验证：bun run test:rust；走查 W2

<a id="p3-25"></a>

#### P3-25 原地写回（按 §11-10 决定）

依赖：P3-20, P3-21, P3-23, P0-41, P1-28 · agent 可独立完成：是 · 触发发版：否 · 规模：L

[待定 §11-10] 按 §11-10 的三种结论处理。决定做静默替换：整框替换用 ValuePattern.SetValue；选区替换在守卫通过后走键盘通道（SendInput Unicode 键入或受控粘贴，取阶段 0 P0-41 选定的那种）；控件身份用 RuntimeId / CompareElements 核验；这里不存在 macOS「没有 ⌘V 兜底」的前提，所以守卫要求与粘贴相同。决定首版只做浮窗「替换原文」：silentReplace 入口经 Capabilities 隐藏，本任务只实现浮窗按钮这一条路径，守卫相同。决定完全不做：关闭本任务，P3-51 记为满足。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/write_back.rs`

验收：

- 记事本与 Edge 文本框中只替换选区，其余内容不变
- 写回前切到同一应用的另一个输入框时拒绝，原文不变
- 写回失败时原文不变，译文可复制

验证：Windows CI 守卫替身测试（对应 FocusIdentityTests）；走查 W2、W10

<a id="p3-26"></a>

#### P3-26 提权窗口（UIPI）统一降级与提示

依赖：P3-15, P3-23, P1-03 · agent 可独立完成：是 · 触发发版：是 · 规模：S

已知限制：不申请 uiAccess，也不以管理员身份运行。前台进程的完整性级别高于 umuo，或 SendInput 返回的数量不足时，划词、替换、粘贴、语音交付统一给出明确提示，译文留在剪贴板；按住说话收不到松开事件时，靠 P3-15 的超时兜底结束。新增的九语言错误文案键在共享文案目录里，随批次 W-B 攒批合入。

改动：`apps/desktop/src/platform/windows/integrity.rs`；`apps/desktop 文案目录（新增错误键）`

验收：

- 管理员身份的记事本在前台时，各入口都给出提示且不卡死
- 九语言键齐全测试通过

验证：Windows CI 完整性级别判定单测；走查 W10

<a id="p3-27"></a>

#### P3-27 截图框选：定格帧与 Rune 全屏框选层

依赖：P3-17, P3-18, P1-33 · agent 可独立完成：是 · 触发发版：否 · 规模：L

先比较两种方案，取简单的一种：取一帧定格图（BitBlt / DXGI）加 Rune 全屏层框选，或 Graphics Capture。覆盖多显示器、混合 DPI 和 HDR（HDR 下不发白）。落实两端共同的截图规则：框选期间浮窗不自动收起，并让出 Esc；OCR 回调按触发序号丢弃过期结果。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/capture.rs`

参照：hex/crates/capture/src/capture/windows.rs（录屏，非定格截图）

验收：

- 跨两块不同 DPI 的显示器框选，截到的像素区域与框选区域一致
- HDR 屏上截图文字可读
- 框选中按 Esc 只取消框选
- 过期的 OCR 结果被丢弃

验证：Windows CI 坐标与裁剪单测；走查 W4、W11

<a id="p3-28"></a>

#### P3-28 OCR：Windows.Media.Ocr 与识别语言选择

依赖：P3-27, P0-42 · agent 可独立完成：是 · 触发发版：是 · 规模：M

实现 Ocr。Windows.Media.Ocr 一个引擎只识别一种语言、不能自动检测，所以识别语言由用户选，默认按系统语言与已安装的识别语言给出。设置里列出可用语言；缺语言组件时引导去系统设置安装；浮窗标注识别质量。新增的设置字段在 umuo-app 里是可选字段，保留未知字段；若观察期守卫 P2-06 仍生效，须遵守。改 crates/umuo-app/src 与 ui/settings 的部分随批次 W-B 攒批合入。

改动：`apps/desktop/src/platform/windows/ocr.rs`；`apps/desktop/src/ui/settings/（识别语言）`；`crates/umuo-app/src/settings.rs（新增可选字段）`

验收：

- 中日韩英样张的识别结果记入走查，并与 Vision 对比
- 系统未装日语识别组件时，选日语会给出安装指引
- 旧 settings.json 读入后往返不变

验证：bun run test:rust；Windows CI 用内置样张跑识别冒烟；走查 W4

<a id="p3-29"></a>

#### P3-29 朗读：WinRT SpeechSynthesizer（按 §11-12 决定）

依赖：P3-07, P1-10, P1-34 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-12] 首版做朗读时：用 WinRT SpeechSynthesizer，发音人按 P1-10 的 SpeechRules Windows 表挑选，缺少对应语言时回落默认语音并提示。首版不做时：只确认 Capabilities.speak=false 隐藏了朗读按钮、speakHotkey 和词卡发音（由 P3-07 的元素树测试覆盖），本任务关闭，P3-51 记为满足。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/speech.rs`

验收：

- 英、中、日译文能朗读，再按一次停止
- 缺少对应语音时提示并回落
- 不做时元素树里没有朗读入口

验证：bun run test:rust（SpeechRules）；走查 W2

<a id="p3-30"></a>

#### P3-30 录音：cpal（WASAPI）、设备选择与麦克风隐私开关（按 §11-12 决定）

依赖：P3-07, P1-35, P1-36 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-12] 首版做语音时：cpal 走 WASAPI，采 16 kHz 单声道。麦克风设备在 Windows 上存设备 id，macOS 保存的 CoreAudio UID 视为无效，回落默认设备。检测系统隐私开关关闭麦克风的情况，并引导到 ms-settings:privacy-microphone。临时音频文件限制访问权限（等同 0600），结束或取消即删。首版不做时：关闭本任务（voice=false 由 P3-07 覆盖），P3-31、P3-32 一并关闭。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/audio.rs`

参照：hex/src/audio/

验收：

- 切换默认输入设备后，下一次录音使用新设备
- 隐私开关关闭时，按住语音键显示引导
- 临时文件在结束或取消后删除

验证：Windows CI 设备回落单测；走查 W5

<a id="p3-31"></a>

#### P3-31 本地转写：transcribe-cpp 的 Vulkan 与 CPU 回落（按 §11-12 决定）

依赖：P3-30, P3-05, P0-43, P1-37 · agent 可独立完成：是 · 触发发版：是 · 规模：M

[待定 §11-12] 首版做语音时：用 transcribe-cpp 0.4.1，x64 开 vulkan feature，运行时探测失败则回落 CPU，并在设置里显示当前后端；分发构建加 GGML_NATIVE=OFF，官网写明 AVX2 下限；不跟 Hex 的 fork。模型下载与卸载用 umuo-app 的 voice_session/model.rs，模型存在 %LOCALAPPDATA%\umuo。vulkan feature 若没在 P3-04 一并加入，Cargo.toml 的改动随批次 W-B 攒批合入。首版不做时关闭本任务。

改动：`apps/desktop/src/platform/windows/transcribe.rs`；`apps/desktop/Cargo.toml（仅当 P3-04 未加 vulkan feature）`

参照：hex/Cargo.toml 中 transcribe-cpp 的 vulkan feature；hex/src/windows/vulkan.rs；hex/src/windows/gpu_fallback.rs

验收：

- 没有 Vulkan 的虚拟机上回落 CPU，设置显示 CPU
- 有 GPU 的真机上显示 Vulkan，并记录首推与热推理时延
- 下载中断后续传，SHA-256 不符即删除

验证：Windows CI 从源码编译并跑 CPU 推理冒烟；走查 W5、W13

<a id="p3-32"></a>

#### P3-32 语音交付到原输入框与语音会话接线（按 §11-12 决定）

依赖：P3-15, P3-20, P3-21, P3-23, P3-31, P1-38, P1-43, P1-44 · agent 可独立完成：是 · 触发发版：否 · 规模：L

[待定 §11-12] 首版做语音时：按键瞬间记录前台 pid、UIA 焦点元素和 RuntimeId。交付前按 umuo-app 的 VoiceDelivery 决策核验：同元素、同窗口、上下文一致、不是密码框；终端与只读控件拒绝；不合成回车。可写控件用 SendInput Unicode 键入或受控粘贴（P3-23）交付。在 §4 列出 Windows 上做不到的核验项。把 P1-43 的语音会话和 P1-44 的语音浮层接到 Windows 平台层。首版不做时关闭本任务。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/voice_delivery.rs`；`docs/CROSS-PLATFORM.md §4`

验收：

- 按住说话后，结果交付到原输入框
- 按键后立刻换了输入框时拒绝交付，结果保留可复制
- 终端与密码框拒绝交付
- 做不到的核验项写进 §4

验证：bun run test:rust（VoiceDelivery 决策）；Windows CI 替身测试；走查 W5、W10

<a id="p3-33"></a>

#### P3-33 人工：代码签名资格申请与凭据配置（按 §11-9 决定）

依赖：P3-01 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-9] 选择签名时：维护者申请 P3-01 选定的开源免费签名或托管签名（先核实资格条件），把凭据配置为 GitHub Actions secrets，只有签名 job 能读取。选择未签名首发时：本任务改为准备官网用的 SmartScreen 放行截图，以及「开启 Smart App Control 的机器不支持」的说明素材。

改动：`GitHub 仓库 secrets`；`site/（未签名时的说明素材）`

参照：hex/docs/windows-signing.md

验收：

- 签名路线：secrets 已配好，试签一个测试 exe 得到 Valid
- 未签名路线：截图与说明素材就绪

验证：人工核对

<a id="p3-34"></a>

#### P3-34 代码签名接入打包（按 §11-9 决定）

依赖：P3-11, P3-33 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-9] 签名路线：编译 job 不持有凭据，由单独的签名 job 签 exe、安装引擎（SignedUninstaller）和安装包，并校验 Authenticode。链路参考 Hex windows-signing.md：sign-windows → setup-engine → sign-windows-engine → installers → sign-windows-installers。未签名路线：跳过签名，在构建摘要里写明「未签名」，RELEASE.md 写明限制，Windows 发版只允许手动触发。只改 packaging/windows/ 与 .md，不触发发版。

改动：`apps/desktop/packaging/windows/`；`docs/release/RELEASE.md`

参照：hex/docs/windows-signing.md

验收：

- 签名路线：Get-AuthenticodeSignature 对 exe、卸载程序、安装包都返回 Valid
- 未签名路线：工作流只有 workflow_dispatch 入口，文档写明限制

验证：Windows CI 签名校验步骤；走查 W1

<a id="p3-35"></a>

#### P3-35 更新器（一）：清单解析与 EdDSA 验签（纯逻辑）

依赖：P3-01, P3-04 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-13] 按 P3-01 定的清单格式（独立 Windows 清单，或共用 appcast 中标 sparkle:os="windows" 的 item）写纯逻辑：解析清单；版本号只升不降（X.Y.Z）；用编进程序的 Ed25519 公钥验证安装包签名（未签名期间这是唯一的校验）；校验 SHA-256；签名路线下再叠加 Authenticode 检查。公钥与清单地址首发后冻结；公钥来源按 P3-01，复用 Sparkle 私钥对应的 SUPublicEDKey 或用新钥。自动检查开关与「不自动安装」的默认值沿用已有设置字段。代码放在 platform/windows/updater/ 下，以 cfg(any(windows, test)) 编入，不触发发版。

改动：`apps/desktop/src/platform/windows/updater/manifest.rs`；`apps/desktop/src/platform/windows/updater/verify.rs`

参照：hex/src/updater/protocol.rs（清单解析）；hex/src/updater/linux.rs（ed25519 验签）

验收：

- 签名正确、签名错误、清单被篡改、版本号更低四种情况都有单测
- 公钥常量有断言测试，防止被误改
- 清单只接受同源的下载地址

验证：在 macOS 与 Windows CI 上跑 cargo test

<a id="p3-36"></a>

#### P3-36 更新器（二）：下载、暂存、指针切换与重启

依赖：P3-35, P3-11 · agent 可独立完成：是 · 触发发版：否 · 规模：L

下载到 %LOCALAPPDATA%\umuo 下的暂存目录，验签通过后写入新版本目录，原子切换 current 指针，再重启进入新版本（Rune 的 Tx::relaunch 与 release_instance 配合）。自启项与快捷方式经稳定路径自动指向新版本。下载或切换失败时，旧版本仍可用。不是从安装布局运行时，只提示去下载。关于页的「检查更新」与菜单的「更新」项接到这里（Capabilities.updater）。只改 platform/windows/**，不触发发版。

改动：`apps/desktop/src/platform/windows/updater/install.rs`

参照：hex/src/updater/windows.rs（版本目录与指针切换）；hex/src/updater/staging.rs

验收：

- 切换过程中强杀进程，下次启动仍是一个可用版本
- 验签失败时不切换，并提示原因
- 更新后自启与开始菜单打开的都是新版本

验证：Windows CI 用本地 HTTP 桩跑集成测试；走查 W9

<a id="p3-37"></a>

#### P3-37 随包第三方许可声明（Windows 目标）

依赖：P3-11, P2-05 · agent 可独立完成：是 · 触发发版：是 · 规模：S

让 scripts/third-party-licenses.ts 能以 Windows target 生成 umuo-desktop 的依赖许可声明（含 windows-rs、Rune 的 git 依赖、transcribe-cpp 的 vulkan 构建），安装包把它装进安装目录的 Licenses/。该脚本在发版触发路径内，随批次 W-B 攒批合入。

改动：`scripts/third-party-licenses.ts`；`apps/desktop/packaging/windows/umuo.iss`

参照：scripts/third-party-licenses.ts

验收：

- Windows 安装目录里有 Licenses/，覆盖全部链接进来的 crate
- macOS 产出的许可声明不变

验证：bun run test:tools；Windows CI 打包后断言 Licenses 存在

<a id="p3-38"></a>

#### P3-38 Windows 发版工作流与清单签名

依赖：P3-04, P3-11, P3-34, P3-35, P3-37 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-9][待定 §11-13] 新建 .github/workflows/release-windows.yml（P3-04 已把它从 release.yml 的触发路径排除）。工作流构建 x64 安装包，接上 P3-34 的签名链，生成 Windows 清单并用 secret 中的 EdDSA 私钥签名，自检「清单签名能用内嵌公钥验过」，然后上传附件。未签名路线只允许 workflow_dispatch。版本号与 macOS 同源。用到的脚本放在 apps/desktop/packaging/windows/，不放 .github/scripts/**（后者在 release.yml 的触发路径内）。

改动：`.github/workflows/release-windows.yml`；`apps/desktop/packaging/windows/`

参照：hex/docs/releasing.md；hex/docs/windows-signing.md

验收：

- 在测试仓库上跑通一次，产物含安装包和签名后的清单
- 清单验签自检失败时工作流变红

验证：在测试仓库手动运行工作流

<a id="p3-39"></a>

#### P3-39 兼容：Windows 发版不碰 macOS 的 Latest、Sparkle feed 与 /download/macos

依赖：P3-38, P2-19 · agent 可独立完成：是 · 触发发版：是 · 规模：M

[待定 §11-13] 背景：release.yml 用 --latest 建 Release。两个 Sparkle feed（releases/latest/download/appcast.xml 与官网 /download/macos/appcast.xml）和官网 /download/macos 都经 releases/latest 解析。Windows Release 一旦被标为 Latest，macOS 的 appcast 就会 404，§6 把这种情况视为不可补救。本任务做三件事：(1) release-windows.yml 建 Release 时显式指定 --latest=false，并加断言；或把 Windows 附件挂到同版本的 macOS Release 上，但不得替换或删除 appcast.xml、umuo.app.tar.gz、dmg。(2) 若 §11-13 选独立清单，确认 Sparkle 读不到 Windows 清单；若选共用 appcast 并标 sparkle:os="windows"，改 scripts/sparkle-appcast.ts 及其测试，并用 Sparkle 2.10 正式版实测 macOS 会忽略这些条目。这部分改动在发版触发路径内，随批次 W-B 攒批合入。(3) 发布后冒烟：两个 feed 仍返回 macOS 的 Sparkle RSS，edSignature 不变（扩展 P2-19 的检查）。

改动：`.github/workflows/release-windows.yml`；`scripts/sparkle-appcast.ts`；`scripts/sparkle-appcast.test.ts`

参照：site/worker/src/releases.ts；.github/workflows/release.yml 第 189 行 --latest；scripts/sparkle-appcast.ts

验收：

- 在测试仓库发一个 Windows 版后，releases/latest 仍指向 macOS 版本
- 现正式 macOS 版手动检查更新时，不出现 Windows 条目
- 工作流里有 latest=false 的断言

验证：bun run test:tools；测试仓库演练后 curl 两个 feed 对比

<a id="p3-40"></a>

#### P3-40 ARM64 构建（仅 CPU，按 §11-12 决定）

依赖：P3-38, P3-31 · agent 可独立完成：是 · 触发发版：否 · 规模：S

[待定 §11-12] 首版做 ARM64 时：release-windows.yml 增加 aarch64-pc-windows-msvc 产物，转写只用 CPU，清单按架构区分下载项，更新器按架构取包。决定晚做时：关闭本任务，在 §4 写明，P3-51 记为满足。不触发 macOS 发版。

改动：`.github/workflows/release-windows.yml`；`apps/desktop/src/platform/windows/updater/`

参照：hex/src/updater/windows.rs TARGET 常量

验收：

- ARM64 机器能安装、启动，并更新到同架构的包
- x64 的清单项不受影响

验证：Windows ARM64 CI 构建；有设备时走查 W1、W9

<a id="p3-41"></a>

#### P3-41 Windows CI：打包冒烟、--selftest 平台探针与 verify 子集（扩展 desktop.yml，不进发版门禁）

依赖：P3-11, P1-56, PM1-02, PM1-08 · agent 可独立完成：是 · 触发发版：否 · 规模：M

扩展 PM1-02 在 .github/workflows/desktop.yml 建的 Windows job（该工作流与 ci.yml / Release 门禁解耦，Windows 失败不挡 macOS 发版），增加三项：打包冒烟（调用 P3-11 的 build-installer.ps1 静默安装 → 启动探针 → 静默卸载）；对已组装的包运行 --selftest（凭据用临时目标名读写、Host 回调、快捷键注册、OCR 语言枚举、朗读引擎枚举，缺组件的项标为跳过）；九语言键齐全测试。Windows 平台探针在 P1-56 的 selftest 框架上注册，代码放 apps/desktop/src/platform/windows/selftest.rs（P3-04 已从 release.yml 触发路径排除）。本机 verify 只改 apps/desktop/scripts/verify.sh：沿用它已有的「非本平台跳过」写法（PM1-02、§8），在 Windows 上跑上述子集；根 package.json 的 verify:desktop 已经调用 verify.sh（PM1-08），无需改 package.json。不改 ci.yml。desktop.yml 与 apps/desktop/scripts/ 都不在 release.yml 触发路径内（P2-03 约定 scripts 不进触发路径），不触发发版；若实现中发现必须改 P1-56 的共享 selftest 框架（platform/windows 之外），那部分单独拆出，随批次 W-B 攒批合入。

改动：`.github/workflows/desktop.yml（Windows job）`；`apps/desktop/scripts/verify.sh`；`apps/desktop/src/platform/windows/selftest.rs`

参照：.github/workflows/desktop.yml（PM1-02）；apps/desktop/scripts/verify.sh（PM1-02 / PM1-08）；docs/CROSS-PLATFORM.md §8

验收：

- desktop.yml 的 Windows job 在 PR 上运行并保持绿色
- --selftest 输出通过 / 跳过 / 失败的计数，有失败时 job 变红
- ci.yml 与根 package.json 未改动；Windows job 失败不影响 ci.yml 与 Release 工作流
- 在 macOS 上跑 bun run verify 时 verify.sh 跳过 Windows 子集，行为不变
- Linux 的 --workspace 门禁不受影响

验证：desktop.yml 的 CI 结果链接写进 PR；在 macOS 本机跑 bun run verify 确认跳过；核对 release.yml paths 不含本任务改动的文件

<a id="p3-42"></a>

#### P3-42 真机：Windows 更新 N → N+1 演练与篡改拒绝

依赖：P3-02, P3-08, P3-12, P3-36, P3-38, P3-39 · agent 可独立完成：否 · 触发发版：否 · 规模：M

在 P3-02 准备的测试仓库 / 测试清单上连发两个版本，走一遍：N 检查到 N+1，下载、验签、切换、重启，设置、历史、三个供应商的 Key 和自启都保留。再发一个篡改了签名的 N+1，确认被拒绝、N 仍可用。更新器坏了之后，重发任何版本用户都收不到，所以这一步必须在首个公开版之前完成。结果写进 RELEASE.md。

改动：`docs/release/RELEASE.md（演练记录）`

验收：

- N → N+1 成功，%APPDATA%\umuo 的数据与 Key 都保留
- 篡改过的包被拒绝
- 记下版本号、时间与结果

验证：真机执行走查 W9

<a id="p3-43"></a>

#### P3-43 真机：提权窗口（管理员窗口前台）划词 / 替换 / 按住说话

依赖：P3-02, P3-03, P3-25, P3-26, P3-32 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-10][待定 §11-12] 以管理员身份运行的记事本在前台时，按 W10 执行划词、替换、按住说话，确认都给出提示、不卡死、译文留在剪贴板。替换或语音首版不做时，对应子项改为确认入口不存在，关闭的任务记为满足。

改动：`docs/release/NATIVE-WALKTHROUGH.md（W10 记录）`

验收：

- W10 每条都有通过 / 失败记录

验证：走查 W10

<a id="p3-44"></a>

#### P3-44 真机：多显示器混合 DPI 与 HDR 截图、中日韩 OCR

依赖：P3-02, P3-03, P3-18, P3-28 · agent 可独立完成：否 · 触发发版：否 · 规模：S

按 W4、W11 在混合 DPI 双屏与 HDR 屏上做截图翻译，并把中日韩英样张的识别结果与阶段 0 的 Vision 结果对比记录。

改动：`docs/release/NATIVE-WALKTHROUGH.md（W4、W11 记录）`

验收：

- 跨屏框选的区域一致
- HDR 屏上文字可读
- 中日韩识别结果有记录，并达到 P0-47 定的标准，或由维护者接受

验证：走查 W4、W11

<a id="p3-45"></a>

#### P3-45 真机：登录自启、单实例与凭据管理器

依赖：P3-02, P3-03, P3-08, P3-09, P3-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

按 W7、W8 实测：开自启后注销再登录，只启动一个实例；关自启后 Run 值被删除；三个供应商的 Key 读取、改写、删除其一，其余不受影响；凭据管理器的解锁弹框是否阻塞 Host 回调。

改动：`docs/release/NATIVE-WALKTHROUGH.md（W7、W8 记录）`

验收：

- 登录自启实测通过
- 凭据解锁弹框的行为有记录；若阻塞，开缺陷

验证：走查 W7、W8

<a id="p3-46"></a>

#### P3-46 真机：签名状态、Smart App Control、SmartScreen 与安全软件误报

依赖：P3-02, P3-34, P3-38 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-9] 在开启和关闭 Smart App Control 的 Windows 11 上各安装一次正式构建，记录是否被拦截、SmartScreen 如何提示、Defender 是否对全局键盘钩子加 SendInput 报警。未签名路线下，确认官网说明与实际情况一致。

改动：`docs/release/RELEASE.md（记录）`

参照：hex/docs/windows-signing.md

验收：

- 两种 Smart App Control 状态下的结果都有截图记录
- 误报情况有记录

验证：走查 W1

<a id="p3-47"></a>

#### P3-47 真机：Windows 全量走查、性能四项与读屏

依赖：P3-03, P3-07, P3-13, P3-14, P3-19, P3-22, P3-24, P3-29, P3-40, P3-41, P3-42, P3-43, P3-44, P3-45, P3-46 · agent 可独立完成：否 · 触发发版：否 · 规模：L

按 P3-03 的 W1–W13，在 Windows 11 x64 和最低版本机器上全量执行，覆盖 Narrator、高对比度、减少动画。记录 release 包的空闲工作集、空闲 CPU、安装包体积、冷启动到可响应快捷键的时间，与 macOS 基线并列。P3-01 定为不做而关闭的任务，对应条目按「入口不存在」验收。失败项逐条开缺陷，或由维护者确认接受。

改动：`docs/release/NATIVE-WALKTHROUGH.md（记录）`

验收：

- W1–W13 每条都有通过 / 失败 / 不适用的记录
- 性能四项都有数字
- 每个失败项都有缺陷记录，或有维护者接受的记录

验证：走查 W1–W13

<a id="p3-48"></a>

#### P3-48 验收清单与文档：Windows 证据与平台范围

依赖：P3-47 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 docs/PRD-CONFORMANCE.md 为 T1–T6、O1–O3、V1–V7、B1–B7、R1–R2 补 Windows 证据或「不做」说明。PRD §1、§3、§8、§12 写明 Windows x64（ARM64 按决定写）与最低版本。ARCHITECTURE.md 的 Host 表补上 Windows 实现。RELEASE.md 写 Windows 的打包、签名、清单与演练。CROSS-PLATFORM.md §4 的 Windows 列改为实现证据。文档里的路径、清单地址、AppId、凭据目标名与代码逐项核对。只改 .md，不触发发版。

改动：`docs/PRD-CONFORMANCE.md`；`docs/PRD.md`；`docs/ARCHITECTURE.md`；`docs/release/RELEASE.md`；`docs/CROSS-PLATFORM.md`

参照：docs/PRD-CONFORMANCE.md

验收：

- 每个能力编号都有 Windows 证据或「不做」说明
- 冻结的标识在文档与代码里一致，PR 列出核对表

验证：文档评审

<a id="p3-49"></a>

#### P3-49 首个公开 Windows 版发布与线上确认

依赖：P3-42, P3-47, P3-48, P3-39 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-9] 维护者触发 release-windows（未签名路线为手动触发），发出首个公开 Windows 版。发布后确认三点：releases/latest 仍是 macOS 版本；两个 Sparkle feed 与 /download/macos 不变；Windows 公开清单能被 N 版本读到（把 P3-42 的 N 版指向公开清单确认一次）。

改动：`GitHub Releases`

验收：

- 公开的 Windows Release 可下载
- macOS feed 冒烟通过
- 经公开清单的升级确认通过

验证：人工执行，加 curl 冒烟

<a id="p3-50"></a>

#### P3-50 官网 Windows 下载入口与 README 九语言同步

依赖：P3-49 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 site/（独立 Bun 项目，动手前先读 site/AGENTS.md）加 /download/windows。Windows Release 不是 Latest，不能用 releases/latest，Worker 要按 tag 前缀或 Release 附件名找到最新的 Windows 版，再 302 过去。首页加下载入口和九语言文案，写明系统要求、AVX2 下限（若做语音）和签名状态；未签名时附 SmartScreen 说明与 Smart App Control 限制。README 简体中文版加 Windows 安装方式，并同步 docs/readme/ 下的八个译本。官网经 Cloudflare Workers Builds 上线，README 是 .md，都不触发客户端发版。

改动：`site/worker/src/releases.ts`；`site/apps/`；`README.md`；`docs/readme/*`

参照：site/worker/src/releases.ts；site/AGENTS.md

验收：

- /download/windows 302 到最新的 Windows 安装包，/download/macos 行为不变（Vitest 覆盖）
- 在 site/ 下 bun run verify 通过
- 九份 README 的系统要求一致

验证：在 site/ 下跑 bun run verify；curl -I 检查两个 302

<a id="p3-51"></a>

#### P3-51 阶段 3 出口 / 止损判断

依赖：P3-40, P3-42, P3-43, P3-44, P3-45, P3-46, P3-47, P3-48, P3-49, P3-50 · agent 可独立完成：否 · 触发发版：否 · 规模：S

汇总后由维护者判断。退出条件：Windows 走查（P3-47）通过，必含用例（管理员窗口划词 / 替换 / 按住说话、混合 DPI 与 HDR 截图、中日韩 OCR、登录自启实测）都有记录；更新演练（P3-42）通过；首个公开版已发布且 macOS feed 未受影响（P3-49）；官网有下载入口（P3-50）；文档与验收清单已更新（P3-48）。因 §11 决定为「不做」而关闭的任务记为满足。放弃 / 收窄判据，任一成立就暂停 Windows 公开分发，或收窄到翻译 + OCR，不影响 macOS：UIA 读取与 Ctrl+C 降级在主流应用（浏览器、VS Code、Office）都不可用；低级钩子在看门狗下仍频繁失效；Smart App Control 或安全软件的拦截使多数用户无法运行，且没有可行的签名路径；Rune 连续超过 §11-3 约定的周数无法升级，且有 Windows 阻断缺陷。结论写回 CROSS-PLATFORM.md §7，供阶段 4 依赖。

改动：`docs/CROSS-PLATFORM.md §7`

参照：docs/CROSS-PLATFORM.md §7 阶段 3、§9

验收：

- 每条退出条件都有证据链接
- 每条放弃判据都有结论
- 维护者签字：go / 收窄 / 暂停

验证：文档评审，维护者确认

<a id="p4"></a>

## 阶段 4 Omarchy（草稿：以 §11 第 15–17 条决定为前提）

> 草稿：前提问题未拍板，开工前需按决定修订。

按 CROSS-PLATFORM.md §5、§7 阶段 4，在 apps/desktop 实现 platform/linux（只针对 Omarchy：Arch + Hyprland + Omarchy shell）并发布 AUR 包 umuo-bin。首版做主选区划词翻译（data-control，不可用时复制降级）、撰写窗及粘贴回原窗口、截图 OCR（hyprpicker + slurp + grim + tesseract 命令行）、SNI 托盘、layer-shell 浮窗、命令入口与单实例、Secret Service 存 Key、XDG 自启。原地替换、语音、朗读、内置更新器、录键器和权限页由 Capabilities 关闭，并在编译期排除。Linux 的 CI（Arch 容器门禁、打包冒烟、makepkg / namcap）只进 apps/desktop 的独立 CI 工作流 desktop.yml（PM1-02 建的，与 Release 门禁解耦），不进 ci.yml，Linux 失败不挡 macOS 发版；本机 verify 的 Linux 子集写在 apps/desktop/scripts/verify.sh，不改根 package.json。Linux 发版走独立的 release-linux.yml，不碰 macOS 的 Latest、Sparkle feed 和 /download/macos；改到共享代码的部分攒批，随正常 macOS 发版合入。本阶段是草稿，以 §11 第 15–17 条的决定为前提，未拍板前按「建议」推进。根任务依赖阶段 3 出口 P3-51 和 Omarchy 真机准备 PM1-12；Rune 在 Hyprland 上的闸门（P4-03）是阶段内第一个止损点。

**出口条件**

- Omarchy 真机全量走查（P4-37）通过，§7 的六项必含条目都有记录：主选区应用矩阵（浏览器、Electron、终端、LibreOffice、XWayland 应用、umuo 自己浮窗里选字）、多显示器与缩放下的浮窗定位、托盘菜单经 DBusMenu 弹出且图标在深浅主题下都可见、钥匙串存储形式、粘贴等待时长、登录自启
- §5「要隐藏的入口」逐项有 Linux 元素树断言；cargo tree 证明 Linux 构建不含 cpal、transcribe-cpp、Sparkle
- macOS 兼容不受影响：config_dir_for 与目录后缀自检、macOS 与 Windows 的默认键位、旧 settings.json 的 round-trip、appcast 逐字节不变；Linux Release 不是 Latest，两个 Sparkle feed 与 /download/macos 的冒烟检查通过
- AUR umuo-bin 已公开发布并自动更新 pkgver 与校验和；desktop.yml 里的 Linux（Arch 容器）job、打包冒烟、makepkg 与 namcap 冒烟为绿；ci.yml 与 release.yml 的门禁里没有 Linux job，根 package.json 未因 Linux 改动；apps/desktop/scripts/verify.sh 已接入 Linux 子集（非 Linux 主机标为跳过）
- PRD-CONFORMANCE 的 Omarchy 证据、CROSS-PLATFORM §5 的回写（应用矩阵、粘贴等待时长、wtype 与 Vulkan 依赖）、PRD、ARCHITECTURE、RELEASE.md 的 AUR 流程、隐私说明（钥匙串保护强度）都已更新
- 官网与 README 九语言写明只支持 Omarchy，其他发行版与桌面不承诺
- 所有触发发版的改动都随批次 L-A、L-B 攒批合入，没有单独发零改动版
- P4-41 由维护者签字 go 或暂停；暂停不影响 macOS 与 Windows

| 编号 | 任务 | 依赖 | agent | 发版 | 规模 |
| --- | --- | --- | --- | --- | --- |
| [P4-01](#p4-01) | 阶段 4 开工：拍板 §11 第 15–17 条并回写方案 | P3-51, PM1-12 | 否 | 否 | S |
| [P4-02](#p4-02) | Omarchy 闸门探针程序（临时分支，不合入） | P4-01 | 是 | 否 | M |
| [P4-03](#p4-03) | 真机：Rune 在 Hyprland 上的闸门判定（阶段内第一止损点） | P4-02, PM1-12 | 否 | 否 | S |
| [P4-04](#p4-04) | 发版隔离：把 Linux 专用路径排出 release.yml 触发，一次落下 Linux 依赖、feature 与模块桩 | P4-03 | 是 | 是 | S |
| [P4-05](#p4-05) | Linux Capabilities 取值与入口显隐的元素树测试 | P4-04, P1-05, P0-46 | 是 | 是 | M |
| [P4-06](#p4-06) | 兼容：Linux 配置与数据目录（macOS 分支一字不改） | P4-01, P1-15, P3-05 | 是 | 是 | S |
| [P4-07](#p4-07) | 兼容：Linux 默认设置——快捷键默认为空、取词黑名单补项、不改写旧设置 | P4-01, P4-11, P1-08, P3-06 | 是 | 是 | S |
| [P4-08](#p4-08) | 界面语言与「跟随系统」外观（Linux） | P4-04, P1-03, P1-45 | 是 | 否 | S |
| [P4-09](#p4-09) | 兼容：Linux 应用 id、.desktop 与图标 | P4-04 | 是 | 否 | S |
| [P4-10](#p4-10) | 命令入口与单实例：umuo translate / compose / capture / settings / quit | P4-03, P4-09, P1-04, P3-09 | 是 | 是 | M |
| [P4-11](#p4-11) | Hyprland IPC：活动窗口、光标、显示器、事件流与显示名映射 | P4-04 | 是 | 否 | M |
| [P4-12](#p4-12) | 读选区：data-control 主选区常驻监听与「最近变更在当前窗口」判定 | P4-11, P0-46 | 是 | 否 | L |
| [P4-13](#p4-13) | 复制降级取词：主选区不可用时合成复制并读剪贴板 | P4-12, P1-13 | 是 | 否 | M |
| [P4-14](#p4-14) | layer-shell 浮窗定位：光标旁与截图区域锚点换算 | P4-03, P4-11, P1-07, P1-27 | 是 | 否 | M |
| [P4-15](#p4-15) | 浮窗与撰写窗：键盘交互、Esc、收起与输入法（Linux） | P4-14, P1-09, P1-41, P1-42 | 是 | 是 | L |
| [P4-16](#p4-16) | 托盘：StatusNotifierItem 菜单与符号图标 | P4-05, P4-08, P4-09, P1-39 | 是 | 否 | S |
| [P4-17](#p4-17) | 截图翻译：hyprpicker 冻结 + slurp + grim + tesseract 命令行 | P4-14, P1-33 | 是 | 否 | M |
| [P4-18](#p4-18) | 撰写窗粘贴回原窗口与剪贴板还原 | P4-11, P4-13, P4-15, P1-29 | 是 | 否 | M |
| [P4-19](#p4-19) | 兼容：Secret Service 存取 API Key | P4-04, P1-17, P1-48 | 是 | 否 | M |
| [P4-20](#p4-20) | 兼容：开机自启（XDG autostart） | P4-03, P4-09, P4-10 | 是 | 否 | S |
| [P4-21](#p4-21) | Linux 设置快捷键区与首次引导依赖自检 | P4-05, P4-10, P4-12, P1-50, P1-53 | 是 | 是 | M |
| [P4-22](#p4-22) | Linux 专有文案九语言补齐 | P4-12, P4-17, P4-18, P4-19, P4-21, P1-03 | 是 | 是 | S |
| [P4-23](#p4-23) | Linux CI：desktop.yml 加 Arch 容器 job 并接入 apps/desktop 的 verify 子集 | P4-04, PM1-02, PM1-08, P1-56, P3-41 | 是 | 否 | M |
| [P4-24](#p4-24) | Linux 打包：x86_64 压缩包、随包许可声明与 --selftest 平台探针 | P4-09, P4-23, P2-05, P3-37, P1-56 | 是 | 否 | M |
| [P4-25](#p4-25) | 人工：AUR 账户、包名与部署密钥 | P4-01 | 否 | 否 | S |
| [P4-26](#p4-26) | Linux 发版工作流 release-linux.yml | P4-24, P3-38 | 是 | 否 | M |
| [P4-27](#p4-27) | 兼容：Linux 发版不碰 macOS 的 Latest、Sparkle feed 与 /download/macos | P4-26, P3-39, P2-19 | 是 | 否 | S |
| [P4-28](#p4-28) | AUR 包 umuo-bin 与自动更新 pkgver | P4-25, P4-26, P4-03, P4-23, P4-24 | 是 | 否 | M |
| [P4-29](#p4-29) | Omarchy 走查手册：先定条目编号 | P4-01, P1-02, P3-03 | 是 | 否 | S |
| [P4-30](#p4-30) | 真机：主选区应用矩阵与复制降级 | P4-12, P4-13, P4-29, PM1-12 | 否 | 否 | S |
| [P4-31](#p4-31) | 真机：多显示器与缩放下的浮窗定位、Esc 与收起、撰写窗输入法 | P4-14, P4-15, P4-17, P4-29, PM1-12 | 否 | 否 | S |
| [P4-32](#p4-32) | 真机：托盘 DBusMenu、图标深浅主题与「跟随系统」外观 | P4-16, P4-08, P4-29, PM1-12 | 否 | 否 | S |
| [P4-33](#p4-33) | 真机：钥匙串存储形式与多供应商 Key | P4-19, P4-29, PM1-12 | 否 | 否 | S |
| [P4-34](#p4-34) | 真机：粘贴等待时长与粘贴路径 | P4-18, P4-29, PM1-12 | 否 | 否 | S |
| [P4-35](#p4-35) | 真机：登录自启、单实例与命令入口 | P4-20, P4-10, P4-29, PM1-12 | 否 | 否 | S |
| [P4-36](#p4-36) | 真机：AUR 包安装、pacman 升级 N → N+1 与卸载 | P4-24, P4-27, P4-28, P4-06, P4-07, PM1-12 | 否 | 否 | S |
| [P4-37](#p4-37) | 真机：Omarchy 全量走查与性能记录（release-linux 构建） | P4-05, P4-21, P4-22, P4-23, P4-30, P4-31, P4-32, P4-33, P4-34, P4-35, P4-36 | 否 | 否 | L |
| [P4-38](#p4-38) | 验收清单与文档：Omarchy 证据与平台范围 | P4-37 | 是 | 否 | M |
| [P4-39](#p4-39) | 首个公开 Omarchy 版发布（AUR）与线上确认 | P4-36, P4-37, P4-38, P4-27, P4-25 | 否 | 否 | S |
| [P4-40](#p4-40) | 官网 Omarchy 入口与 README 九语言写明「只支持 Omarchy」 | P4-39 | 是 | 否 | M |
| [P4-41](#p4-41) | 阶段 4 出口 / 止损判断 | P4-03, P4-23, P4-24, P4-28, P4-30, P4-31, P4-32, P4-33, P4-34, P4-35, P4-36, P4-37, P4-38, P4-39, P4-40 | 否 | 否 | S |

**风险**

- 本阶段是草稿，以 §11 第 15–17 条的决定为前提，目前按「建议」拆分：接受钥匙串现状并如实写明、撰写窗保留粘贴、最低支持 4.5 且 o.universal_paste 只做运行时探测、仅 x86_64。决定不同时要改 P4-18、P4-19、P4-21、P4-24、P4-28、P4-33、P4-34 的验收条件。§11-14（是否注册 x-scheme-handler/umuo）沿用 P3-01 的结论。
- Rune 在 Linux 上的关键能力都没有核实：layer-shell overlay 能否指定输出与边距、能否在运行时切换键盘交互、能否捕获外部点击；single_instance 能否转发参数；Tray、login_item 在 Linux 上的真实行为；OnDemand overlay 里输入法能否工作。这些全靠 P4-03 闸门判定，不通过时 P4-10、P4-14、P4-15、P4-16、P4-20 要改走自写或降级路线。
- 发版触发路径是推测：P4-04 假定阶段 2 切换（P2-20）后 release.yml 已包含 apps/desktop/**，照 P3-04 的做法排除 Linux 专用路径；P4-23、P4-24 还假定 apps/desktop/scripts/ 按 P2-03、P2-05 的约定不在触发路径内，所以标 release_trigger=false。要是 P2-20 的实际路径过滤不同，批次 L-A、L-B 的划分与这两条的 release_trigger 要重新核对。
- Linux CI 放进 desktop.yml 依赖 PM1-02 建的独立工作流名与结构（本拆分按 desktop.yml 写，仓库当前只有 ci.yml、release.yml、site.yml）；若 PM1-02 实际用了别的文件名或矩阵结构不便扩展，P4-23 改为另建 desktop-linux.yml，P4-24、P4-28 的 touches 随之改。desktop.yml 不是发版门禁，Linux 回归只能靠这个 job 的红灯和 P4-41 汇总发现，不会自动挡住含共享改动的 macOS 发版。
- Linux 发版的版本与 tag 约定沿用 P3-38，但只改 Linux 的修复不会触发 macOS 发版。是靠 release-linux.yml 手动触发发新 tag，还是等下一次 macOS 发版顺带，要在 P4-26 定下来；Linux tag 不能被官网 Worker 的「最新 tag」查询选中（P4-27）。
- wtype 依赖是推断出来的：§5 的依赖清单没有列 wtype，粘贴行却用了它；「复制后读剪贴板降级」也没说要合成按键。本拆分把两者都按 wtype 理解，由 P4-38 回写 §5。
- Wayland 读不到全局修饰键状态。粘贴与复制降级里「等修饰键松开」只能用固定等待，可靠性靠 P4-34 实测；Hyprland 还会把仍按住的修饰键并进注入的组合键，带 Alt 的绑定会漏给 Electron 应用的菜单栏。
- Hex 文档写明，即使用 CPU 推理，窗口也需要 Vulkan 驱动；umuo 的 Rune 渲染很可能同样需要。没有 Vulkan 驱动的机器可能起不来，所以 Vulkan 驱动放 depends 还是 optdepends 由 P4-03 决定。
- 主选区不带来源应用的身份，黑名单只能按焦点窗口判定，「读取之前拦截」的保证弱于 macOS；粘贴路径无法核验安全输入（密码框）。
- 默认钥匙串无密码时，Key 可能以明文存在 ~/.local/share/keyrings/，尚未在真机验证（P4-33）。
- Omarchy 各正式版的能力只能在运行时探测。scratchpad 里的 Omarchy 源码 version 文件写的是 4.0.0.alpha，却已经有 o.universal_paste，不能据此推断各版本的能力。
- 没有核实的部分：没逐行读 Hex src/linux/*.rs 的实现，只看了目录树和 docs/linux.md；没读 Rune 在钉住 rev 上的 Linux API 源码；也没逐项对照 PRD-CONFORMANCE 的每个能力编号。阶段 4 是按 §5 逐行对照拆的，Omarchy 首版不做的能力（语音 V*、朗读、原地替换、更新器）都由 Capabilities 关闭，并由 P4-05 断言。

### 任务详情

<a id="p4-01"></a>

#### P4-01 阶段 4 开工：拍板 §11 第 15–17 条并回写方案

依赖：P3-51, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-15][待定 §11-16][待定 §11-17] 在阶段 3 出口（P3-51）之后、Omarchy 真机就绪（PM1-12）时，由维护者逐条拍板，并写回 docs/CROSS-PLATFORM.md §5、§11。(15) API Key 存储：默认钥匙串没有密码、可能是明文文本格式。是接受现状并在隐私说明里如实写明（建议），还是要求用户先设钥匙串密码才允许保存。(16) 撰写窗无法检测安全输入时，保留粘贴（建议）还是降为只复制。(17) 最低支持版本定 4.5 还是 4.6：4.5 没有 o.universal_paste，粘贴只做运行时探测。同时定是否出 aarch64 包（建议仅 x86_64）。另记下两项沿用的决定：§11-14（Omarchy 上是否注册 umuo:// 即 x-scheme-handler/umuo，已由 P3-01 拍板，建议不注册），以及 §11-3「Rune 连续 N 周无法升级」在阶段 4 的沿用值。未拍板前本阶段按「建议」推进；决定与建议不同时，只改受影响任务的验收条件（P4-18、P4-19、P4-21、P4-24、P4-28、P4-33、P4-34）。只改 .md，不触发发版。

改动：`docs/CROSS-PLATFORM.md §5、§11`

参照：docs/CROSS-PLATFORM.md §5、§11

验收：

- §11 第 15–17 条各有结论、理由与日期，§5 里的「待定」全部改成做或不做
- §5 写明 Omarchy 最低版本与目标架构，并注明不承诺旧版 Waybar 布局
- 写明 §11-14 与 §11-3 在阶段 4 的沿用值

验证：文档评审，由维护者确认。

<a id="p4-02"></a>

#### P4-02 Omarchy 闸门探针程序（临时分支，不合入）

依赖：P4-01 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 apps/desktop 的临时分支写一个最小探针（--omarchy-probe），用钉住的 Rune rev 逐项输出可判定的结果，供 P4-03 在真机上运行。(a) App::overlay 走 wlr-layer-shell 时：能否指定输出、锚点与边距；键盘交互 None 与 OnDemand 能否在运行时切换；OnDemand 下能否收到 Esc；弹出时原窗口是否失焦（前后比对 hyprctl activewindow 的窗口地址）；该 rev 的 ConfiguredOverlay 能否捕获外部点击。(b) rune::Tray 以 StatusNotifierItem 注册后，DBusMenu 菜单项回调能否触发；符号图标按图标名与 pixmap 各试一次。(c) App::single_instance 能否把命令行参数转给已运行的实例。(d) rune::login_item 在 Linux 上写出的 XDG autostart 路径与 Exec。(e) 只有软件 Vulkan（lavapipe）或没有 Vulkan 驱动时，窗口能否起来。(f) OnDemand overlay 里 fcitx5 的拼音、日文能否上屏，候选窗位置是否正确。(g) 能否读取 xdg-desktop-portal 的 color-scheme。代码只在临时分支，不进 main，不触发发版。

改动：`apps/desktop（临时分支）`

参照：Hex src/linux/rune_hud.rs、src/linux/tray.rs、src/linux/service.rs、src/linux/login_item.rs；Hex docs/linux.md（Vulkan 驱动、layer-shell、会话环境导入）

验收：

- (a)–(g) 每项输出机器可读的「通过 / 不通过 / 需绕行」结果并附日志
- 能在 Arch 容器里编译；没有显示时以跳过标记退出

验证：Arch 容器里 cargo build；真机运行在 P4-03。

<a id="p4-03"></a>

#### P4-03 真机：Rune 在 Hyprland 上的闸门判定（阶段内第一止损点）

依赖：P4-02, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

在 Omarchy 真机上运行 P4-02 的探针，记下 Omarchy 与 Hyprland 版本、GPU 与驱动、显示器配置。逐项记结论，写回 CROSS-PLATFORM.md §5 的「验证项」：overlay 的输出、锚点、边距与键盘交互，Esc，是否抢焦点；外部点击捕获；SNI 托盘与 DBusMenu，图标在深浅主题下是否可见；single_instance 转发参数（不通过则改用自写的 owner-only Unix socket，参照 Hex src/linux/service.rs）；login_item（不通过则自写 .desktop）；Vulkan 要求（决定 Vulkan 驱动列为 depends 还是 optdepends）；fcitx5 输入法；color-scheme；经 XDG autostart 拉起的进程是否带 WAYLAND_DISPLAY 与 HYPRLAND_INSTANCE_SIGNATURE。判据：layer-shell overlay 不抢焦点、且能定位到光标所在的输出，是继续阶段 4 的前提。不成立就直接进入 P4-41，判定暂停 Omarchy。

改动：`docs/CROSS-PLATFORM.md §5`

参照：Hex docs/linux.md

验收：

- 每项有结论，并附 Rune rev、Omarchy 与 Hyprland 版本、截图或日志
- 不通过的项写明替代做法或首版降级，并标出受影响的任务（P4-10、P4-14、P4-15、P4-16、P4-20、P4-28）
- 维护者签字 go 或 no-go

验证：Omarchy 真机手测。

<a id="p4-04"></a>

#### P4-04 发版隔离：把 Linux 专用路径排出 release.yml 触发，一次落下 Linux 依赖、feature 与模块桩

依赖：P4-03 · agent 可独立完成：是 · 触发发版：是 · 规模：S

阶段 2 切换（P2-20）之后，release.yml 的触发路径预计包含 apps/desktop/**。本任务照 P3-04 的做法一次做完三件事。(1) 在 release.yml 的 paths 里排除 apps/desktop/src/platform/linux/**、apps/desktop/packaging/linux/** 与 .github/workflows/release-linux.yml，并同步 ci.yml paths-ignore 的注释约定。(2) 在 apps/desktop/Cargo.toml 一次加齐 cfg(target_os = "linux") 的依赖：Wayland 客户端与 ext / wlr data-control 协议、Secret Service、D-Bus，以及需要时的 portal 客户端，具体取舍按 P4-03 的结论定。voice、speak、updater 改为 feature 或 target 条件，使 cpal、transcribe-cpp、Sparkle 不进入 Linux 构建。(3) 在 platform/mod.rs 声明 cfg(linux) 模块，并在 platform/linux/ 下放各模块空桩，未实现的返回 Unsupported。约定：此后 Linux 专用代码只进 platform/linux/ 与 packaging/linux/；打包脚本不放 .github/scripts/**，因为那里在触发路径内；Linux 的 CI job 只进 desktop.yml（PM1-02），不进 ci.yml。改 release.yml 与 Cargo.lock 会触发发版，所以随批次 L-A（Linux 接入批）：随 P4-03 之后第一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送，不单独发零改动版。

改动：`.github/workflows/release.yml`；`.github/workflows/ci.yml（注释）`；`apps/desktop/Cargo.toml`；`apps/desktop/Cargo.lock`；`apps/desktop/src/platform/mod.rs`；`apps/desktop/src/platform/linux/`

参照：P3-04 的同类做法

验收：

- 只改 platform/linux 的试验提交不触发 Release 工作流（用 paths 过滤校验）
- cargo tree --target x86_64-unknown-linux-gnu 里没有 cpal、transcribe-cpp 与 Sparkle 相关的 crate
- macOS release 包的二进制不含 Linux 代码；macOS 与 Windows 的 CI 保持绿色
- PR 说明写明随哪次客户端发版合入

验证：apps/desktop 三平台 cargo check；bun run verify；用 dry-run 校验 release.yml 的 paths。

<a id="p4-05"></a>

#### P4-05 Linux Capabilities 取值与入口显隐的元素树测试

依赖：P4-04, P1-05, P0-46 · agent 可独立完成：是 · 触发发版：是 · 规模：M

[待定 §11-15] 在 platform/linux 里填 Capabilities：replace、voice、speak、updater、hotkey_recorder、permissions、deep_link 全部为 false。deep_link 以 P3-01 对 §11-14 的结论为准，建议 false。沿用 P1-05 的元素树基建，按 §5「要隐藏的入口」逐项断言 Linux 下不存在：朗读按钮、speakHotkey、词卡发音；设置里的语音输入分组、麦克风选择，引导欢迎页的语音键位，菜单与快捷面板的语音入口；silentReplaceHotkey，以及引导、菜单里的替换项；关于页的检查更新和菜单里的「更新」项；权限页与引导的权限步；Keychain 升级后的重新授权提示。如果需要改 ui/ 共享代码而不只是 platform/linux，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`apps/desktop/src/platform/linux/capabilities.rs`；`apps/desktop/tests/（元素树测试）`；`apps/desktop/src/ui/（必要时）`

参照：docs/CROSS-PLATFORM.md §5「要隐藏的入口」

验收：

- 隐藏清单里的每一项都有「Linux 下不存在」的断言
- 把任一能力改为 true 时，对应入口会出现（反向用例）
- macOS 与 Windows 的入口集合不变

验证：Rune 无窗口元素树测试（接入 P4-23 在 desktop.yml 的 Linux job）。

<a id="p4-06"></a>

#### P4-06 兼容：Linux 配置与数据目录（macOS 分支一字不改）

依赖：P4-01, P1-15, P3-05 · agent 可独立完成：是 · 触发发版：是 · 规模：S

P1-15 已把配置目录解析移入 umuo-app，P3-05 又加了 Windows 分支。本任务在此基础上补 Linux 分支：settings.json 与 history.db 放 $XDG_CONFIG_HOME/umuo；该变量未设置或不是绝对路径时，回落到 ~/.config/umuo。沿用 umuo-app「settings 与 history 在同一目录」的假设。日志放 $XDG_STATE_HOME/umuo，回落到 ~/.local/state/umuo。BUNDLE_ID、config_dir_for 与「目录以 /Library/Application Support/app.umuo.desktop 结尾」的自检原样保留。目录名首发即冻结。本任务改 crates/umuo-app/src，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`crates/umuo-app/src/paths.rs`

参照：crates/umuo-app/src/paths.rs；P3-05

验收：

- Linux 单测覆盖三种情况：设置与不设置 XDG_CONFIG_HOME、XDG_STATE_HOME，以及值为相对路径
- 现有 macOS 路径断言与 Windows 单测原样通过
- Linux 首次启动时由 umuo-store 现有迁移建出 history.db，并可读写
- PR 说明写明随哪次客户端发版合入

验证：在 Linux 与 macOS 上跑 bun run test:rust；macOS 的 --selftest 目录后缀断言。

<a id="p4-07"></a>

#### P4-07 兼容：Linux 默认设置——快捷键默认为空、取词黑名单补项、不改写旧设置

依赖：P4-01, P4-11, P1-08, P3-06 · agent 可独立完成：是 · 触发发版：是 · 规模：S

在 P1-08 按平台给默认键位的基础上补 Linux 分支。selection、silent_replace、compose、ocr、voice、voice_translate、speak 等快捷键默认都是空串：Omarchy 上由用户在 bindings.lua 里绑定 umuo 命令，umuo 自己不注册热键。默认取词黑名单补上 Linux 常见密码管理器的显示名，按 P4-11 的 class→显示名映射结果填写。已有 settings.json 里的键位与未知字段原样保留，只是在 Linux 上不生效。macOS 的默认值（Ctrl Ctrl、Alt Alt、Alt+Cmd+O、Fn、RightCmd 等）与 Windows 的默认键位表都不变。本任务改 crates/umuo-app/src，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`crates/umuo-app/src/settings.rs`

参照：crates/umuo-app/src/settings.rs（default_selection_blacklist、Settings::default）

验收：

- Linux 单测：Settings::default 的快捷键全部为空
- macOS 与 Windows 的默认值断言不变且通过
- 带非空键位和未知字段的旧 settings.json 读入再写出后内容不变（round-trip）
- PR 说明写明随哪次客户端发版合入

验证：在两个平台上跑 bun run test:rust。

<a id="p4-08"></a>

#### P4-08 界面语言与「跟随系统」外观（Linux）

依赖：P4-04, P1-03, P1-45 · agent 可独立完成：是 · 触发发版：否 · 规模：S

界面语言：用户没有显式设置时，依次读 LC_ALL、LC_MESSAGES、LANG，映射到九种语言之一；C、POSIX 或未知值回落英文。接入 P1-03 的运行时切换接口。外观「跟随系统」：读取 xdg-desktop-portal 的 org.freedesktop.appearance color-scheme 并订阅变化（P4-03 已确认能读）。读不到时用浅色并记入走查；首版也可以只留浅色和深色两档，结论写进 P4-38。实现只放在 platform/linux，不改 ThemeChoice 三档的语义。

改动：`apps/desktop/src/platform/linux/locale.rs`；`apps/desktop/src/platform/linux/appearance.rs`

参照：Hex src/linux/portal.rs

验收：

- 区域设置解析单测：zh_CN.UTF-8 → 简体中文，zh_TW → 繁体中文，ja_JP → 日语，C / POSIX / 未知 → 英文
- color-scheme 取值 0、1、2 的映射有单测；portal 不可用时不 panic，回落浅色

验证：Linux 单测（用 D-Bus 替身）；真机在 P4-32 复核。

<a id="p4-09"></a>

#### P4-09 兼容：Linux 应用 id、.desktop 与图标

依赖：P4-04 · agent 可独立完成：是 · 触发发版：否 · 规模：S

Linux 应用 id 定为 app.umuo（不以 .desktop 结尾），.desktop 文件名为 app.umuo.desktop。它与 macOS 的 Bundle ID app.umuo.desktop 属于不同的命名空间，互不影响。自启文件名和托盘 id 都挂在它上面，所以首发即冻结。.desktop 写 Exec=umuo、Categories，以及九种语言的 Name 与 Comment。是否写 MimeType=x-scheme-handler/umuo，按 P3-01 对 §11-14 的结论定（建议不注册）。图标沿用定稿：hicolor 多尺寸 PNG，加托盘用的 symbolic SVG（菜单栏实心剪影）。这些文件都放 apps/desktop/packaging/linux/，该目录已排出触发路径。

改动：`apps/desktop/packaging/linux/app.umuo.desktop`；`apps/desktop/packaging/linux/icons/`

参照：Hex packaging/linux/icons/

验收：

- desktop-file-validate 没有错误
- 按 §11-14 的结论断言 MimeType 有或没有
- 图标尺寸齐全，symbolic 图标为单色

验证：在 Arch 容器里用脚本跑 desktop-file-validate（接入 P4-23 在 desktop.yml 的 Linux job）。

<a id="p4-10"></a>

#### P4-10 命令入口与单实例：umuo translate / compose / capture / settings / quit

依赖：P4-03, P4-09, P1-04, P3-09 · agent 可独立完成：是 · 触发发版：是 · 规模：M

命令入口有：umuo（无参数时启动或打开设置）、umuo translate、umuo compose、umuo capture、umuo settings、umuo quit。按 P4-03 的结论，用 App::single_instance 或自写的 owner-only Unix socket（放在 $XDG_RUNTIME_DIR）把命令转给已运行的实例；没有实例时，由本进程成为实例并执行该命令（冷启动）。参数解析与分发做成纯函数，与 P1-04 的启动参数（--settings、--hotkeys 等）共用一处解析。若改到 apps/desktop/src/main.rs 等共享代码，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`apps/desktop/src/main.rs`；`apps/desktop/src/platform/linux/cli.rs`；`apps/desktop/src/platform/linux/instance.rs`

参照：Hex src/linux/service.rs

验收：

- 单测：每个子命令都能正确解析；未知子命令以非 0 退出并打印用法
- 双进程集成测试：先起一个实例，再执行 umuo translate，已运行的实例收到命令，第二个进程以 0 退出
- socket 只有本用户可读写（有权限断言）
- macOS 与 Windows 的启动参数测试不变

验证：apps/desktop 单测，加 Arch 容器里的双进程集成测试（没有显示时用无窗口模式，跑在 desktop.yml 的 Linux job）；真机在 P4-35。

<a id="p4-11"></a>

#### P4-11 Hyprland IPC：活动窗口、光标、显示器、事件流与显示名映射

依赖：P4-04 · agent 可独立完成：是 · 触发发版：否 · 规模：M

直接读写 Hyprland 的 socket（$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock 与 .socket2.sock），不起 hyprctl 子进程。要实现的请求：j/activewindow（class 与窗口地址）、j/cursorpos、j/monitors（含缩放）、getoption、dispatch，以及 socket2 事件流（activewindowv2 等），全部带超时。class 经 XDG_DATA_DIRS 下 applications/ 里的 .desktop（按 StartupWMClass 或文件名匹配）映射成显示名，映射不到就用原值。在此之上实现 Host::frontmost_app_name 与 FrontmostWatcher：同步回调不得等主线程，超时返回 None。另外提供终端 class 判定表（kitty、alacritty、ghostty、foot 等）供 P4-13、P4-18 使用；黑名单按焦点窗口的 class 判定。

改动：`apps/desktop/src/platform/linux/hyprland.rs`；`apps/desktop/src/platform/linux/desktop_entry.rs`；`apps/desktop/src/platform/linux/fixtures/`

参照：crates/umuo-app/src/host.rs（frontmost_app_name）

验收：

- JSON 样例解析有单测，覆盖多显示器与缩放 1.25、2
- class→显示名映射有单测：StartupWMClass 命中、文件名命中、都不命中
- 事件流断开后自动重连（用本地 Unix socket 桩测试）
- 不在 Hyprland 下时返回明确错误、不 panic；frontmost_app_name 超时返回 None

验证：Linux 单测（socket 桩加录制的 fixture）。

<a id="p4-12"></a>

#### P4-12 读选区：data-control 主选区常驻监听与「最近变更在当前窗口」判定

依赖：P4-11, P0-46 · agent 可独立完成：是 · 触发发版：否 · 规模：L

常驻监听主选区，并且显式走 data-control：优先 ext_data_control_v1，其次 zwlr_data_control_v1，可以用 wl-clipboard-rs 的 Primary。不用 zwp_primary_selection，因为它只发给持有焦点的客户端，后台进程读不到。每次主选区变更，记下时刻和当时活动窗口的地址（来自 P4-11 的事件流）。按键时，只有「最近一次变更发生在当前活动窗口内」才当作选区，否则走撰写窗；这条判定写成纯函数。黑名单按焦点窗口的 class 在读取之前拦截。用 getoption 检测 misc:middle_click_paste = false，此时在设置和引导里提示划词不可用。按 P0-46 定稿的 platform trait 实现 Selection；浮窗显示原文，便于用户发现取错。

改动：`apps/desktop/src/platform/linux/selection.rs`；`apps/desktop/src/platform/linux/selection_rule.rs`

参照：Hex src/linux/clipboard.rs（借用代码须保留 MIT 版权声明）

验收：

- 判定纯函数的单测：同窗口内变更→选区；变更后切到别的窗口→撰写窗；从未变更→撰写窗；黑名单窗口→不读取
- 两种 data-control 协议都不可用时返回明确错误，Capabilities 报告划词不可用
- middle_click_paste=false 时出现提示（元素树断言）

验证：Linux 单测；真机在 P4-30。

<a id="p4-13"></a>

#### P4-13 复制降级取词：主选区不可用时合成复制并读剪贴板

依赖：P4-12, P1-13 · agent 可独立完成：是 · 触发发版：否 · 规模：M

§5 只写了「复制后读剪贴板降级」，没说明是否合成按键。本任务的理解是：由 umuo 经 wtype 合成 Ctrl+C，终端 class 改发 Ctrl+Shift+C。wtype 因此成为依赖；§5 的依赖清单没有列它，由 P4-28 补上，结论回写 §5。流程：持有剪贴板进程级互斥锁 → 快照 → 等物理修饰键松开 → 发键 → 读剪贴板 → 剪贴板没被他人改动时还原快照。Wayland 读不到全局修饰键状态，所以等待只能用固定时长加上限，默认值由 P4-34 走查确定。快照与还原判定、轮询预算复用 P1-13 下沉到 umuo-app 的规则。默认只对 P4-30 矩阵里标为「主选区不可用」的应用启用。

改动：`apps/desktop/src/platform/linux/copy_fallback.rs`；`apps/desktop/src/platform/linux/wtype.rs`

参照：Hex src/linux/paste.rs、src/paste/clipboard_restore.rs

验收：

- 替身剪贴板测试：期间被他人改动→不还原；没有改动→还原；源只写了非文本→按规则处理
- 单测：终端 class 生成 Ctrl+Shift+C 的 wtype 参数
- 没装 wtype 时返回明确错误与安装提示

验证：Linux 单测（替身剪贴板与桩可执行文件）；真机在 P4-30。

<a id="p4-14"></a>

#### P4-14 layer-shell 浮窗定位：光标旁与截图区域锚点换算

依赖：P4-03, P4-11, P1-07, P1-27 · agent 可独立完成：是 · 触发发版：否 · 规模：M

Linux 上拿不到选区外框，所以划词浮窗固定放在鼠标旁：用 P4-11 取得光标位置与所在显示器，换算成 layer-shell 的输出、锚点与边距，并按缩放与屏幕边界夹紧。截图翻译用 slurp 返回的区域定位。换算写成纯函数：输入显示器列表、光标位置、浮窗尺寸，输出输出名与边距，复用 P1-07 的 PanelRules 几何规则。调用 Rune overlay 的输出与边距接口时，按 P4-03 (a) 的结论。SelectionBounds 在 Linux 上恒返回 None。

改动：`apps/desktop/src/platform/linux/overlay_geometry.rs`

参照：crates/umuo-app/src/panel.rs

验收：

- 几何单测覆盖：单屏、左右双屏、缩放 1 与 2 混合、光标贴右下边缘时浮窗不越界
- slurp 区域格式 "x,y wxh" 的解析有单测

验证：Linux 单测；真机在 P4-31。

<a id="p4-15"></a>

#### P4-15 浮窗与撰写窗：键盘交互、Esc、收起与输入法（Linux）

依赖：P4-14, P1-09, P1-41, P1-42 · agent 可独立完成：是 · 触发发版：是 · 规模：L

Esc 不经 GlobalShortcuts portal 绑定，因为运行时增删绑定会重建整个会话；改用 layer-shell 的按需键盘交互收取。做不到时只留关闭按钮，并把结论记入走查。浮窗只靠 Esc、关闭按钮、失焦三种方式收起；P4-03 确认外部点击捕获可用后，再加「点击外部收起」。Esc 的归属走 P1-09 的 Claims；钉住和框选进行中都不自动收起。撰写窗用 OnDemand 键盘交互的 overlay。若 P4-03 判定输入法或候选窗不可用，改为浮动的 xdg toplevel，并在 bindings 片段里给出 windowrule。改到 ui/ 下浮窗与撰写窗的 Linux 分支属于共享代码，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`apps/desktop/src/platform/linux/overlay.rs`；`apps/desktop/src/ui/（浮窗、撰写窗的 Linux 分支）`

参照：Hex docs/linux.md（layer-shell 与 Hyprland portal 的行为）

验收：

- Claims 规则单测覆盖 Linux 分支（钉住、框选进行中都不收起）
- 元素树测试：收不到 Esc 时，关闭按钮可见
- macOS 与 Windows 的无窗口快照没有差异

验证：Rust 单测与 Rune 无窗口快照；真机在 P4-31。

<a id="p4-16"></a>

#### P4-16 托盘：StatusNotifierItem 菜单与符号图标

依赖：P4-05, P4-08, P4-09, P1-39 · agent 可独立完成：是 · 触发发版：否 · 规模：S

用 rune::Tray 实现托盘，API 名以钉住的 rev 为准；P4-03 不通过时，参照 Hex src/linux/tray.rs 自写 SNI。图标显示在 Omarchy 顶栏的托盘抽屉里。菜单是扁平结构，只放 Capabilities 允许的项：翻译、撰写、截图翻译、历史、设置、暂停、退出；不放语音、替换、更新。菜单文案用当前界面语言，并随切换更新。图标优先提供 symbolic 图标名，兜底用 pixmap，保证深浅主题下都可见。

改动：`apps/desktop/src/platform/linux/tray.rs`

参照：Hex src/linux/tray.rs、src/linux/icons.rs

验收：

- 无窗口测试：Linux 托盘菜单项集合等于期望集合，不含语音、替换、更新
- 切换界面语言后菜单文案随之更新（单测）

验证：Rune 无窗口测试；真机在 P4-32。

<a id="p4-17"></a>

#### P4-17 截图翻译：hyprpicker 冻结 + slurp + grim + tesseract 命令行

依赖：P4-14, P1-33 · agent 可独立完成：是 · 触发发版：否 · 规模：M

照搬 Omarchy 的 bin/omarchy-capture-text：先在后台运行 hyprpicker -r -z 冻结画面，用 slurp 框选，再执行 grim -g <区域> - | tesseract stdin stdout --oem 1 --psm 6 -l <语言> --dpi 300，结束后关掉 hyprpicker。不链接 libtesseract。识别语言由设置里的源语言映射（zh-Hans→chi_sim、zh-Hant→chi_tra、ja→jpn、ko→kor、en→eng），再与 OMARCHY_OCR_LANGS 合并去重。用 tesseract --list-langs 检测已装语言包，缺包时在浮窗给出 pacman 安装命令。用户取消 slurp 时静默结束。沿用 P1-33 的两条规则：按触发序号丢弃过期结果；框选期间浮窗不自动收起，并让出 Esc。浮窗里注明识别质量低于 macOS 版。

改动：`apps/desktop/src/platform/linux/capture.rs`；`apps/desktop/src/platform/linux/ocr.rs`

参照：Omarchy bin/omarchy-capture-text

验收：

- 单测覆盖：语言映射、OMARCHY_OCR_LANGS 合并、--list-langs 输出解析、命令参数构造
- slurp 取消（退出码非 0 或输出为空）时返回 Cancelled，不报错
- 缺语言包时，浮窗文案里有正确的 pacman 命令（元素树断言）
- hyprpicker 子进程在成功、取消、出错三条路径上都被回收（用桩进程测试）

验证：Linux 单测（桩可执行文件）；真机在 P4-37。

<a id="p4-18"></a>

#### P4-18 撰写窗粘贴回原窗口与剪贴板还原

依赖：P4-11, P4-13, P4-15, P1-29 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-16][待定 §11-17] 粘贴流程：持有剪贴板互斥锁 → 快照 → 用 wl-copy 写入译文 → 用 dispatch focuswindow address:<取词时记下的地址> 把焦点还给原窗口 → 等物理修饰键松开 → 粘贴 → 1 秒后、仅在剪贴板未被改动时还原。等修饰键松开用固定时长加上限，与 P4-13 共用；这一步必须做，因为 Hyprland 会把仍按住的修饰键并进注入的组合键。粘贴方式先在运行时探测 dispatch 'o.universal_paste'（Omarchy 4.6 起才有），不按版本号判断；探测失败时，看活动窗口是否终端，用 wtype 发 Ctrl+Shift+V 或 Ctrl+V。这条路径无法核验安全输入，要在界面与文档里写明。若 §11-16 定为只复制，本任务缩为写剪贴板加提示；若 §11-17 定最低版本为 4.6，仍保留 wtype 回落。原窗口已关闭时不粘贴，译文留在剪贴板并提示。

改动：`apps/desktop/src/platform/linux/paste.rs`；`apps/desktop/src/platform/linux/clipboard.rs`

参照：Hex src/paste/clipboard_restore.rs、src/linux/paste.rs；Omarchy bin/omarchy-clipboard-paste-text、default/hypr/bindings/clipboard.lua

验收：

- 单测：探测成功时走 universal_paste；探测失败时，终端 class 发 Ctrl+Shift+V，其他发 Ctrl+V
- 替身剪贴板测试：1 秒内被改动→不还原；未改动→还原
- 原窗口不存在时不发键（单测）

验证：Linux 单测；真机在 P4-34。

<a id="p4-19"></a>

#### P4-19 兼容：Secret Service 存取 API Key

依赖：P4-04, P1-17, P1-48 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-15] Linux 的 Credentials 走 Secret Service（Omarchy 默认装 gnome-keyring）。属性为 service=app.umuo.desktop、account=<供应商 id>，一个供应商一条；读和删都按 account 精确匹配，不套用「一个 service 只存一条」的封装。Host::api_key 是同步回调，要设截止时间：钥匙串锁定、需要弹框解锁时，返回「读不出」而不是等待。「读不出」与「未配置」分开显示，P1-48 已有这两种状态。服务不可用时拒绝保存，也不落明文文件。配置、日志、历史都不记录 Key。若 §11-15 定为「须先设钥匙串密码」，再加一项检测：默认钥匙串文件是未加密格式时拒绝保存，并引导用户设置密码。隐私说明如实写明：保护强度取决于用户的钥匙串设置。

改动：`apps/desktop/src/platform/linux/credentials.rs`

参照：docs/CROSS-PLATFORM.md §5 API Key 行；crates/umuo-app/src/host.rs（api_key）

验收：

- 替身测试：两个以上供应商的存、读、改、删互不影响；服务不可用时保存返回错误
- 替身挂起时，api_key 在截止时间内返回 Err
- 设置页对「读不出」和「未配置」显示不同状态（元素树断言）
- 日志与 settings.json 里没有 Key（测试里用 grep 断言）

验证：Linux 单测（dbus-run-session 下的 gnome-keyring，或替身，跑在 desktop.yml 的 Linux job）；真机在 P4-33。

<a id="p4-20"></a>

#### P4-20 兼容：开机自启（XDG autostart）

依赖：P4-03, P4-09, P4-10 · agent 可独立完成：是 · 触发发版：否 · 规模：S

按 P4-03 的结论，用 rune::login_item 或自写 ~/.config/autostart/app.umuo.desktop（纯文件操作，放在可以单测的地方），由 Omarchy 的 systemd autostart 拉起，不另写 systemd 用户单元。Exec 指向当前可执行文件（AUR 安装时是 /usr/bin/umuo），并带后台启动参数。开关状态以磁盘为准，且文件必须指向当前可执行文件才算开启。按 P4-03 关于会话环境的结论，确认自启的进程拿得到 WAYLAND_DISPLAY 与 HYPRLAND_INSTANCE_SIGNATURE；拿不到时，在说明里给出 Hyprland 的配置片段。

改动：`apps/desktop/src/platform/linux/autostart.rs`

参照：Hex src/linux/login_item.rs

验收：

- 在临时 HOME 下的单测：开启→文件存在且 Exec 正确；关闭→文件被删除；外部删除文件后显示为关；Exec 指向别的路径时显示为关

验证：Linux 单测；真机在 P4-35。

<a id="p4-21"></a>

#### P4-21 Linux 设置快捷键区与首次引导依赖自检

依赖：P4-05, P4-10, P4-12, P1-50, P1-53 · agent 可独立完成：是 · 触发发版：是 · 规模：M

[待定 §11-17] 设置页在 Linux 上隐藏录键器、清空与冲突检查，只列出三个固定动作（翻译、撰写、截图翻译）和对应命令，并给出可复制的 ~/.config/hypr/bindings.lua 片段模板 o.bind("<键>", "umuo 翻译", "umuo translate")。模板不预设具体的键，提示用户用 omarchy menu keybindings --print 核对冲突，并避免带 Alt 的组合：Hyprland 会把 Alt 漏给 Electron 应用的隐藏菜单栏。首次引导去掉权限步与语音步，改为依赖自检，检查 data-control 是否可用、wl-clipboard、grim、slurp、hyprpicker、tesseract 与语言包、wtype、Secret Service、middle_click_paste，以及 Omarchy 版本（低于 §11-17 定的最低版本时提示）。缺什么列什么，并附安装命令。本任务改 ui/ 共享代码，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`apps/desktop/src/ui/settings（Linux 快捷键区）`；`apps/desktop/src/ui/onboarding（Linux 分支）`；`apps/desktop/src/platform/linux/doctor.rs`

参照：Omarchy default/hypr/bindings.lua、bin/omarchy-menu-keybindings；Hex docs/linux.md（Hyprland 绑键与 Alt 的问题）

验收：

- 元素树测试：Linux 设置页没有录键控件，有三个动作名、命令与配置片段
- 单测：片段里只有 <键> 占位，没有具体键名
- 依赖自检单测：在 PATH 里用桩制造缺项，列表正确列出缺项与安装命令
- 元素树断言引导里没有权限页与语音页；macOS 与 Windows 的设置、引导快照没有差异

验证：Rune 无窗口测试与 Linux 单测；真机在 P4-37。

<a id="p4-22"></a>

#### P4-22 Linux 专有文案九语言补齐

依赖：P4-12, P4-17, P4-18, P4-19, P4-21, P1-03 · agent 可独立完成：是 · 触发发版：是 · 规模：S

把 P4-12 至 P4-21 新增的 Linux 文案加进 P1-03 的 rune-i18n 目录，九种语言都补齐，键名风格与已有目录一致。这些文案包括：依赖缺失提示、配置片段说明、钥匙串状态、OCR 缺语言包、middle_click_paste 提示、粘贴无法核验安全输入的说明、识别质量说明等。同时同步 .desktop 里九种语言的 Name 与 Comment。i18n 目录会随包进入 macOS 二进制，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`apps/desktop/i18n/`；`apps/desktop/packaging/linux/app.umuo.desktop`

参照：apps/macos/Sources/Umuo/Localizable.xcstrings（键名来源）

验收：

- 九语言键齐全测试通过
- 用 --preview-locale ja 与 zh-Hant 渲染 Linux 设置页，无窗口快照里没有缺键占位

验证：九语言键齐全测试；Rune 无窗口快照。

<a id="p4-23"></a>

#### P4-23 Linux CI：desktop.yml 加 Arch 容器 job 并接入 apps/desktop 的 verify 子集

依赖：P4-04, PM1-02, PM1-08, P1-56, P3-41 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 PM1-02 建的 apps/desktop 独立 CI 工作流（desktop.yml）的矩阵里加一个 Linux 项（或另建 desktop-linux.yml，二选一，以 desktop.yml 当时的结构为准），在 Arch 容器里对 apps/desktop 的 Linux 目标跑 cargo fmt --check、clippy 与 cargo test。测试包括 platform/linux 的替身测试（dbus-run-session 下的 Secret Service）、元素树测试和 desktop-file-validate 检查。不改 ci.yml：ci.yml 是 macOS 发版门禁，Linux 失败不能挡发版，做法与 P3-41 一致；也不并入现有的 Linux --workspace 门禁。按 AGENTS.md「新增 CI 门禁时同步接入本机 verify」：把 Linux 子集写进 P1-56 建的 apps/desktop/scripts/verify.sh，在 Linux 主机上跑、在其他主机上标为跳过，沿用 verify.sh「非本平台跳过」的写法。根 package.json 已由 PM1-08 接到这个脚本，不需要改。desktop.yml 与 apps/desktop/scripts/ 都不在发版触发路径内（P2-03、P2-05 的约定），所以本任务不触发发版、不用攒批。若核对发现 P2-20 后的触发路径实际包含 apps/desktop/scripts/，就改随批次 L-B 合入，并在 PR 说明写明。

改动：`.github/workflows/desktop.yml（或新建 .github/workflows/desktop-linux.yml）`；`apps/desktop/scripts/verify.sh`

参照：Hex .github/workflows/check-linux.yml；P3-41（Windows 同类做法：扩展 desktop.yml，不进发版门禁）

验收：

- gh workflow run desktop.yml --ref <分支> 后 Linux job 为绿色，结果写进 PR 说明
- PR 不改 ci.yml、release.yml 与根 package.json（diff 里没有这三个文件）
- Linux job 失败时 Release 工作流的门禁不受影响（desktop.yml 不在 release.yml 的 needs 或必需检查里）
- 在 macOS 上跑 bun run verify 时，Linux 子集显示为跳过
- 故意让一个 Linux 单测失败时 job 变红（演示后还原）

验证：GitHub Actions 运行结果；本机 bun run verify。

<a id="p4-24"></a>

#### P4-24 Linux 打包：x86_64 压缩包、随包许可声明与 --selftest 平台探针

依赖：P4-09, P4-23, P2-05, P3-37, P1-56 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-17] 在 apps/desktop/packaging/linux/ 写打包脚本，产出 umuo-linux-x86_64.tar.gz 及其 sha256。压缩包里有 umuo 二进制、.desktop、hicolor 与 symbolic 图标、LICENSE 和第三方许可声明。分发构建关闭 voice、speak、updater 三个 feature。随包许可声明沿用 P2-05 和 P3-37 的生成方式（入口在 apps/desktop/scripts/），以 Linux 目标的依赖树为根。打包冒烟放在 P4-23 的 desktop.yml Linux job 里，不进 ci.yml：对组装好的产物跑 --selftest 平台探针，覆盖 dbus-run-session 下 Secret Service 临时条目的读写、Host 回调、配置目录和九语言键；需要显示的项标为跳过。aarch64 按 §11-17 决定，建议不出。packaging/linux 已由 P4-04 排出触发路径，apps/desktop/scripts/ 也不在触发路径内，所以本任务不触发发版；若确实要改仓库根的 scripts/third-party-licenses.ts 或 scripts/licenses/**（在触发路径内），那部分随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送，并改标 release_trigger。

改动：`apps/desktop/packaging/linux/package.sh`；`apps/desktop/scripts/（许可声明生成，Linux 目标）`；`.github/workflows/desktop.yml（打包冒烟步骤）`

参照：P2-05、P3-37 的许可声明做法

验收：

- desktop.yml 的打包冒烟产出 tar.gz 与 sha256，目录结构符合 P4-28 PKGBUILD 的预期（脚本断言）
- 许可声明包含 Linux 专有依赖，不含 cpal、transcribe-cpp、Sparkle
- --selftest 输出通过、跳过、失败的计数，有失败即变红
- ci.yml 不变

验证：desktop.yml 的 Linux job 在 Arch 容器里做打包冒烟并跑 --selftest。

<a id="p4-25"></a>

#### P4-25 人工：AUR 账户、包名与部署密钥

依赖：P4-01 · agent 可独立完成：否 · 触发发版：否 · 规模：S

由维护者注册或确认 AUR 账户，确认 umuo-bin 包名没有被占用，并生成一把专用的 SSH 部署密钥：公钥登记到 AUR 账户，私钥存为仓库 secret（例如 AUR_SSH_KEY）。同时记下 AUR 维护者信息，供 PKGBUILD 使用。这一步需要外部账号，编码 agent 不能代办。

改动：`GitHub 仓库 secrets`；`AUR 账户`

参照：Hex .github/release/push-aur.sh

验收：

- AUR 账户可用，umuo-bin 包名可用
- secret 已配置，且只在 release-linux 工作流里引用

验证：维护者用这把密钥执行 ssh aur@aur.archlinux.org help 成功。

<a id="p4-26"></a>

#### P4-26 Linux 发版工作流 release-linux.yml

依赖：P4-24, P3-38 · agent 可独立完成：是 · 触发发版：否 · 规模：M

新建 .github/workflows/release-linux.yml，它已在 P4-04 排出 release.yml 的触发路径。工作流在 Arch 容器里构建 P4-24 的 x86_64 包；版本号沿用 P3-38「与 macOS 同源」的规则；建 Release 时加 --latest=false，tag 命名与 Windows 版用同一套约定。触发方式为 workflow_dispatch，或在 Release 工作流完成后经 workflow_run 自动运行（用 GITHUB_TOKEN 建的 Release 不会触发 release 事件）。Linux 构建失败不得阻断或回滚 macOS 的发布。脚本放 apps/desktop/packaging/linux/，不放 .github/scripts/**。

改动：`.github/workflows/release-linux.yml`；`apps/desktop/packaging/linux/`

参照：Hex .github/workflows/check-linux.yml；P3-38

验收：

- 在测试仓库跑通一次，Release 附件里有 tar.gz 与 sha256
- Linux job 失败时 macOS Release 不受影响（附演练记录）

验证：在测试仓库或 fork 上演练 release-linux.yml。

<a id="p4-27"></a>

#### P4-27 兼容：Linux 发版不碰 macOS 的 Latest、Sparkle feed 与 /download/macos

依赖：P4-26, P3-39, P2-19 · agent 可独立完成：是 · 触发发版：否 · 规模：S

两个 Sparkle feed（releases/latest/download/appcast.xml 与官网 /download/macos/appcast.xml）和官网 /download/macos 都经 releases/latest 解析。Linux Release 一旦被标为 Latest，macOS 的 appcast 就会 404，§6 把这种情况视为不可补救。本任务做三件事。(1) 在 release-linux.yml 里加断言：建出的 Release 不是 Latest，且没有上传、替换或删除 appcast.xml、umuo.app.tar.gz、dmg。(2) 扩展 P2-19 与 P3-39 的发布后冒烟：两个 feed 仍返回 macOS 的 Sparkle RSS，edSignature 不变，Linux 资产不进入 appcast。(3) 用 Vitest 确认官网 Worker 的「最新 tag」查询不会选中 Linux 的 tag。若冒烟脚本在发版触发路径内，随批次 L-B（Linux 共享改动批）：随 P4-36 安装升级演练之前最后一次正常 macOS 客户端发版攒批合入，在本地合并后一次推送；赶不上的顺延到下一次正常发版，不单独发零改动版。

改动：`.github/workflows/release-linux.yml`；`site/（Worker 测试，若需要）`；`P2-19 的 feed 冒烟脚本`

参照：P3-39；docs/CROSS-PLATFORM.md §6 Sparkle 条

验收：

- 在测试仓库发一个 Linux 版后，releases/latest 仍指向 macOS 版本
- 两个 feed 的冒烟检查通过；同一输入生成的 appcast 与改动前逐字节相同
- /download/macos 的行为不变（Vitest）

验证：在测试仓库演练；在 site/ 下跑 bun run verify。

<a id="p4-28"></a>

#### P4-28 AUR 包 umuo-bin 与自动更新 pkgver

依赖：P4-25, P4-26, P4-03, P4-23, P4-24 · agent 可独立完成：是 · 触发发版：否 · 规模：M

[待定 §11-17] 新建 apps/desktop/packaging/linux/aur/PKGBUILD 与 .SRCINFO：source 指向 Release 的 tar.gz，sha256 取自发布的资产。depends：wl-clipboard、grim、slurp、hyprpicker、tesseract、libsecret、wtype。wtype 是 P4-13、P4-18 引入的，§5 的依赖清单没有列，由 P4-38 回写。Vulkan 驱动按 P4-03 的结论放 depends 或 optdepends。optdepends：tesseract-data-chi_sim、chi_tra、jpn、kor、eng。arch 按 §11-17 定，建议仅 x86_64。release-linux.yml 末尾加推送 AUR 的步骤，使用 P4-25 配好的 secret，自动更新 pkgver 与校验和。按 §8，在 P4-23 的 desktop.yml Linux job（Arch 容器）里用 makepkg 构建（source 指向 P4-24 冒烟产出的本地 tar.gz），并跑 namcap 检查；不进 ci.yml，Linux 失败不挡 macOS 发版。PKGBUILD 在 packaging/linux 下，已排出触发路径。

改动：`apps/desktop/packaging/linux/aur/PKGBUILD`；`apps/desktop/packaging/linux/aur/.SRCINFO`；`.github/workflows/release-linux.yml`；`.github/workflows/desktop.yml（makepkg 与 namcap 冒烟步骤）`

参照：Hex packaging/aur/PKGBUILD、.github/release/push-aur.sh、.github/workflows/aur-check.yml

验收：

- desktop.yml 的 Arch 容器里 makepkg 成功，namcap 没有 error
- 推送步骤在测试 AUR 包或 dry-run 下生成正确的 pkgver 与 sha256
- pacman -Qi 列出的依赖与 PKGBUILD 一致
- ci.yml 不变

验证：desktop.yml 的 makepkg 与 namcap 冒烟；推送步骤 dry-run。

<a id="p4-29"></a>

#### P4-29 Omarchy 走查手册：先定条目编号

依赖：P4-01, P1-02, P3-03 · agent 可独立完成：是 · 触发发版：否 · 规模：S

在 docs/release/NATIVE-WALKTHROUGH.md 新增 Omarchy 一节，编号约定与 P3-03 一致，覆盖 §7 退出条件的全部必含项。(1) 主选区应用矩阵：Firefox 或 Chromium、Electron（VS Code）、终端（kitty 或 ghostty）、LibreOffice、XWayland 应用、umuo 自己浮窗里选字，每格记「主选区可用 / 需降级 / 不可用」。(2) 多显示器与缩放下的浮窗定位。(3) 托盘菜单经 DBusMenu 弹出，图标在深浅主题下都可见。(4) 钥匙串存储形式。(5) 粘贴等待时长。(6) 登录自启。另加以下条目：命令入口的冷启动与热启动、Esc 与收起、撰写窗输入法、OCR 中日英样张、依赖自检、隐藏入口复核、九语言，以及性能（空闲 RSS / PSS、空闲 CPU、包体积、冷启动）。写明每次走查要记录的环境：Omarchy、Hyprland、GPU 与驱动、显示器配置。

改动：`docs/release/NATIVE-WALKTHROUGH.md`

参照：docs/release/NATIVE-WALKTHROUGH.md

验收：

- 六项必含条目都有编号、步骤、期望结果与记录格式
- 写明环境记录项

验证：文档评审。

<a id="p4-30"></a>

#### P4-30 真机：主选区应用矩阵与复制降级

依赖：P4-12, P4-13, P4-29, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

按 P4-29 第 (1) 项，在六类应用里各选一段文字并触发 umuo translate，记下每类应用是「主选区可用 / 需降级 / 不可用」。对需要降级的应用，验证 P4-13 的复制降级与剪贴板还原；再验证 middle_click_paste=false 时的提示。矩阵结论回写到 P4-13 的默认启用名单，以及用户文档的已知限制。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：docs/CROSS-PLATFORM.md §7 阶段 4 退出条件

验收：

- 六类应用每格都有结论与环境信息
- 「不可用」的项写进已知限制草稿
- 实测一次黑名单窗口不读取

验证：Omarchy 真机走查，按 P4-29 对应条目记录。

<a id="p4-31"></a>

#### P4-31 真机：多显示器与缩放下的浮窗定位、Esc 与收起、撰写窗输入法

依赖：P4-14, P4-15, P4-17, P4-29, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

按 P4-29 第 (2) 项和附加项走查。在缩放 1 与 2 混合的双显示器上，每块屏各触发一次划词与截图翻译：浮窗出现在光标所在的屏上，不越界，不抢焦点。Esc 关闭浮窗后，原应用（例如终端里的 vim）能收到 Esc。钉住时切换窗口，浮窗不收起。撰写窗里用 fcitx5 的拼音与日文都能上屏，候选窗位置正确。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：docs/CROSS-PLATFORM.md §5 非激活浮窗、Esc 行

验收：

- 每种显示器组合都有截图记录
- 浮窗弹出前后 activewindow 的窗口地址一致
- 两种输入法都能上屏

验证：Omarchy 真机走查，按 P4-29 对应条目记录。

<a id="p4-32"></a>

#### P4-32 真机：托盘 DBusMenu、图标深浅主题与「跟随系统」外观

依赖：P4-16, P4-08, P4-29, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

按 P4-29 第 (3) 项走查。托盘图标出现在 Omarchy 顶栏的托盘抽屉里；悬停展开后点击能弹出菜单，每一项都能触发。切换 Omarchy 的深浅主题后，图标都可见。外观设为「跟随系统」时，随主题切换；若首版只留两档，记下这一结论。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：docs/CROSS-PLATFORM.md §5 托盘行

验收：

- 菜单每一项的触发结果都有记录
- 深浅主题各有一张截图
- 写明「跟随系统」的结论

验证：Omarchy 真机走查，按 P4-29 对应条目记录。

<a id="p4-33"></a>

#### P4-33 真机：钥匙串存储形式与多供应商 Key

依赖：P4-19, P4-29, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-15] 按 P4-29 第 (4) 项走查。存入两个以上供应商的 Key，检查 ~/.local/share/keyrings/ 下默认钥匙串的实际文件格式（加密还是未加密）。逐个读取、改写、删除其中一个，确认其余不受影响。钥匙串锁定时，设置页显示「读不出」，界面不卡。按 §11-15 的决定，把结论写进隐私说明草稿。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：docs/CROSS-PLATFORM.md §5 API Key 行

验收：

- 存储形式有结论和证据（文件头或 secret-tool 输出，不含 Key 原文）
- 读、改、删互不影响
- 钥匙串锁定时不阻塞翻译流水线

验证：Omarchy 真机走查，按 P4-29 对应条目记录。

<a id="p4-34"></a>

#### P4-34 真机：粘贴等待时长与粘贴路径

依赖：P4-18, P4-29, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

[待定 §11-16][待定 §11-17] 按 P4-29 第 (5) 项走查。按住绑定键里的修饰键时触发撰写窗粘贴，在 Firefox 与 kitty 里各测一次，找出不会把修饰键并进粘贴的最短等待时长，定为默认值并回写 P4-13、P4-18。o.universal_paste 可用与不可用（回落 wtype）两条路径各成功一次。原剪贴板内容被还原。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：docs/CROSS-PLATFORM.md §5 撰写窗粘贴行

验收：

- 记录定出的等待时长与测量过程
- 两条粘贴路径各有结论
- 剪贴板还原实测通过

验证：Omarchy 真机走查，按 P4-29 对应条目记录。

<a id="p4-35"></a>

#### P4-35 真机：登录自启、单实例与命令入口

依赖：P4-20, P4-10, P4-29, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

按 P4-29 第 (6) 项和附加项走查。开启自启后注销再登录：进程存在、托盘出现，且只有一个实例。umuo 未运行时，umuo translate 能拉起它并完成一次划词；已在运行时，命令转给运行中的实例。关闭自启后，autostart 文件被删除。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：docs/CROSS-PLATFORM.md §5 开机自启、深链接与单实例行

验收：

- 登录后实例数为 1
- 命令入口冷启动、热启动各成功一次
- 关闭自启后 autostart 文件不存在

验证：Omarchy 真机走查，按 P4-29 对应条目记录。

<a id="p4-36"></a>

#### P4-36 真机：AUR 包安装、pacman 升级 N → N+1 与卸载

依赖：P4-24, P4-27, P4-28, P4-06, P4-07, PM1-12 · agent 可独立完成：否 · 触发发版：否 · 规模：S

用测试仓库的两个 Linux Release 加本地 PKGBUILD 演练，不发布到 AUR。用 makepkg -si 安装版本 N：依赖齐全，settings.json 与 history.db 在 XDG 目录下建出。升级到 N+1 后，设置、历史、Secret Service 里的 Key、自启都还在。卸载后不残留系统文件，用户数据保留。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：Hex packaging/aur/PKGBUILD

验收：

- 安装、升级、卸载三步各有记录
- 升级后数据与 Key 仍在
- pacman -Qi 列出的依赖与 PKGBUILD 一致

验证：Omarchy 真机走查，按 P4-29 对应条目记录。

<a id="p4-37"></a>

#### P4-37 真机：Omarchy 全量走查与性能记录（release-linux 构建）

依赖：P4-05, P4-21, P4-22, P4-23, P4-30, P4-31, P4-32, P4-33, P4-34, P4-35, P4-36 · agent 可独立完成：否 · 触发发版：否 · 规模：L

用 release-linux 工作流构建的包按 P4-29 全量走查，不用开发构建。先汇总 P4-30 至 P4-36 的结论，再补走其余条目：隐藏入口复核、OCR 中日英样张（与 Vision 的对比也记下）、依赖自检与引导、九语言切换与回落英文、命令入口、性能四项。失败项开缺陷，修复后复测。

改动：`docs/release/NATIVE-WALKTHROUGH.md（结果记录）`

参照：docs/release/NATIVE-WALKTHROUGH.md

验收：

- 走查每一条都有通过或失败的记录与环境信息
- 失败项都有「已修复」或「维护者已接受」的结论
- 性能四项都有数字

验证：Omarchy 真机走查，按 P4-29 全部条目记录。

<a id="p4-38"></a>

#### P4-38 验收清单与文档：Omarchy 证据与平台范围

依赖：P4-37 · agent 可独立完成：是 · 触发发版：否 · 规模：M

把 P4-37 的结果写进 docs/PRD-CONFORMANCE.md（新增 Omarchy 列或小节，证据指向 Rust 文件路径）。回写 CROSS-PLATFORM.md §5：应用矩阵、粘贴等待时长、wtype 依赖、Vulkan 依赖、「跟随系统」外观的结论。PRD §1、§3、§8、§9、§12 补上 Omarchy 的平台范围与非功能要求；ARCHITECTURE 补 platform/linux；RELEASE.md 补 release-linux.yml、AUR 发布、密钥与失败处理，并写明 Linux 的 CI 在 desktop.yml、不进 ci.yml 发版门禁。隐私说明按 §11-15 的结论写明钥匙串的保护强度。只改 .md，不触发发版。

改动：`docs/PRD-CONFORMANCE.md`；`docs/CROSS-PLATFORM.md`；`docs/PRD.md`；`docs/ARCHITECTURE.md`；`docs/release/RELEASE.md`

参照：docs/CROSS-PLATFORM.md §10

验收：

- PRD-CONFORMANCE 里 Omarchy 的每项能力都有实现证据与验证结果，「不做」的项写明原因
- PRD 的平台范围与方案一致
- 照着 RELEASE.md 能完成一次 Linux 发版

验证：文档评审。

<a id="p4-39"></a>

#### P4-39 首个公开 Omarchy 版发布（AUR）与线上确认

依赖：P4-36, P4-37, P4-38, P4-27, P4-25 · agent 可独立完成：否 · 触发发版：否 · 规模：S

维护者在一次正常发版后触发 release-linux.yml，确认 AUR 上 umuo-bin 的 pkgver 与 sha256 已更新。然后在 Omarchy 真机上用 yay -S umuo-bin 安装，完成一次划词翻译。最后确认 releases/latest、两个 Sparkle feed 和 /download/macos 都没受影响。这一步需要外部账号与真机。

改动：`AUR umuo-bin`；`GitHub Releases`

参照：docs/release/RELEASE.md

验收：

- AUR 页面显示新版本，yay 安装成功
- feed 冒烟检查通过，releases/latest 仍指向 macOS 版

验证：真机安装与线上检查。

<a id="p4-40"></a>

#### P4-40 官网 Omarchy 入口与 README 九语言写明「只支持 Omarchy」

依赖：P4-39 · agent 可独立完成：是 · 触发发版：否 · 规模：M

在 site/ 加 Linux（Omarchy）安装说明，改动前先读 site/AGENTS.md。说明包括：yay -S umuo-bin、bindings.lua 片段、依赖与可选语言包；写明只支持 Omarchy（Arch + Hyprland，最低版本按 §11-17），其他发行版与桌面不承诺；首版不含原地替换、语音、朗读、内置更新；钥匙串保护强度说明。README 简体中文版更新系统要求与安装方式，并同步 docs/readme/ 下的八个译本。官网经 Cloudflare Workers Builds 上线，README 是 .md，都不触发客户端发版。

改动：`site/`；`README.md`；`docs/readme/*`

参照：site/AGENTS.md；P3-50

验收：

- site/ 下 bun run verify 通过
- 九份 README 都有 Omarchy 段落且关键命令一致（脚本检查 yay -S umuo-bin 出现 9 次）

验证：site 的 bun run verify；文档评审。

<a id="p4-41"></a>

#### P4-41 阶段 4 出口 / 止损判断

依赖：P4-03, P4-23, P4-24, P4-28, P4-30, P4-31, P4-32, P4-33, P4-34, P4-35, P4-36, P4-37, P4-38, P4-39, P4-40 · agent 可独立完成：否 · 触发发版：否 · 规模：S

汇总以下内容，由维护者判断。退出条件（§7）：Omarchy 真机走查（P4-37）通过，且六项必含条目都有记录——主选区应用矩阵（P4-30）、多显示器与缩放定位（P4-31）、托盘 DBusMenu 与深浅主题图标（P4-32）、钥匙串存储形式（P4-33）、粘贴等待时长（P4-34）、登录自启（P4-35）；AUR 包已发布，且 macOS feed 未受影响（P4-39、P4-27）；desktop.yml 的 Linux job、打包与 makepkg / namcap 冒烟为绿，且 ci.yml 与 release.yml 门禁里没有 Linux job（P4-23、P4-24、P4-28）；官网与 README 写明只支持 Omarchy（P4-40）；文档与验收清单已更新（P4-38）。因 §11-15 至 §11-17 定为「不做」而关闭的项记为满足。放弃或暂停的判据：P4-03 闸门不过；浏览器与 Electron 上主选区和复制降级都不可用；Secret Service 不可用，或其保护强度不被 §11-15 的决定接受且没有替代；Rune 在 Linux 上连续超过 §11-3 约定的周数无法升级，且有阻断缺陷；AUR 维护负担超出维护者能承受的范围。任一成立，就暂停 Omarchy 分发（把 AUR 包标记为过期或撤下），不影响 macOS 与 Windows。结论写回 CROSS-PLATFORM.md §7。

改动：`docs/CROSS-PLATFORM.md §7`

参照：docs/CROSS-PLATFORM.md §7 阶段 4

验收：

- 退出条件逐条附证据链接
- 放弃判据逐条有结论
- 维护者签字 go 或暂停

验证：维护者评审。
