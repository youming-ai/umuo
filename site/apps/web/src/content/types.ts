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
  /** 下载按钮正下方的一句：免费开源、自带 Key、无账号——访客决定下载前就该知道。`[ ]` 里的词链到源码仓库 */
  offer: string
  /** 系统要求，显示在 offer 下方 */
  requirement: string
  actionLabel: string
  /** 下载按钮里的状态标签，例如「预览版」 */
  statusLabel: string
  /** 按钮下方的补充说明：未公证的预览版首次打开怎么放行 */
  note: string
  /** 点了下载之后就地出现的收尾：下载后接下来要做的几步 */
  afterDownload: {
    title: string
    steps: string[]
    /** 三步下面的退路：下载没开始时去 GitHub Releases，`[ ]` 里的词是链接 */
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
  /** 结果下方的一行补充，例如闪电替换的安全边界 */
  note?: string
  /** 演示底部的提示：怎样在这个页面上亲手试（触屏设备上隐藏） */
  hint: string
  /** 原文 / 草稿 / 口述 */
  before: string
  beforeLang: string
  /** 译文 / 替换结果 / 整理后的文字 */
  after: string
  afterLang: string
}

export interface HeroContent {
  shortcutBadge: string
  title: {
    before?: string
    words: readonly [string, string, string]
    after?: string
    label: string
  }
  subtitle: string
  providers: string
  pauseMotion: string
  resumeMotion: string
  demo: {
    label: string
    /** 第一项是默认展示的模式 */
    modes: DemoMode[]
  }
  platform: PlatformCard
}

export interface SiteContent {
  seo: SeoContent
  nav: NavContent
  hero: HeroContent
}
