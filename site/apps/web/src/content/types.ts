/**
 * 官网内容模型。
 *
 * 全站文案只有一个来源：每种语言一份 `SiteContent` 数据（`./<locale>.ts`），
 * 组件只负责摆放，不写死任何句子。新增语言 = 新增一个数据文件，
 * 类型不完整时 `tsc --noEmit` 会直接报错。
 */

export type Locale = 'zh-cn' | 'zh-tw' | 'en' | 'ja' | 'ko' | 'fr' | 'de' | 'es' | 'vi'

/** 首屏演示的四种模式：划词 / 闪电替换 / 截图 / 语音 */
export type DemoModeId = 'read' | 'write' | 'ocr' | 'speak'

export interface SeoContent {
  /** <title> 与 og:title，含 SEO 关键词 */
  title: string
  /** meta description 与 og:description */
  description: string
  /** <html lang> 之外给 OG 用的语言标记，如 zh_CN */
  ogLocale: string
}

export interface NavContent {
  skipToContent: string
  languageLabel: string
  themeLabel: string
  themeToLight: string
  themeToDark: string
}

/** 首屏下载区：umuo 只做 macOS，只有这一个平台 */
export interface PlatformCard {
  /** 下载按钮正下方的一句：免费开源、自带 Key。`[ ]` 里的词链到源码仓库 */
  offer: string
  /** 系统要求，显示在下载区并在点击下载后保持可见 */
  requirement: string
  actionLabel: string
  /** 下载按钮里的状态标签，例如「预览版」 */
  statusLabel: string
  /** 手机（触屏）上的次要操作：复制页面链接，方便在 Mac 上打开下载 */
  copyLinkLabel: string
  /** 复制链接后的就地确认提示 */
  copyLinkCopied: string
  /** 点了下载之后就地出现的收尾：下载后接下来要做的几步 */
  afterDownload: {
    title: string
    steps: string[]
    /** 步骤下面的退路：下载没开始时去 GitHub Releases，`[ ]` 里的词是链接 */
    fallback: string
  }
}

/** 首屏演示的一种模式：上一行经快捷键变成下一行 */
export interface DemoMode {
  id: DemoModeId
  /** 切换按钮上的功能名 */
  name: string
  /** 触发键位，键帽逐个渲染 */
  keys: string[]
  /** 原文 / 草稿 / 口述 */
  before: string
  beforeLang: string
  /** 译文 / 替换结果 */
  after: string
  afterLang: string
}

/**
 * 可选的支持者许可（US$9 一次性）：功能不锁，买了只在客户端设置里显示「支持者」。
 * 付完款 Waffo 跳回首页 `?claim=…`，就地轮询领取密钥（见 components/SupportLine.tsx）。
 */
export interface SupportContent {
  /** 正在打开收银台 */
  opening: string
  /** 收银台暂未开放（Worker 回 503） */
  unavailable: string
  /** 打开收银台失败 */
  error: string
  /** 付款结果还在路上 */
  pending: string
  /** 密钥到了，密钥上方的一句致谢 */
  ready: string
  /** 密钥下方：去客户端哪里粘贴 */
  howTo: string
  keyLabel: string
  copy: string
  copied: string
  /** 领取码失效、等太久或网络出错 */
  failed: string
}

export interface HeroContent {
  /** 完整标题：读屏读这一句，减少动态效果时也显示这一句 */
  title: string
  /** 标题的动态写法：`words` 在原位轮流出现，最后停在第一个 */
  titleCycle: { before?: string; words: [string, string, string]; after?: string }
  /** 标题暂停按钮的可读名称（切换按钮，按下即暂停） */
  pauseTitle: string
  subtitle: string
  providers: string
  /** 供应商滚动的暂停按钮（切换按钮，按下即暂停） */
  pauseProviders: string
  support: SupportContent
  demo: {
    label: string
    /** 第一项是默认展示的模式 */
    modes: DemoMode[]
  }
  platform: PlatformCard
}

/** 定价页的一栏 */
export interface PricePlan {
  name: string
  amount: string
  cadence: string
  items: string[]
}

/** `/pricing`：免费的 umuo 与可选的支持者许可 */
export interface PricingContent {
  title: string
  description: string
  free: PricePlan
  supporter: PricePlan
  buy: string
  /** 购买按钮下方：付款方、税费与退款 */
  note: string
}

/** `/terms` 服务条款与 `/privacy` 隐私政策：标题、日期与若干小节 */
export interface LegalContent {
  title: string
  description: string
  updated: string
  sections: Array<{ heading: string; body: string }>
}

export interface SiteContent {
  seo: SeoContent
  nav: NavContent
  hero: HeroContent
  pages: { pricing: PricingContent; terms: LegalContent; privacy: LegalContent }
}
