---
name: umuo.app
description: macOS AI 翻译工具 umuo 的官网——排成一本双语对照本
colors:
  paper: "#fcf9f5"
  paper-shade: "#f4ece1"
  paper-white: "#ffffff"
  ink: "#2a1f1a"
  ink-soft: "#5c4638"
  ink-faint: "#7d6252"
  otter-coffee: "#a8734d"
  otter-coffee-deep: "#7e5236"
  otter-coffee-lift: "#8c5d3f"
  otter-coffee-edge: "#553620"
  cheek-cream: "#efd9bd"
  rule: "#e6dccf"
  rule-strong: "#cdbba7"
  logo-water: "#0a84ff"
typography:
  display:
    fontFamily: "Open Sans, -apple-system, PingFang SC, Hiragino Sans, Apple SD Gothic Neo, sans-serif"
    fontSize: "clamp(2.25rem, min(4.4vw, 8svh), 4.25rem)"
    fontWeight: 600
    lineHeight: 1.08
    letterSpacing: "-0.02em"
  lead:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "1.1875rem"
    fontWeight: 400
    lineHeight: 1.6
  body:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "1.0625rem"
    fontWeight: 400
    lineHeight: 1.6
  label:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 500
    lineHeight: 1.4
  keycap:
    fontFamily: "-apple-system, BlinkMacSystemFont, Segoe UI, system-ui, sans-serif"
    fontSize: "0.6875rem"
    fontWeight: 500
    lineHeight: 1
  display-narrow:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "clamp(1.875rem, 8.5vw, 2.25rem)"
    fontWeight: 600
    lineHeight: 1.08
  display-touch:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "clamp(2rem, 9.5vw, 2.5rem)"
    fontWeight: 600
    lineHeight: 1.12
  translation:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "1.3125rem"
    fontWeight: 400
    lineHeight: 1.5
  translation-demo:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "clamp(1.1875rem, 2.8svh, 1.5rem)"
    fontWeight: 400
    lineHeight: 1.5
  control:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "0.9375rem"
    fontWeight: 500
    lineHeight: 1.4
  note:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "0.8125rem"
    fontWeight: 400
    lineHeight: 1.5
  translation-narrow:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "1.125rem"
    fontWeight: 400
    lineHeight: 1.5
  lead-narrow:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.6
  tag:
    fontFamily: "Open Sans, -apple-system, PingFang SC, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 500
    lineHeight: 1.4
rounded:
  wave: "2px"
  selection: "3px"
  tag: "4px"
  keycap: "5px"
  control: "6px"
  button: "1rem"
  popover: "8px"
  logo: "9px"
  card: "10px"
  demo: "12px"
spacing:
  gutter-mobile: "20px"
  gutter: "24px"
  page-max: "76rem"
  nav-height: "4rem"
  button-height: "3.5rem"
  press-depth: "4px"
components:
  button-solid:
    backgroundColor: "{colors.otter-coffee-deep}"
    textColor: "{colors.paper-white}"
    rounded: "{rounded.button}"
    padding: "0 28px"
    height: "3.5rem"
  button-solid-hover:
    backgroundColor: "{colors.otter-coffee-lift}"
  keycap:
    backgroundColor: "{colors.paper-white}"
    textColor: "{colors.ink-soft}"
    typography: "{typography.keycap}"
    rounded: "{rounded.keycap}"
    height: "22px"
  tag:
    textColor: "{colors.otter-coffee-deep}"
    rounded: "{rounded.tag}"
    padding: "1px 6px"
  demo-panel:
    backgroundColor: "{colors.paper-white}"
    rounded: "{rounded.demo}"
  demo-switch:
    backgroundColor: "{colors.paper-shade}"
    textColor: "{colors.ink-faint}"
  demo-switch-active:
    backgroundColor: "{colors.paper-white}"
    textColor: "{colors.ink}"
---

# Design System: umuo.app

## Overview

**Creative North Star: "对照本"**

官网排成一本双语对照本：暖白纸面、咖啡色墨字，原文与译文像左右两页一样并排。产品大部分时间藏在快捷键背后，
所以页面不靠插画或渐变制造气氛，而是把**真实的键位、真实的选区、真实的前后对照**当作主角。

颜色只取 logo 里那只水獭：皮毛咖啡、耳朵深咖、眼鼻墨色、脸颊奶油。logo 底色的蓝只留在 logo 图里，界面不用蓝。
组件气质是 **Mac 原生的克制**，只有桌面上的下载按钮例外：沿用「节拍」设计语言的**厚底可按压**（多邻国式）。底部是实心厚边，悬停时微微上抬，按下时下沉，一眼就知道能按。
键帽像真键盘；分隔靠细线和装订线，不靠卡片墙。
首页一屏，另有定价与条款两张普通长页（`.text-page`，定价分左右两栏、中间一道装订线）；桌面不滚动，手机上文字、下载与演示排成一列，可以滚动（见 Layout › 手机端）。

**Key Characteristics:**
- 暖纸 + 咖啡墨的单色系，靠明度与线条分层，不靠第二种色相
- 左对齐的文字，居中铺满的页面网格（最宽 76rem）
- 区块头像书的章首：标题在左，描述在右
- 首屏按块进场和译文逐字流出各演一次（自发动效仅此两处）；主标题与页脚供应商列表均为静态排版，全站无循环动画
- 浅色 / 深色 / 高对比三套主题共用同一组语义令牌

## Colors

单一暖色系：纸、墨、咖啡三层，强调靠加深而不是换色。

### Primary
- **水獭咖啡 Otter Coffee** (`otter-coffee`)：皮毛色。用于装饰性线条，例如演示面板顶部的书脊线、键帽底边、焦点框、截图模式的虚线框。
- **耳朵深咖 Otter Coffee Deep** (`otter-coffee-deep`)：唯一的「行动色」。实心下载按钮的底色、当前演示模式键帽的字与底边、「开发中」「预览版」标签的字。在纸面上对比约 6:1，可以直接承载文字。
- **抬起深咖 Otter Coffee Lift** (`otter-coffee-lift`)：实心按钮悬停时的底色，比常态略亮，像按钮被抬起。
- **厚边深咖 Otter Coffee Edge** (`otter-coffee-edge`)：实心按钮底部 4px 厚边，比底色深一档，表现按钮的厚度。

### Neutral
- **暖纸 Paper** (`paper`)：全站底色。
- **纸背 Paper Shade** (`paper-shade`)：演示的选项卡底条、底部提示条这类「次一级纸面」，以及语言菜单的当前项。
- **白页 Paper White** (`paper-white`)：浮起的内页：演示面板、浮窗、键帽、次按钮。
- **咖啡墨 Ink** (`ink`)：正文与标题。取自水獭眼鼻。
- **淡墨 Ink Soft** (`ink-soft`)：副文、导读段落、原文。
- **浅墨 Ink Faint** (`ink-faint`)：注释、页脚、未选中的演示模式。在纸背色上 4.79:1，已经是能承载小字的下限，不要再调浅。
- **细线 Rule / 粗线 Rule Strong** (`rule`, `rule-strong`)：分隔线、边框、字符网格。
- **脸颊奶油 Cheek Cream** (`cheek-cream`)：文字选区与演示中「被选中的原文」底色。

### Logo only
- **Logo 水蓝** (`logo-water`)：只存在于 logo 图（`LogoMark`、`public/favicon.svg`）。界面任何地方都不引用它。

### Themes
深色主题把纸换成深咖啡（`#181310` 起），墨换成奶油（`#f4e6d2`），强调色提亮为 `#c48d65` / `#e0b48f`，
实心按钮改成浅咖底配深色字（`#c48d65` / `#1c140f`）。高对比主题（`prefers-contrast: more`）设 `color-scheme: dark`，用纯黑底、白字、`#ffbe8a` 强调，并用反色底（`#ffbe8a` 配 `#000000` 字）或 2px 强调内描边区分当前项与悬停项。
所有颜色都通过 `apps/web/src/styles/app.css` 的语义变量（`--paper`、`--ink`、`--accent`、`--accent-strong`、`--button-fill` 等）切换，组件不写死色值。

### Named Rules
**The No-Blue Rule.** 界面里不出现蓝色。蓝是 logo 的水，不是 umuo 的墨。
**The One Action Color Rule.** 深咖是唯一的行动色，一屏之内实心深咖按钮只有一个。
**The Token-Only Rule.** 组件只引用语义变量，三套主题才能同时成立。

## Typography

**Display Font:** Open Sans（自托管可变字体 400–700，回落 -apple-system）
**Body Font:** Open Sans，中日韩字形由系统字体补齐（PingFang SC/TC、Hiragino Sans、Apple SD Gothic Neo）
**Label/Mono Font:** 键帽用系统 UI 字体，让 ⌃ ⌥ ⌘ 与 macOS 的写法一致

**Character:** 一款字体贯穿全站，靠字重与字号拉开层次；人文无衬线在中日韩系统字体旁边不抢戏。

### Hierarchy
- **Display**（600，`clamp(2.25rem, min(4.4vw, 8svh), 4.25rem)`，1.08）：首屏主标题（页面上唯一的标题），随视口高度缩放，保证一屏放下。中日文在文案里用换行符指定断点。
- **Lead**（400，1.1875rem，1.6，最宽 34em）：标题下的导读。
- **Body**（400，1.0625rem，1.6）：全站基准字号；首屏里的演示原文、译文与下载说明在它上下按视口收放。
- **Label**（500，0.875rem）：演示模式名、系统要求这类元信息。
- **Translation**（400，1.3125rem）：译文比原文（Body / Lead 档）大一号，是首屏里最显眼的一行字；首屏演示里按视口高度在 `clamp(1.1875rem, 2.8svh, 1.5rem)` 之间收放，≤1023px 收到 1.125rem，≤639px 收到 1.0625rem。
- **Control**（500，0.9375rem）：按钮、键帽与窄窗口里的演示原文。
- **Note**（400，0.8125rem）：演示底注、窄窗口的选项卡名。
- **Tag**（500，0.75rem）：状态标签与演示底部的提示条。
- 窄窗口与手机上的标题各有一档（`display-narrow` / `display-touch`），导读收到 1rem；语言选择框固定 1rem，iOS 上点进去不会自动放大页面。

### Named Rules
**The One Family Rule.** 只用自托管或系统字体，不引 Google Fonts 等外部字体服务。
**The Weight-Not-Color Rule.** 强调靠字重和字号，不用渐变字，也不只把标题里的某个词单独染色。

## Layout

页面网格居中，最宽 76rem，左右留白 24px（手机 20px）；文字一律左对齐。页眉高 4rem，透明地压在内容上。

首页恰好一屏：页面最小高度 `100svh`（iOS Safari 工具栏展开时的可见高度，桌面上等于 `100vh`），主内容吃掉页脚以外的高度，首屏垂直居中。左栏标题与下载（5fr），右栏演示面板（6fr），间距 `clamp(2rem, 5vw, 5.5rem)`。
640–1023px（Mac 半屏）仍是左右两栏；639px 以下的窄窗口改为单栏并收紧纵向节奏，演示照常显示。
改动首页后要在 1280×720 与 390×844 下确认 `scrollHeight` 不超出一屏。

### 手机端
手机（触屏，`(hover: none) and (pointer: coarse)`）单栏、可以滚动：
页眉左侧是 logo 与「umuo」，右侧是语言、主题和 GitHub。主体依次是标题、导读、下载区（含「复制链接，在 Mac 上打开」次按钮）与四种演示，底部以静态模型供应商列表收尾（自然折行居中）。
背景字符网格与桌面相同；logo 不加投影，页脚不画上边线。
演示底部「在这个页面连按两下 ⇧ / 按 ⌥D 试试」两条提示（`data-page-try`）在触屏上隐藏，手机没有键盘；截图与语音的提示讲的是 App 本身的用法，照常显示。
手机端不按视口高度分档：标题 `clamp(2rem, 9.5vw, 2.5rem)`、导读 1.0625rem，间距用定值；首屏放下标题、导读与下载，演示在下面。
平板（iPad）也命中这条件，排法相同。

## Elevation & Depth

以纸面分层为主，阴影只用在演示面板与桌面上的 logo，像纸上放着一张卡纸；手机上不用阴影。按钮的厚度不靠阴影，靠底部实心厚边（`--press-depth`）。
阴影都带向下偏移和柔和模糊，色调取咖啡墨，不发光。

### Shadow Vocabulary
- **纸上卡纸**（`0 1px 0 var(--rule), 0 26px 52px -32px rgb(42 31 26 / 0.28)`）：演示面板。
- **浮窗**（`0 14px 30px -18px rgb(126 82 54 / 0.22), 0 8px 20px -14px rgb(42 31 26 / 0.25)`）：演示里的翻译浮窗。
- **键帽**（`0 1px 0 rgb(42 31 26 / 0.06)` + 2px 咖啡底边）：键帽的厚度主要靠底边表现。

### Named Rules
**The Flat Paper Rule.** 区块和列表不加阴影，用细线分隔。

## Motion

动效是用来交代「发生了什么」的，不是装饰：快、短、只动一次。手法参考 recent.design 的克制（短时长、一条缓动、位移只动合成属性），外观仍是对照本自己的。

### Tokens
定义在 `apps/web/src/styles/app.css` 的 `:root`，三套主题共用；组件只引用令牌，不写死毫秒数与曲线。

| 令牌 | 值 | 用在哪 |
| --- | --- | --- |
| `--dur-fast` | 120ms | 颜色、底色、边框这类状态变化；按钮的抬起与下沉 |
| `--dur-base` | 180ms | 出现与消失、图标交叉淡化、缩放按压、箭头转向、菜单展开、场景切换 |
| `--dur-enter` | 520ms | 进场（每块）：首屏、下载后的「接下来」两步 |
| `--stagger` | 70ms | 进场时相邻两块的间隔；每块的序号由组件写在 `--enter-i` 上（`lib/motion.ts` 的 `enterIndex`） |
| `--stream-start` | `--stagger` × 3 + `--dur-enter` + 170ms（= 900ms） | 首屏译文开始流出的时刻，由进场令牌算出 |
| `--ease-out` | `cubic-bezier(0.2, 0, 0, 1)` | 默认缓动，所有状态过渡 |
| `--ease-enter` | `cubic-bezier(0.16, 1, 0.3, 1)` | 进场：起步快、收尾长 |

切换主题 / 语言的整页淡化用 `--dur-base`、`--ease-out`：`::view-transition-*` 伪元素挂在 `<html>` 下，继承得到 `:root` 上的令牌。

### 自发动效（加载时各演一次）
1. **首屏进场**：标题 → 导读 → 下载区 → 演示面板，依次间隔 70ms 浮上来。文字是淡入 + 上移 10px + 4px 模糊收清，面板只淡入 + 上移 14px。最晚 730ms 收完。
2. **译文逐字流出**：`--stream-start`（900ms）起，每字 45ms。这个时刻由进场令牌算出，改进场时长或间隔它会跟着变；只有进场的块数变了才要改它里面的倍数。

页眉、页脚、字符网格不参与进场：它们是版面的框，框先在，内容再到。标题整块进场，不拆成逐字或逐词，「逐字」留给译文。

### 访客触发的动效
- **下载按钮**：厚底抬起 / 下沉（见 Buttons）；悬停时下载箭头下探 2px。
- **「接下来」两步**：点了下载后标题先到，两步各隔 70ms 跟上（淡入 + 上移 6px）。这是一次小进场，用进场那组令牌（`--dur-enter`、`--stagger`、`--ease-enter`）。
- **语言菜单**：从触发按钮一侧展开（淡入 + 4px 位移 + 0.97 缩放，180ms），箭头转 180°；收起不做动画，立即消失。
- **切换主题 / 语言**：View Transitions 整页交叉淡化 180ms（`lib/transition.ts`）；不支持的浏览器直接切换。
- **演示切换**：新场景淡入 + 上移 4px，随后译文重新流出。
- **页眉 GitHub 图标**：悬停换色，按下缩到 0.92。

### Named Rules
**The Composite-Only Rule.** 动效分两类。**位移类**（进场、展开、按压、图标替换）只动 `opacity`、`transform`、`filter`，不动会引起重排的属性；厚底按钮的 `border-bottom-width` 是唯一例外，它被同步的位移抵消，外框不动。**颜色类**的状态变化（`color`、`background-color`、`border-color`）可以过渡，只重绘、不重排，用 `--dur-fast`。进场不占位、不改尺寸，首屏不产生布局跳动。
**The Once Rule.** 自发动效严格只有两处，都在加载时演一次：首屏按块进场，以及随后初次译文逐字流出（末尾光标闪 3 次即停）。主标题与页脚供应商列表均为静态排版，全站不存在任何无限循环动画。
**The 200ms Rule.** 悬停、按下、展开、切换这类状态反馈在 200ms 内完成（`--dur-fast` / `--dur-base`）；只有新内容进场（首屏、「接下来」两步）用 `--dur-enter`。
**The Hover-Is-Color Rule.** 悬停只换颜色（即上一条的颜色类过渡），位移留给按下。例外只有厚底下载按钮（抬起 1px）和它的箭头。
**The Instant Focus Rule.** 焦点框立即出现，不做过渡。
**The Reduced Motion Rule.** `prefers-reduced-motion: reduce` 时所有 animation 与 transition 关闭，位移、缩放、模糊一并去掉，整页淡化也跳过（CSS 与 JS 各守一道）；状态变化照常发生，只是瞬时完成。

## Shapes

小圆角，按「越大的东西圆角越大」递增：标签 4px、键帽 5px、控件 6px、浮窗 8px、卡片 10px、演示面板 12px、按钮 16px。
不用胶囊形。线条语言是全站的骨架：1px 细线分隔，2–3px 咖啡线标出书脊与装订处，虚线只用来表示截图框选。

## Components

### Buttons
**「节拍」厚底可按压**（多邻国式）。所有变体的几何只写一条共享规则，变体只声明颜色；新增变体请加进那条选择器列表，不要复制几何。

- **Shape:** 圆角 16px（`--radius-button`），高 3.5rem，左右 28px，字重 700，字距 0.025em；2px 边框，底边加厚到 4px。不转大写：九种语言里有四种是中日韩文字，德语名词的大小写也有含义。
- **Press tokens:** `--press-depth` 4px（厚边）、`--press-depth-active` 1px（按下后剩下的厚度）、`--press-lift-hover` -1px（悬停上抬）、`--press-lift-active` 3px（按下下沉）。只定义一次，与主题无关。
- **Solid（主行动）:** 深咖底、白字、更深一档的咖啡厚边（`--button-edge`）；悬停时底色变亮并上抬，按下时下沉、厚边收窄。全站只用于下载。
- **Ghost:** 没有厚边，用于页眉的语言与主题切换；悬停时铺淡咖底，按下时下沉 1px。
- **Pending:** 安装包还没发布时，按钮不变灰、不响应按压，靠里面的状态标签说明。
- **Reduced motion:** 所有按钮去掉位移、缩放和厚边收窄，保留颜色反馈。
- **Focus:** 2px 咖啡色描边，外扩 3px，立即出现、不做过渡。

### Download Panel
首页的下载区（`DownloadPanel`），桌面与手机同一套 DOM：实心下载按钮（带「预览版」状态标签）、触屏端附带「复制链接，在 Mac 上打开」次按钮（桌面隐藏，触屏显示，一键复制当前地址并就地确认）、一行卖点（免费开源、无账号、请求直连供应商、Key 仅存钥匙串，正文二级色）、系统要求（含 Apple 公证）。卖点里「开源」一词是文中链接（`inline-link`：沿用段落字色，咖啡色细下划线），指向源码仓库。下载区下面还有一行和系统要求同档的小字（`SupportLine`，`--ink-3`、0.8125rem）：可选的支持者许可，「支持一下」是按钮样式的 `inline-link`；付完款跳回 `?claim=` 时这一行就地换成领取状态，拿到密钥后显示等宽密钥 + 复制按钮（`btn-ghost`）+ 一句去设置粘贴。不做弹窗、不加页面。
点下载后，卖点在持久挂载的 `aria-live="polite"` 容器中就地换成「接下来」两步（拖进应用程序、选供应商填 Key）与退路链接（GitHub Releases），系统要求行继续保持可见（按钮的 `aria-describedby` 始终有效）。两种状态叠在同一格，另一种以隐形影子占高度（`download-ghost`，`aria-hidden` + `inert`），桌面上点下载时左栏不跳；触屏端隐藏影子。两处文中链接与页眉 GitHub 图标一样只在 `SOURCE_PUBLIC` 时出现，关闭时退成纯文字。
窄窗口里日文、英文的下载按钮放不下一行时允许折行，不被容器裁掉。

### Keycap
像真键盘：白页底、粗细线边框、2px 咖啡底边、5px 圆角，用系统字体写 ⌃ ⌥ ⌘。首页只用在演示选项卡里，是 22px 的小号（`keycap-xs`）；≤1023px 宽时选项卡不显示键位。
当前模式的键帽使用 `--accent` 边框与 `--accent-strong` 文字和底边，在浅色、深色与高对比三种主题下均满足高对比度。

### Tag
淡咖底、混了咖啡色的细边框、深咖字、4px 方角，12px 字。用来标「预览版」这类状态。不做胶囊，也不放在标题上方当眉题。

### Demo Panel（招牌组件）
首屏右侧的对照演示：白页内页、顶部 3px 内嵌咖啡书脊条（`::before` 由 `overflow: hidden` 按 12px 圆角干净裁切，避免圆角斜切挤角）、12px 圆角、纸上卡纸阴影。

- **书签式选项卡**在面板顶部一行排开，顺序是闪电替换、划词翻译、截图翻译、语音输入，默认第一项：首屏先演主卖点「写回」。每项两行：上面名称（允许自然折行与连字符断词），下面小键帽。当前项是白页、压住下边线和舞台连成一体，其余退到纸背色。标准 `tablist`：只有当前项可 Tab 进入，←/→ 循环、Home/End 到头尾，切换即选中。
- **舞台**：四个场景叠在同一格里，只显示当前一个，舞台高度始终等于最高的场景，切换时页面不跳。闪电替换是同一个输入框里原文划掉、译文写在下面，下附一行安全边界；语音输入下附本地转写说明。译文逐字流出，末尾跟一个咖啡色光标；再点一次当前项会重新流出；尊重 reduced-motion。
- **底部提示**随当前模式变化，告诉访客怎样在这个页面上亲手试。
- **响应式**：演示面板宽度 ≤30rem（含 640–1023px、手机以及 200% 字体缩放）时，选项卡切换为 2×2 网格，杜绝长语言标签截断；≤1023px 隐藏选项卡内键位；≤639px 宽时单栏、字号收一档，不按高度分档。手机（触屏）上演示排在下载区下面，照样可点。
- **光标**在译文结束后闪 3 下就停，不持续闪烁。

### Language Grid
首屏背景是由多种文字组成的字符网格，透明度 0.13（深色主题 0.1），只保留上下边缘，像对照本的页眉页脚。手机（触屏）上与桌面相同，正常显示底网但不启用指针聚光。
指针附近亮起一圈加深的咖啡色聚光，这是访客触发的效果，不算自发动效。聚光与底网共用同一条上下边缘遮罩（`--grid-band`），不会在标题、导读和下载区下面亮起。
格子按行排，每个字只由行号、列号决定：预渲染固定 16 列 8 行，挂载后按视口在行尾和底部增删格子，已有的格子不动，hydrate 不产生布局偏移。

### Navigation
左边是 logo 加小写字样「umuo」（桌面上 logo 带一层纸上投影，手机上不带），右边并排放语言、主题和 GitHub 标志图标（`GitHubIcon`，24px、44px 圆形点击区，`text-secondary`，悬停转 `text-primary`，`aria-label="GitHub"`，占原「免费与开源」的位置）；页眉高度固定 4rem。GitHub 链接只在仓库公开（`SOURCE_PUBLIC`）时出现，是站内主要的源码入口（下载区卖点里的「开源」与下载后的 Releases 退路是另两处文中链接）；首页下载旁不放说明句。

### Footer
页脚只展示一行静态的模型供应商列表（桌面单行平铺、窄屏自然折行居中），不做跑马灯滚动。语言菜单从页眉向下展开，切换语言或主题时整页短淡化（见 Motion）。

## Do's and Don'ts

### Do:
- **Do** 用语义变量（`--accent-strong`、`--button-fill`、`--select`…），保证浅色、深色、高对比三套主题都成立。
- **Do** 桌面上的下载按钮用厚底按压：底部实心厚边，悬停上抬 1px，按下下沉 3px、厚边收窄到 1px；手机上用同一个按钮。
- **Do** 用真实键位和真实前后对照来展示产品，不用示意插画。
- **Do** 用细线和装订线组织信息；标题在左、描述在右，像书的章首。
- **Do** 改动首页后在 1280×720（九语种）、640×720、390×844 与 200% 字体缩放下检查布局不截断、桌面端严格一屏不滚动，并抽查日文、韩文：韩文标题与导读用 `keep-all` 按词断行。
- **Do** 让自发动效保持只有两处（首屏进场与初次译文流出），各演一次并尊重 `prefers-reduced-motion`。
- **Do** 新增动效时只引用 `--dur-*` / `--ease-*` 令牌；位移类只动 `opacity` / `transform` / `filter`，颜色类状态变化可以过渡 `color` / `background-color` / `border-color`。

### Don't:
- **Don't** 在界面里用蓝色；`#0A84FF` / `#5FB2FF` 只属于 logo 图。
- **Don't** 加回深色光晕或渐变、胶囊形或眉题标签、标题里单独上色/轮播/渐变的词、无限滚动跑马灯、`A · B · C` 式的中间点分隔。
- **Don't** 做千篇一律的圆角卡片墙，也不要加没有信息量的 01 / 02 / 03 编号。
- **Don't** 引入外部字体服务，也不要在 Open Sans 之外再加一款展示字体。
- **Don't** 用胶囊形按钮或胶囊形标签；按钮圆角固定 16px。
- **Don't** 用模糊阴影或发光表现按钮的厚度，厚度只靠底部实心边。
- **Don't** 添加任何无限循环动画、滚动触发动画、视差、自定义光标、逐字标题进场或动画库。
