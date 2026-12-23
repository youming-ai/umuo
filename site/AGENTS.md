# Agent Instructions

本文件是本仓库对 AI agent 的唯一指令来源，`CLAUDE.md` 只做指针。

## 仓库范围

这里是 umuo 仓库的 `site/`：**umuo.app 官网（`apps/web`）与它的 Worker（`worker`）**，下文路径都相对 `site/`。
它是独立的 Bun 项目，命令都在 `site/` 里跑；客户端代码在仓库根目录（`apps/`、`crates/`），不要搬进来。
umuo 免费、按 GPL-3.0 许可证开源（仓库已于 2026-11-02 公开），纯 BYOK、功能不锁；可选的 US$9 支持者许可（Waffo 代收、Worker 签发、KV 只存密钥哈希）不锁任何功能、没有试用与门控，买了只在客户端设置里显示「支持者」（2026-12-16 加回，见根目录 `docs/PRD.md`）。没有付费版、试用或功能门控，官网不要写成「专业版」或「解锁」。

## 常用命令

```bash
bun install
bun run dev:web        # 官网
bun run build:web      # 生成本地 Worker 所需的预渲染页面
bun run dev:worker     # Vite + Void
bun run verify         # lint + type-check + vitest + 官网及 Void Worker 构建
```

Node 需 ≥ 24.21；本机默认版本较低时用 `mise exec node@24 -- bun run verify`。
`void.config.ts` 是正式 Worker 配置的唯一来源：域名、访问开关和日志均显式声明，改它们会影响部署。
Void 中间件（`middleware/01.legacy.ts`）把请求全部交给 `worker/src/dispatch.ts`；缓存头与安全头也在那里设。
正式配置由 `scripts/void-config.test.ts` 检查。
`cf` 管理 Cloudflare 资源与预构建部署（`scripts/cf-deploy.ts` 核对 `.cloudflare/output/v1` 后调 `cf deploy --prebuilt`）；
Vite + Void 负责开发和构建。Worker 只为支持者许可用到 KV 绑定 `LICENSES` 与 `WAFFO_*` 配置：`WAFFO_PRIVATE_KEY`、`WAFFO_MERCHANT_ID`、`WAFFO_STORE_ID`、`WAFFO_PRODUCT_LICENSE` 都是远端 secret（仓库公开，不写进来），`WAFFO_ENV` 写在 `void.config.ts` 的 vars；缺任何一项，结账与 webhook 回 503（领取与激活只依赖 KV）。接口与规则见 `worker/src/billing.ts`。
生成的 `.cloudflare/` 和 `.void/` 不提交。

线上由 Void 构建、`cf` 部署，`main` 上 `site/*` 有改动即经 Workers Builds 自动上线；调整 Workers Builds 或回滚前，
先读 `docs/VOID-MIGRATION.md`。正式部署、远端验证与回滚只由负责人执行；本地构建、测试和 cf 的 dry-run 可独立运行。

## 官网的硬约束

- **文案只有一个来源**：`apps/web/src/content/<locale>.ts`，九种语言（en / zh-cn / zh-tw / ja / ko / fr / de / es / vi，语言切换器按这个顺序）结构一致；新增文案九种语言都要写，
  `content.test.ts` 会拦空串与漏翻。组件不写死句子。
- **预渲染必须能 hydrate**：渲染期不读 `window`、不用随机数和计时器，副作用放进 effect（`hydration.test.tsx` 守着）。
- **不放假下载链接**：`MACOS_DOWNLOAD_URL` 指向 Worker 的 `/download/macos`（Worker 读 GitHub `releases/latest` 的跳转拿到最新 tag，再 302 到 `umuo-v<版本>.dmg`，缓存 5 分钟）；设回 `null` 时下载按钮变为不可点。官网不显示版本号，也不在页面里调 GitHub API。
- 站点有首页（一屏）、`/pricing` 定价、`/terms` 服务条款与 `/privacy` 隐私政策四页（后三页 2026-12-22、23 为 Waffo 店铺审核加回，每页都有 `/<locale>/…` 固定语言地址）。隐私政策写的是实际行为（本机存储、联网对象、KV 与日志保留时长），改动这些行为时同步改九种语言。页眉左边是 logo（蓝底、从水里探出头的小水獭，`LogoMark` 与 `public/favicon.svg` 是同一张图，`__tests__/logo.test.ts` 盯着两者一致；客户端的菜单栏图标是这只水獭的单色剪影版），右边是定价、服务条款、隐私政策链接（≤859px 只留定价，页脚那份始终保留）、语言切换、主题切换与 GitHub 标志图标链到源码。定价页必须写明功能全部免费、支持者许可不解锁功能。页脚先是一行循环滚动的模型供应商（OpenAI、Anthropic、Google Gemini、DeepSeek、OpenRouter、Ollama，只在首页），下面靠右只链到服务条款与隐私政策（每页都有，Waffo 审核要求），不放版权、源码与联系邮箱链接。页面清单是 `config.ts` 的 `PAGES`（Worker 的 `locale.ts` 另有一份，测试比对），页面之间整页加载，`lib/router.tsx` 从地址读语言与页面。支持者许可付完款跳回 `/<locale>?claim=…`，由首页章首下面的 `SupportLine` 就地领取密钥（平时不显示，购买入口只在定价页），不另设 `/activate` 页；真要再加页面，预渲染（`vite.config.ts`、`scripts/prerender-web.ts`）与 Worker（`worker/src/dispatch.ts`、`locale.ts`）都要相应加上。
- **产品范围**：文字翻译、OCR 截图翻译、语音输入后翻译，完全免费、纯 BYOK。修改产品页面前读根目录 `docs/PRD.md` 与 `docs/PRD-CONFORMANCE.md`；只宣称已发布能力。账号、订阅、付费版、官方额度与 AI 网关退出范围，不继续宣传为即将推出。
- **免费与开源**：umuo 免费、功能不锁，没有付费版、内购或试用期；模型调用费用只在用户与供应商之间。可选的 US$9 支持者许可（Waffo 代收、Worker 签发、KV 只存密钥哈希）不锁任何功能、没有试用与门控，买了只在客户端设置里显示「支持者」，文案只放在 `hero.support`（`content.test.ts` 盯着别处不出现收费说法）。整个仓库（含官网）按 GPL-3.0 许可证开源，源码地址是 `apps/web/src/config.ts` 的 `SOURCE_URL`（github.com/youming-ai/umuo，2026-11-02 公开）。同文件的 `SOURCE_PUBLIC` 已打开：页眉右侧有 GitHub 源码链接，下载区卖点里的「开源」和下载后的 Releases 退路也链到仓库；首页下载旁不放说明句。仓库若再改为私有，须先把它改回 false（关闭时页面上不出现任何仓库链接）。「umuo」名称与水獭图标不随 MIT 授权。
- **定价与条款页**：文案在 `content/<locale>.ts` 的 `pages`，九种语言都写。条款里的经营者（umuo.app，日本）、联系邮箱、14 天退款与数据处理须和 Waffo 商户资料、`worker/src/billing.ts` 的实际行为一致，改一处就核对另两处，并更新条款日期。
- **语言地址**：`umuo.app/` 按访客自动挑语言，Worker（`worker/src/locale.ts`）按 cookie `umuo-lang` → `Accept-Language` → 简体中文挑一份 `dist/<locale>/index.html` 返回；`/en`、`/ja` 这类地址固定那一种语言、不写 cookie，`/en/`、`/en/<任意>` 301 到 `/en`。canonical 是 `/<locale>`，hreflang 列出各语言并以 `/` 作 x-default。页面上切换语言写 cookie、就地换内容，在 `/<locale>` 上同时把地址换成新语言。

## 视觉方向：「对照本」

官网排成一本双语对照本，这是定过的方向，别退回通用的 landing 模板：

- **首页只有一屏、不滚动**：上面标题在左、下载在右，下面是占满页宽、左右两页对照的演示；字小、话少，加文案前先想能不能不加。改动后用 1280×720 与 1024×720 量一下 `scrollHeight`。
  手机（触屏）上单栏可滚动：标题、导读、下载按钮，下面是演示；背景字符网格与桌面相同，不要为手机按视口高度再分档。
- 暖纸咖啡墨字，全站自托管 Open Sans（中日韩回落系统字体）；主题色只取水獭本身的咖啡色系（`#A8734D` / `#7E5236` / `#2A1F1A` / `#F4E6D2`）。
  **界面不用蓝**：logo 底色的蓝（`#0A84FF` / `#5FB2FF`）只留在 logo 图里。令牌与组件规范见 `DESIGN.md`。
- 左对齐，但页面网格居中并铺满（最宽 68rem）；章首标题在左、下载在右。
- 字体只用自托管或系统字体，不引 Google Fonts 等外部服务（大陆访问不稳且阻塞首屏）。
- **不要加回**：深色光晕 / 渐变、胶囊形或眉题标签、标题里的渐变字、供应商以外的跑马灯、`A · B · C` 式中间点、千篇一律的圆角卡片墙、无意义的 01/02/03 编号。
- 自发动效只有三处，都只在加载时演一次、尊重 reduced-motion：首屏按块进场，译文逐字流式出现（末尾光标闪 3 次即停），标题「所见皆可译」的动词原位轮换两圈后停住（可暂停；2026-12-23 用户要求加回）；切换演示模式时重新流出，属于访客触发。唯一的循环动画是首页页脚的供应商滚动（悬停即停，不放暂停按钮；2026-12-23 用户定）。
  时长、缓动与原则见 `DESIGN.md` 的 Motion 一节：只引用 `--dur-*` / `--ease-*` 令牌；位移类只动 `opacity` / `transform` / `filter`，颜色类状态变化可过渡 `color` / `background-color` / `border-color`；不引入动画库。
