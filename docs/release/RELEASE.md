# 发布、签名与 Sparkle 更新

> 开发命令见 [README](../../README.md)，真机走查见 [原生真机走查](NATIVE-WALKTHROUGH.md)。

客户端只发 Apple Silicon（arm64）、macOS 14+ 的包。正式包用 Developer ID Application 证书签名并经 **Apple 公证**（`.app` 与 `.dmg` 都已 staple）；
真实 N → N+1 更新实测与 Homebrew Cask 是待办（见 [开发计划](../IMPLEMENTATION-PLAN.md) 阶段 G）。

## 自动发布（`.github/workflows/release.yml`）

- **触发**：[Release 工作流](../../.github/workflows/release.yml) 监听合入 `main` 的客户端相关路径。工作流的 `push.paths` 包含原生源码、Rust 源码及依赖、打包脚本和随包许可材料，并排除 Markdown 与原生测试目录。也可在 Actions 里为 `main` 手动运行并指定版本号，须高于当前 Latest。
- **门禁**：发布前调用 [CI](../../.github/workflows/ci.yml)。更新发布路径时，同步检查 CI 的 push 过滤规则，确保每次合入都走对应的验证入口。
- **版本**：`Cargo.toml` `[workspace.package]` 的主.次版本 + 本工作流的运行序号（如 `v0.2.12`）；手动运行可指定 `X.Y.Z`；须与 `Cargo.toml` 同一主.次版本、修订号不超过当次运行序号（否则之后的自动版本都不高于它），要跳号先提高 `Cargo.toml` 的次版本。
  Release 或同名 tag 已存在时直接失败。
- **构建**：macos-15（Apple Silicon）runner，Xcode 26 正式版（`.github/scripts/select-xcode.sh`），Rust 版本由 `rust-toolchain.toml` 固定；
  `apps/macos/scripts/bundle.sh --version <版本>` 编 arm64 release、组装 `.app`、自检、打 `.dmg` 与 `.app.tar.gz`；
  `scripts/sparkle-appcast.ts` 签更新包并生成 appcast。
- **发布**：`gh release create` 发**正式版并标 Latest**（不是预发布），说明里写明 Apple Silicon、macOS 14+ 与安装方式。
- **更新说明**：GitHub 按上一正式版的 tag 和本次提交生成 Markdown，Sparkle 清单与 GitHub 发布页共用这份变更说明。安装提示放在发布页。
- **并发**：同一时间只发一个版本，进行中的不取消。GitHub 并发组最多只留一个排队中的运行：前一次还在跑时又合入两次，
  先排队的那次会被顶掉，只有最新一次出包（它已包含中间的改动）。
- **权限**：工作流默认 `contents: read`，只有构建发布的 job 有 `contents: write`。

发布附件和下载入口如下。

| 附件 | 用途 |
| --- | --- |
| `umuo-v<版本>.dmg` | 安装包，文件名带版本号；官网 `/download/macos` 由 Worker 读 `releases/latest` 的跳转拿到最新 tag，再 302 到 `releases/download/v<版本>/umuo-v<版本>.dmg` |
| `umuo.app.tar.gz` | Sparkle 更新包；appcast 的 enclosure 指向 `releases/download/v<版本>/umuo.app.tar.gz` |
| `appcast.xml` | Sparkle 清单；包内 SUFeedURL 为 `https://github.com/youming-ai/umuo/releases/latest/download/appcast.xml` |

`releases/latest/download/<固定名>` 永远指向最新的正式 Release，因此发布即上线，官网无需部署、也不存安装包。
不要改附件名，也不要把 Release 标成预发布：预发布不算 latest，下载与更新都会停在上一版。
官网 `/download/macos/appcast.xml` 也 302 到最新的 appcast.xml，早期构建的 SUFeedURL 指向官网这个地址，照样能收到更新。

### 发布失败后的清理

`gh release create` 会同时建 tag 与 Release；失败在上传附件途中时，可能留下草稿 Release 或孤立的 tag，
下一次同版本发布会被防重检查拦下。清理后再重跑：

```bash
gh release view v0.2.N                       # 看是否留下了（草稿）Release
gh release delete v0.2.N --yes --cleanup-tag  # 删 Release 并连同删除 tag
git push origin --delete v0.2.N              # 只剩 tag、没有 Release 时
```

然后在 Actions 里重跑失败的那次运行（版本号不变），或用 workflow_dispatch 指定版本手动发布。
自动版本号含运行序号，新的一次合入会自然用下一个号，不受旧的残留影响。

## 本机组装

`bun run bundle:macos -- --version X.Y.Z`（即 `apps/macos/scripts/bundle.sh`）只产出文件、**不上传**，须在 Apple Silicon 上跑：

- 正式组装需要 `SPARKLE_PUBLIC_ED_KEY`（写进包内 `SUPublicEDKey`）；编一次 arm64 release（独立 scratch 目录 `.build/bundle-arm64`），
  以 macOS 14 为部署目标，嵌入 Sparkle.framework 与 CTranscribe.framework（两者是上游的通用框架，组装时去掉 x86_64 切片后重签），
  按 Sparkle 官方顺序由内向外重签；未设 `APPLE_SIGNING_IDENTITY` 时用固定自签名证书（本机自测），缺证书或私钥就失败，不降级到 ad-hoc。
- 正式组装在 Info.plist 写 `UmuoLicenseRequired`，包才要求许可证（PRD §5.12）；`--quick` 不写，不限制使用。
- 组装后自检：codesign、Info.plist 关键值、主程序为 arm64、框架含 arm64 切片、资源包与许可文件位置，再从 `.app` 里跑 `--selftest`。
- `--quick` 复用 `verify.sh` 刚编好的 debug 产物，只做 ad-hoc、不公证、不打 `.dmg`，是 `bun run verify` 里的打包冒烟。

产物在 `apps/macos/dist.noindex`：`umuo.app`、`umuo-vX.Y.Z.dmg`、`umuo.app.tar.gz`；再跑 `bun scripts/sparkle-appcast.ts "$PWD/apps/macos/dist.noindex" X.Y.Z [更新说明.md]`
生成 `appcast.xml`。正常发布走 release.yml；本机产物只用于自测。

## Sparkle 原生应用内更新

- SwiftPM 锁定 Sparkle 2.10.0，`App/AppUpdater.swift` 在主线程持有唯一更新会话；菜单和关于页接到原生更新 UI。
- 裸开发构建与 `--quick` 不启动更新；正式包写入 HTTPS feed 与 Ed25519 公钥。
- 不启用系统信息上报，不默认自动安装；自动检查遵循 Sparkle 的用户授权流程。
- 自签名与 ad-hoc 包没有 Team ID，附加关闭库校验权利；Developer ID 包保留库校验。
- `scripts/sparkle-appcast.ts` 用官方 `sign_update` 签名，再独立以包内公钥验签，生成含最低 macOS 14.0.0 的 appcast；
  签名错误、篡改包与 XML 版本注入由工具测试拦截。
- 发布清单内嵌 Markdown 更新说明，Sparkle 在安装前展示。说明为空时显示版本页链接。

### 密钥

首次准备（只需一次；私钥只进入本机 Keychain）：

```bash
swift package --package-path apps/macos resolve
bin=apps/macos/.build/artifacts/sparkle/Sparkle/bin
"$bin/generate_keys" --account app.umuo.desktop          # 首次会创建签名密钥
```

备份并交给 Release 工作流（私钥只出现在本机的临时文件里，用完即删）：

```bash
"$bin/generate_keys" --account app.umuo.desktop -x ~/Desktop/umuo-sparkle-private.key  # 导出私钥
# 把这个文件存进密码管理器作为离线备份
gh variable set SPARKLE_PUBLIC_ED_KEY --body "$("$bin/generate_keys" --account app.umuo.desktop -p)"
gh secret set SPARKLE_PRIVATE_KEY < ~/Desktop/umuo-sparkle-private.key
rm -P ~/Desktop/umuo-sparkle-private.key
```

换电脑时用 `generate_keys --account app.umuo.desktop -f <备份文件>` 导回 Keychain。**丢了私钥，已发出去的版本就再也收不到更新。**
本机 `sign_update` 默认读 Keychain；自动化用 `SPARKLE_PRIVATE_KEY_PATH` 指向导出的私钥文件，不把私钥放命令参数、日志或仓库。
Release 工作流使用 repository variable `SPARKLE_PUBLIC_ED_KEY` 与 secret `SPARKLE_PRIVATE_KEY`，后者写入权限 600 的临时文件并在退出时删除。

官方依据：[程序化接入](https://sparkle-project.org/documentation/programmatic-setup/)、
[手动签名顺序](https://sparkle-project.org/documentation/sandboxing/#code-signing)、
[发布与 appcast](https://sparkle-project.org/documentation/publishing/)。

## Developer ID 签名与公证

Release 用 `Developer ID Application: Youming Tang (C4ZMU8RNA3)` 签名（SHA-1 `34E3EAB879D8D79566805F625BD193EDA3A3860C`，
与 Fetchly 同一张证书），开启 hardened runtime、请求 Apple 安全时间戳并保留库校验。
`bundle.sh` 在 `APPLE_ID`、`APPLE_APP_PASSWORD`（Apple ID 的 App 专用密码）、`APPLE_TEAM_ID` 都设了时用 `notarytool --wait` 公证，
先公证并 staple `.app`，再从它打 `.app.tar.gz` 与 `.dmg`，`.dmg` 再单独公证并 staple；只设了其中一部分或身份不是 Developer ID 会被提前拒绝。
Sparkle 的 Ed25519 更新包签名是另一套密钥，保持不变。

- 每次发版复用同一张证书：designated requirement 与 Keychain 访问分区（Team ID）因此在升级间保持不变。
- 从自签名版本升级到首个 Developer ID 版本属于身份变化，TCC 权限与 Keychain 可能需要用户重新授权一次；之后同 Team ID 升级应无需再授权，需按走查 §7.17 验收。
- 证书与私钥（`.p12`，含 Developer ID G2 中间证书）及其密码只在仓库外保存，并存入密码管理器备份。

### GitHub Actions

仓库 Secrets：`UMUO_SIGNING_P12_BASE64`（Developer ID `.p12` 的 Base64）、`UMUO_SIGNING_P12_PASSWORD`，
以及公证用的 `APPLE_ID`、`APPLE_APP_PASSWORD`、`APPLE_TEAM_ID`。
Release 构建前调用 `.github/scripts/import-signing-identity.sh`：用随机密码创建临时钥匙串、导入身份，
按工作流里写死的 `SIGNING_CERT_SHA1` 核对是同一张证书，把临时钥匙串加入 runner 搜索列表（保留原有路径），
再用同一身份试签临时程序并验证，成功后才导出 `APPLE_SIGNING_KEYCHAIN`；导入后删除临时 `.p12`，构建后 `always()` 删除临时钥匙串。
Developer ID 证书链到 Apple 根证书，不需要修改任何信任设置。导入步骤限制两分钟；公证通常几分钟，job 上限 90 分钟。
缺 Secrets 或证书对不上时发布失败，不发布身份变化的包。PR 门禁与 `--quick` 不访问发布密钥，仍用 ad-hoc。

## 本机自签名证书

未设 `APPLE_SIGNING_IDENTITY` 时，`bundle.sh` 用固定的 `umuo Self-Signed` 证书（`apps/macos/packaging/umuo-signing.pem`，按 SHA-1 选身份），
只用于本机自测：没有 Team ID、没有安全时间戳、不能公证。
本机私密材料在 `~/.config/umuo/signing/`（目录 700，私密文件 600），打包默认使用其中的 `umuo.keychain-db`（存在时），
可通过 `APPLE_SIGNING_KEYCHAIN` 指定其他钥匙串。锁定后先解锁（不在终端或日志显示密码）：

```bash
security unlock-keychain -p "$(cat ~/.config/umuo/signing/keychain-password)" ~/.config/umuo/signing/umuo.keychain-db
```

`.github/scripts/import-signing-identity.sh` 专供临时 CI runner，不在本机运行。

### 自签名包关闭了库校验

无 Team ID 的自签名与 ad-hoc 包由 `bundle.sh` 加上 `com.apple.security.cs.disable-library-validation`，
否则嵌套框架加载不了；而 umuo 同时持有辅助功能、输入监控、屏幕录制与麦克风授权。
现有缓解是删掉指向构建机的绝对 rpath（组装与自检两处都查），hardened runtime 也不允许 DYLD 环境变量注入；
正式发布的 Developer ID 包保留库校验；本机自签名包只用于自测，不分发。不要为省事把 Developer ID 路径的库校验关掉。

### 升级后的 Keychain 访问

API Key 保存在文件 Keychain。自签名正式包的代码要求沿用同一证书，但 Keychain 的访问分区还记录了构建的 `cdhash`。
v0.2.47 → v0.2.48 已观察到 `ACL partition mismatch`。新版启动后若静默读取被拒，会弹一次「umuo 已更新」提示（每个版本一次），用户点「授权读取」即发起系统授权；也可在设置 → 引擎点「授权读取」。完成后重新静默读取，确认凭据可用。
若仍无法读取，可重新保存原 Key。自签名升级后可能需要重复授权。

Developer ID 使用 Team ID 作为访问分区。切换后的首版需验收旧条目授权，再用同一 Team ID 连续发布两版验证静默读取。
操作见[真机走查 §7.17](NATIVE-WALKTHROUGH.md#7-快捷面板历史设置)。[Apple Security 源码](https://github.com/apple-oss-distributions/Security/blob/main/securityd/src/clientid.cpp)

迁移时可评估 Data Protection Keychain（[TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains)）。
前提：它的访问组来自 `keychain-access-groups` / `application-identifier` 签名权利，这些权利必须由 provisioning profile 授权，
所以除了 Developer ID 证书，还要为 `app.umuo.desktop` 生成并嵌入 Developer ID provisioning profile（`Contents/embedded.provisionprofile`）。
自签名与 ad-hoc 构建没有 Team ID，拿不到这些权利，所以在此之前不能切换。
切换时先读 Data Protection Keychain，读不到再尝试旧的文件 Keychain，成功后写入新位置；
同时保证 CI 与 `--quick` 的 ad-hoc 包仍能走旧路径或明确跳过，`--selftest` 的 Keychain 项相应调整。

## 必须守住的兼容性

- Bundle ID 保持 `app.umuo.desktop`，Keychain service 同名、account 为供应商 id；读取旧文件 Keychain，不能切到另一套存储后让 Key 消失。
- `.app` 名 `umuo.app` 不变；可执行文件名 2026-12-02 起由 `umuo-desktop` 改为 `umuo`。旧 LaunchAgent 指向 `…/umuo.app/Contents/MacOS/umuo-desktop`，新版启动时改写成当前路径（`Autostart.migrateRenamedExecutable`）。
- 配置目录仍为 `~/Library/Application Support/app.umuo.desktop`，由 FFI `defaultConfigDir()` 返回。
- `settings.json` 字段与 camelCase 格式不变，只由 Rust 读写；Swift 只提交 patch，保留未知字段。
- 历史沿用 `history.db` 与 `umuo-store` 的迁移；不要更改已发布迁移。
- 默认键位只影响新装，不改写旧用户保存的键位。
- 附件命名（`umuo-v<版本>.dmg`、`umuo.app.tar.gz`、`appcast.xml`）与 SUFeedURL 不变。
