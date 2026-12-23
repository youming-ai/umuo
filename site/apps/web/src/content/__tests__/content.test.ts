import { describe, expect, it } from 'vitest'

import { HTML_LANG, LOCALES } from '../../config'
import { getContent } from '../index'

/**
 * 官网内容的回归保护。
 *
 * 类型系统只能保证「四种语言结构一致」，保证不了「都写了」——空字符串与漏翻
 * （把中文原样复制到 ja）在类型上完全合法。这两类问题恰恰最容易发生：
 * 加一段新文案时只填了一种语言，构建照样通过，页面上却是一块空白。
 */

function collectStrings(value: unknown, path: string, out: Array<[string, string]>): void {
  if (typeof value === 'string') {
    out.push([path, value])
    return
  }
  if (Array.isArray(value)) {
    value.forEach((item, index) => {
      collectStrings(item, `${path}[${index}]`, out)
    })
    return
  }
  if (value && typeof value === 'object') {
    for (const [key, nested] of Object.entries(value)) {
      collectStrings(nested, `${path}.${key}`, out)
    }
  }
}

/**
 * 显示宽度（半角为单位）。
 *
 * 标题与元描述的长度限制本质上是**像素**限制，而 CJK 字符的宽度约等于两个半角字符。
 * 按 `String.length` 度量会把「32 个汉字」误判成和「32 个字母」一样长，
 * 于是对中日文给出错误结论——这个测试的第一版就犯了这个错。
 */
function displayWidth(text: string): number {
  let width = 0
  for (const char of text) {
    const code = char.codePointAt(0) ?? 0
    const wide =
      (code >= 0x1100 && code <= 0x115f) ||
      (code >= 0x2e80 && code <= 0xa4cf) ||
      (code >= 0xac00 && code <= 0xd7a3) ||
      (code >= 0xf900 && code <= 0xfaff) ||
      (code >= 0xfe30 && code <= 0xfe6f) ||
      (code >= 0xff00 && code <= 0xff60) ||
      (code >= 0xffe0 && code <= 0xffe6)
    width += wide ? 2 : 1
  }
  return width
}

describe('官网内容完整性', () => {
  it('每种语言都没有空白文案', () => {
    for (const locale of LOCALES) {
      const strings: Array<[string, string]> = []
      collectStrings(getContent(locale), locale, strings)

      expect(strings.length, `${locale} 的内容为空`).toBeGreaterThan(30)

      const empty = strings.filter(([, value]) => value.trim().length === 0).map(([path]) => path)
      expect(empty, `${locale} 里存在空文案`).toEqual([])
    }
  })

  it('没有漏翻：每条文案都比对，而不只是标题', () => {
    // 漏翻的典型形态：新加一段时把中文原样复制进其他语言，构建与类型检查都照样通过。
    // 繁简之间很多句子本来就同形（「包含」「不包含」这类短词），所以只查：日文与任一中文版一字不差、英文与韩文里出现汉字。
    const han = /[\u3400-\u9fff]/
    const leaves = (locale: (typeof LOCALES)[number]) => {
      const strings: Array<[string, string]> = []
      collectStrings(getContent(locale), '', strings)
      return strings
    }
    const chinese = new Set(
      [...leaves('zh-cn'), ...leaves('zh-tw')].map(([path, value]) => `${path}\u0000${value}`),
    )
    const copied = leaves('ja')
      .filter(
        ([path, value]) =>
          // 至少 4 个汉字才算「句子」：「$2.99 / 月」这种日中同形的短串不算漏翻
          (value.match(/[\u3400-\u9fff]/g)?.length ?? 0) >= 4 &&
          chinese.has(`${path}\u0000${value}`),
      )
      .map(([path]) => path)
    expect(copied, 'ja 里有与中文版一模一样的句子').toEqual([])
    for (const locale of ['en', 'ko', 'fr', 'de', 'es', 'vi'] as const) {
      // 首屏演示的原文 / 译文本来就是中日文的例句，不算漏翻
      const withHan = leaves(locale)
        .filter(([path, value]) => han.test(value) && !path.startsWith('.hero.demo.modes'))
        .map(([path]) => path)
      expect(withHan, `${locale} 里出现了汉字`).toEqual([])
    }
  })

  it('SEO 标题与描述都落在合理宽度内', () => {
    for (const locale of LOCALES) {
      const { title, description, ogLocale } = getContent(locale).seo

      // 标题会被搜索结果**肉眼截断**，所以用较紧的上限（约 600px）。
      expect(displayWidth(title), `${locale}: title 过宽会被截断（${title}）`).toBeLessThanOrEqual(
        60,
      )
      expect(title.toLowerCase(), `${locale}: 标题里应出现品牌名`).toContain('umuo')

      // 描述被截断的后果轻得多（搜索引擎经常自己重写），只拦明显失控的长度。
      expect(displayWidth(description), `${locale}: description 过宽`).toBeLessThanOrEqual(320)
      expect(displayWidth(description), `${locale}: description 过短`).toBeGreaterThan(40)

      expect(ogLocale, `${locale}: OG locale 格式不对`).toMatch(/^[a-z]{2}_[A-Z]{2}$/)
    }

    const ogLocales = LOCALES.map((locale) => getContent(locale).seo.ogLocale)
    expect(new Set(ogLocales).size).toBe(LOCALES.length)
  })

  it('每种语言都有 <html lang> 映射，且用 BCP-47 的 Hans/Hant 区分简繁', () => {
    for (const locale of LOCALES) {
      expect(HTML_LANG[locale], `${locale} 缺 html lang 映射`).toBeTruthy()
    }
    expect(HTML_LANG['zh-cn']).toBe('zh-Hans')
    expect(HTML_LANG['zh-tw']).toBe('zh-Hant')
  })

  it('除了可选的支持者许可，各语言都没有收费、许可证激活与试用的表述', () => {
    // umuo 免费开源、功能不锁：买断、设备数、试用、退款、支付处理方都不能出现在文案里。
    // 例外是 hero.support（可选的 US$9 支持者许可，不锁功能，不许提试用与设备数）与定价、条款两页。
    // GPL-3.0「许可证」本身要保留，所以词表只列收费时代特有的说法。
    const stale = [
      'US$',
      'Waffo',
      '买断',
      '一次性购买',
      '3 台',
      '退款',
      '一次性購買',
      '許可證',
      '買い切り',
      '返金',
      'ライセンスキー',
      '1회 구매',
      '환불',
      '라이선스 키',
      'refund',
      'one-time purchase',
      'license key',
      'free trial',
      '/activate',
    ]
    for (const locale of LOCALES) {
      const strings: Array<[string, string]> = []
      collectStrings(getContent(locale), locale, strings)
      const hits = strings
        .filter(
          ([path]) =>
            !path.startsWith(`${locale}.hero.support.`) && !path.startsWith(`${locale}.pages.`),
        )
        .filter(([, value]) =>
          stale.some((word) => value.toLowerCase().includes(word.toLowerCase())),
        )
        .map(([path, value]) => `${path}: ${value.slice(0, 40)}`)
      expect(hits, `${locale} 还有收费时代的文案`).toEqual([])
      const support = strings.filter(([path]) => path.startsWith(`${locale}.hero.support.`))
      const supportHits = support.filter(([, value]) =>
        ['3 台', 'free trial', 'refund', '退款', '試用', '试用'].some((word) =>
          value.toLowerCase().includes(word),
        ),
      )
      expect(supportHits, `${locale} 支持者文案不该提试用、退款或设备数`).toEqual([])
    }
  })

  it('定价、条款与隐私政策页：价格、付款方、退款期限与联系邮箱各语言都写了', () => {
    for (const locale of LOCALES) {
      const { pricing, terms, privacy } = getContent(locale).pages
      expect(pricing.free.amount, locale).toBe('US$0')
      expect(pricing.supporter.amount, locale).toBe('US$9')
      expect(pricing.note, locale).toMatch(/Waffo[\s\S]*14/)
      const body = terms.sections.map((section) => section.body).join('\n')
      for (const fact of ['US$9', 'Waffo', '14', 'GPL-3.0', 'hello@umuo.app'])
        expect(body, `${locale} 条款缺 ${fact}`).toContain(fact)
      expect(displayWidth(pricing.description), locale).toBeLessThanOrEqual(320)
      expect(displayWidth(terms.description), locale).toBeLessThanOrEqual(320)
      const policy = privacy.sections.map((section) => section.body).join('\n')
      for (const fact of [
        'umuo-lang',
        'Cloudflare',
        'Waffo',
        'GitHub',
        'Hugging Face',
        '90',
        '7',
        'hello@umuo.app',
      ])
        expect(policy, `${locale} 隐私政策缺 ${fact}`).toContain(fact)
      expect(privacy.sections, locale).toHaveLength(7)
      expect(displayWidth(privacy.description), locale).toBeLessThanOrEqual(320)
    }
  })

  it('全部文案里没有未替换的模板占位符', () => {
    for (const locale of LOCALES) {
      const strings: Array<[string, string]> = []
      collectStrings(getContent(locale), locale, strings)
      // offer 与 fallback 用 [ ] 标链接文字，不是占位符
      const linkFields = /\.(offer|afterDownload\.fallback)$/
      const left = strings
        .filter(([path, value]) => !linkFields.test(path) && /\[[^\]]*\]/.test(value))
        .map(([path]) => path)
      expect(left, `${locale} 还有占位符`).toEqual([])
    }
  })

  it('只提供 macOS 下载：客户端只做 macOS，不承诺其他平台', () => {
    for (const locale of LOCALES) {
      const { platform } = getContent(locale).hero
      expect(platform.actionLabel, locale).toContain('macOS')
      expect(platform.requirement, locale).toContain('macOS')
      expect(platform.offer, locale).toMatch(/API/)
      // [ ] 标出链接文字，各有且只有一处
      expect(platform.offer.match(/\[[^\]]+\]/g), locale).toHaveLength(1)
      expect(
        platform.afterDownload.fallback.match(/\[[^\]]*GitHub Releases[^\]]*\]/g),
        locale,
      ).toHaveLength(1)
    }
  })

  it('各语言的语音演示显示默认快捷键，但不显示下载大小', () => {
    for (const locale of LOCALES) {
      const voice = getContent(locale).hero.demo.modes.find((mode) => mode.id === 'speak')
      // 默认语音输入是按住 Fn，松开即翻译写入：一枚键帽；同语言整理已删除，不再提右 ⌘
      expect(voice?.keys, locale).toEqual(['Fn'])
      expect(voice?.hint, locale).toContain('Fn')
      expect(voice?.hint, locale).not.toContain('⌘')
      expect(voice?.note, locale).toBeTruthy()
      const strings: Array<[string, string]> = []
      collectStrings(getContent(locale), locale, strings)
      for (const [path, value] of strings) {
        expect(value, path).not.toMatch(/\d\s*(?:[KMGT]i?B|[KMGT]o)\b/i)
      }
      expect(getContent(locale).seo.description, locale).not.toMatch(/⌃⌃|⌥⌥|⌥⌘O/)
      expect(getContent(locale).seo.description, locale).not.toMatch(
        /experimental|实验|實驗|試験|실험/i,
      )
    }
  })
})
