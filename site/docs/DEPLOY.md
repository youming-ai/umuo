# umuo.app 部署

官网（Vite + React）与 API（Void 中间件）运行在同一个 Cloudflare Worker：`umuo`（2026-11-02 由 `umuo-app` 改名）。
仓库以 `void.config.ts` 为 Worker 配置来源，使用 Vite 与 Void 构建，使用 `cf` 部署和管理 Cloudflare 资源。

线上已使用 Void 构建并通过 `cf` 部署；接管记录与 Workers Builds 设置见 [VOID-MIGRATION.md](VOID-MIGRATION.md)。

## 配置和资源

`void.config.ts` 声明自定义域名 `umuo.app`、`nodejs_compat`、访问开关与绑定：

| 绑定 | 资源 | 用途 |
| --- | --- | --- |
| `ASSETS` | Vite 生成的静态资源 | 九种语言预渲染页面 |
| `VERSION_METADATA` | 版本元数据 | Void 就绪探针 |
| `LICENSES` | KV `umuo-licenses` | 许可证与已激活设备、领取码、webhook 去重与限流 |

没有 R2 绑定；上线通知表单与 `/api/notify` 已删除（原 KV `umuo-notify`），
客户端安装包改由 GitHub Releases 提供（原 R2 桶 `umuo-releases` 已删除）。`scripts/check-void-build.ts` 核对构建输出里只有上面这些绑定加 `void.config.ts` 的 vars。

## 许可证（US$9 一次买断）

客户端试用 7 天后需要激活，每个许可证最多同时激活 3 台 Mac。接口与规则见 `worker/src/billing.ts`：`POST /api/checkout`、`POST /api/waffo/webhook`、
`GET /api/license/claim`、`POST /api/license/activate`、`POST /api/license/verify`、`POST /api/license/deactivate`。
已激活设备（设备 ID、电脑名称、激活时间）存在 `LICENSES` 的 `dev:<买家身份>`，没有过期时间，解绑时移除。配置：

| 名称 | 位置 | 说明 |
| --- | --- | --- |
| `WAFFO_PRIVATE_KEY` | 远端 secret | Waffo 商户 RSA 私钥（PEM），不进仓库与构建输出 |
| `WAFFO_ENV` | `void.config.ts` vars | `prod` 或 `test` |
| `WAFFO_MERCHANT_ID`、`WAFFO_STORE_ID` | 远端 secret（仓库公开，不写进来） | Waffo 商户与店铺 ID |
| `WAFFO_PRODUCT_LICENSE` | 远端 secret | 许可证商品（US$9 一次买断）ID |

缺任何一项，结账与 webhook 回 503，领取、激活、校验与解绑照常（只依赖 KV）。Waffo 后台的 webhook 地址填
`https://umuo.app/api/waffo/webhook`，订阅 `order.completed` 与 `refund.succeeded`。
`cf` 部署从**最新上传**继承 secret：部署前确认最新上传带有上面四个 secret，否则用 `--secrets-file` 显式带上（见 VOID-MIGRATION.md）。

`nodejs_compat` 要保留：Void 运行时用到 `node:async_hooks`，Waffo SDK 用到 `node:crypto`。

变更正式资源或路由前检查配置并运行 `scripts/void-config.test.ts`。

## 开发与验证

需要 Bun ≥ 1.4（版本以 `package.json` 的 `packageManager` 为准）、Node ≥ 24.21。本机默认 Node 较低时，可在以下命令前加 `mise exec node@24 --`。

```bash
bun install --frozen-lockfile
bun run build:web        # 为 Worker 开发准备预渲染页面
bun run dev:worker       # Vite + Void
bun run verify           # lint、类型、Vitest、官网与 Worker 构建
```

构建后的 `.cloudflare/output/v1` 和 `.void/` 是 Void / Cloudflare 插件生成物，
不可作为配置来源提交。部署走 `cf deploy --prebuilt`，不用 `void deploy`，所以不产生也不提交 `void.lock.json`。
静态资源走 Void Worker 后再通过 `ASSETS` 返回：带哈希的 `/assets/*` 由 Worker 改为一年 `immutable`，
所有响应统一补 `X-Frame-Options`、`Referrer-Policy`、`Permissions-Policy` 等安全头（见 `worker/src/dispatch.ts`）。

## Cloudflare 与生产部署

使用 `bunx cf auth whoami` 查看 cf 身份；登录或切换账户使用 `bunx cf auth login`。
构建与部署入口是（`deploy` 用 `cf deploy --prebuilt` 部署 Void 构建产物，见 `scripts/cf-deploy.ts`）：

```bash
bun run build
bun run deploy
```

部署前核对 `WAFFO_PRIVATE_KEY` 仍在最新上传里（见上文）；Workers Builds 与回滚按 [迁移手册](VOID-MIGRATION.md) 执行。
正式配置显式关闭 `workers_dev` 和 `preview_urls`；不要为通过就绪检查擅自打开生产公开入口。
改域名、绑定或 Workers Builds 设置前后，核对域名、绑定与活动版本。

## 客户端安装包

客户端的发布工作流把安装包上架到 GitHub Releases，官网 Worker 负责 302 跳转（`no-store`）。[客户端发布手册](../../docs/release/RELEASE.md)

| 路径 | 跳到 |
| --- | --- |
| `/download/macos` | `https://github.com/youming-ai/umuo/releases/download/v<最新>/umuo-v<最新>.dmg`（读 `releases/latest` 的跳转得到 tag，缓存 5 分钟；查不到时跳到最新 Release 页面） |
| `/download/macos/appcast.xml` | `https://github.com/youming-ai/umuo/releases/latest/download/appcast.xml` |

`/download/macos/` 下的其他旧地址（`update.json`、`latest.json`、带版本号的安装包与更新包）与 `/api/release` 已删除，返回 404。
