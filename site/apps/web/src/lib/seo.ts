import { HTML_LANG, LOCALES, type Page, pagePath, SITE_URL } from '../config'
import { getContent } from '../content'
import type { Locale } from '../content/types'

/**
 * 每种语言的 head：title / description / canonical / OG / Twitter Card，只在这里定义一次。
 * 构建时 vite.config.ts 的 locale-html 插件把它写进各语言的预渲染 HTML；
 * 运行时切换语言后由 applySeo 就地更新。每种语言的规范地址是 `/<locale>`；`/` 按访客挑语言，
 * 作为 hreflang 的 x-default。
 */
export function headTags(locale: Locale, page: Page = 'home') {
  const { seo: site, pages } = getContent(locale)
  const seo =
    page === 'home'
      ? site
      : { ...site, title: `${pages[page].title} — umuo`, description: pages[page].description }
  const path = pagePath(page)
  const url = `${SITE_URL}/${locale}${path}`
  return {
    title: seo.title,
    canonical: url,
    /** hreflang 备选地址：各语言一个，再加 x-default 指向自动挑语言的 `/` */
    alternates: [
      ...LOCALES.map((code): [string, string] => [
        HTML_LANG[code] ?? code,
        `${SITE_URL}/${code}${path}`,
      ]),
      ['x-default', `${SITE_URL}${path || '/'}`],
    ] as Array<[hreflang: string, href: string]>,
    meta: [
      ['name', 'description', seo.description],
      ['property', 'og:type', 'website'],
      ['property', 'og:site_name', 'umuo'],
      ['property', 'og:title', seo.title],
      ['property', 'og:description', seo.description],
      ['property', 'og:url', url],
      ['property', 'og:locale', seo.ogLocale],
      // 没有 og:image，不能声明大图卡片（见 config.ts 的说明）
      ['name', 'twitter:card', 'summary'],
      ['name', 'twitter:title', seo.title],
      ['name', 'twitter:description', seo.description],
    ] as Array<[attr: 'name' | 'property', key: string, content: string]>,
  }
}

function upsertMeta(attr: 'name' | 'property', key: string, content: string) {
  let el = document.head.querySelector<HTMLMetaElement>(`meta[${attr}="${key}"]`)
  if (!el) {
    el = document.createElement('meta')
    el.setAttribute(attr, key)
    document.head.append(el)
  }
  el.setAttribute('content', content)
}

function upsertLink(rel: string, href: string) {
  let el = document.head.querySelector<HTMLLinkElement>(`link[rel="${rel}"]`)
  if (!el) {
    el = document.createElement('link')
    el.rel = rel
    document.head.append(el)
  }
  el.href = href
}

/** 运行时的 head 管理：切换语言后更新 `<html lang>` 与 headTags 里的全部标签 */
export function applySeo(locale: Locale, page: Page) {
  const head = headTags(locale, page)
  document.documentElement.lang = HTML_LANG[locale] ?? locale
  document.title = head.title
  upsertLink('canonical', head.canonical)
  for (const [attr, key, content] of head.meta) upsertMeta(attr, key, content)
}
