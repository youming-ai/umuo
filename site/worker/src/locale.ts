import type { Env } from './env'

/**
 * 官网的地址：`/` 按访客自动挑语言，`/en`、`/ja` 这类带语言的地址固定给那一种语言（可分享、可被收录）。
 *
 * 构建产物里每种语言有一份预渲染的 `/<locale>/index.html`。访问 `/` 时这里挑一份返回：
 * 先看访客在页面上手动选过的语言（cookie），再看浏览器语言，最后是简体中文。直接返回对应语言的 HTML，
 * 不会先闪一下别的语言。`/<locale>` 只给那一种语言、不写 cookie：别人分享来的链接不改访客自己的默认语言。
 *
 * 语言清单与默认语言与 apps/web/src/config.ts 的 LOCALES、DEFAULT_LOCALE 保持一致（locale.test.ts 会比对）。
 */
export const LOCALES = ['en', 'zh-cn', 'zh-tw', 'ja', 'ko', 'fr', 'de', 'es', 'vi'] as const
export type Locale = (typeof LOCALES)[number]
export const DEFAULT_LOCALE: Locale = 'zh-cn'

/** 与 apps/web/src/config.ts 的 PAGES 一致（locale.test.ts 会比对） */
export const PAGES = ['home', 'pricing', 'terms', 'privacy'] as const
export type Page = (typeof PAGES)[number]

/** 各语言写在 404 页 `<html lang>` 上的 BCP-47 标记，与 apps/web/src/config.ts 的 HTML_LANG 一致（locale.test.ts 会比对） */
export const HTML_LANG: Record<Locale, string> = {
  en: 'en',
  'zh-cn': 'zh-Hans',
  'zh-tw': 'zh-Hant',
  ja: 'ja',
  ko: 'ko',
  fr: 'fr',
  de: 'de',
  es: 'es',
  vi: 'vi',
}

/** 与 apps/web/src/lib/router.tsx 的 LOCALE_COOKIE 一致 */
export const LOCALE_COOKIE = 'umuo-lang'

function isLocale(value: string | undefined): value is Locale {
  return (LOCALES as readonly string[]).includes(value ?? '')
}

function cookieLocale(header: string | null): Locale | null {
  for (const part of (header ?? '').split(';')) {
    const [name, value] = part.trim().split('=')
    if (name === LOCALE_COOKIE && isLocale(value)) return value
  }
  return null
}

/** 浏览器语言标签 → 站点语言；繁体（台湾 / 香港 / 澳门 / Hant）归 zh-tw，其余中文归 zh-cn */
function tagLocale(tag: string): Locale | null {
  const lower = tag.toLowerCase()
  if (lower === 'zh' || lower.startsWith('zh-')) {
    return /^zh-(tw|hk|mo|hant)/.test(lower) ? 'zh-tw' : 'zh-cn'
  }
  const primary = lower.split('-')[0]
  return isLocale(primary) ? primary : null
}

/** 按 q 值从高到低取第一个能对上的语言 */
function acceptLocale(header: string | null): Locale | null {
  const ranked = (header ?? '')
    .split(',')
    .map((entry, index) => {
      const [tag = '', ...params] = entry.trim().split(';')
      const q = params.map((p) => p.trim()).find((p) => p.startsWith('q='))
      return { tag: tag.trim(), q: q ? Number(q.slice(2)) : 1, index }
    })
    .filter((item) => item.tag && item.tag !== '*' && item.q > 0)
    .sort((a, b) => b.q - a.q || a.index - b.index)
  for (const { tag } of ranked) {
    const locale = tagLocale(tag)
    if (locale) return locale
  }
  return null
}

export function pickLocale(request: Request): Locale {
  return (
    cookieLocale(request.headers.get('cookie')) ??
    acceptLocale(request.headers.get('accept-language')) ??
    DEFAULT_LOCALE
  )
}

/**
 * 取某种语言某一页的预渲染 HTML；绑定出错或文件缺失时返回 null。
 */
async function localePage(
  locale: Locale,
  page: Page,
  request: Request,
  env: Env,
): Promise<Response | null> {
  try {
    const headers = new Headers()
    for (const name of ['if-none-match', 'if-modified-since']) {
      const value = request.headers.get(name)
      if (value !== null) headers.set(name, value)
    }
    const asset = await env.ASSETS.fetch(
      new Request(new URL(`/${locale}/${page === 'home' ? '' : `${page}/`}`, request.url), {
        method: request.method,
        headers,
      }),
    )
    return asset.ok || asset.status === 304 ? asset : null
  } catch {
    return null
  }
}

function methodNotAllowed(): Response {
  return new Response(null, {
    status: 405,
    headers: { allow: 'GET, HEAD', 'cache-control': 'no-store' },
  })
}

function unavailable(request: Request): Response {
  return new Response(request.method === 'HEAD' ? null : 'Service temporarily unavailable', {
    status: 503,
    headers: { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store' },
  })
}

function pageResponse(request: Request, asset: Response, locale: Locale): Response {
  const response = new Response(request.method === 'HEAD' ? null : asset.body, asset)
  response.headers.set('cache-control', 'no-cache')
  response.headers.set('content-language', locale)
  return response
}

/** `/`、`/pricing` 这类：返回挑中语言的预渲染页面；那份取不到时退回简体中文，再不行才报错。只认 GET / HEAD */
export async function handlePage(page: Page, request: Request, env: Env): Promise<Response> {
  if (request.method !== 'GET' && request.method !== 'HEAD') return methodNotAllowed()
  let locale = pickLocale(request)
  let asset = await localePage(locale, page, request, env)
  if (!asset && locale !== DEFAULT_LOCALE) {
    locale = DEFAULT_LOCALE
    asset = await localePage(locale, page, request, env)
  }
  if (!asset) return unavailable(request)
  const response = pageResponse(request, asset, locale)
  // 同一个地址按访客返回不同语言：缓存必须按这两个请求头区分，且每次回源确认
  response.headers.set('vary', 'Cookie, Accept-Language')
  return response
}

/** `/<locale>`、`/<locale>/pricing` 这类固定语言的页面：地址本身就定了语言，不看 cookie 与浏览器语言，也不写 cookie */
export async function handleLocalePage(
  locale: Locale,
  page: Page,
  request: Request,
  env: Env,
): Promise<Response> {
  if (request.method !== 'GET' && request.method !== 'HEAD') return methodNotAllowed()
  const asset = await localePage(locale, page, request, env)
  return asset ? pageResponse(request, asset, locale) : unavailable(request)
}

/** 地址正好是 `/<页面>` 或 `/<locale>/<页面>` 时返回对应的语言（null = 自动挑）与页面，否则 null */
export function matchPage(pathname: string): { locale: Locale | null; page: Page } | null {
  const segments = pathname.slice(1).split('/')
  const locale = isLocale(segments[0]) ? segments[0] : null
  const rest = segments.slice(locale ? 1 : 0).join('/')
  if (rest === '')
    return pathname === '/' || (locale && pathname === `/${locale}`)
      ? { locale, page: 'home' }
      : null
  const page = PAGES.find((item) => item !== 'home' && item === rest)
  return page ? { locale, page } : null
}

/**
 * 页面的别名地址，每种语言每页只留一个地址：`/index.html` 301 回 `/`，`/pricing/` 回 `/pricing`，
 * `/en/pricing/` 回 `/en/pricing`；`/en/`、`/en/<认不出的>` 回 `/en`。查询参数（如 utm）原样保留，不写 cookie。
 */
export function localeRedirect(pathname: string, url: string): Response | null {
  const target = new URL(url)
  target.hash = ''
  const trimmed = pathname.replace(/\/(index\.html)?$/, '') || '/'
  const [segment] = pathname.split('/').filter(Boolean)
  if (trimmed !== pathname && matchPage(trimmed)) {
    target.pathname = trimmed
  } else if (isLocale(segment)) {
    target.pathname = `/${segment}`
  } else {
    return null
  }
  return new Response(null, {
    status: 301,
    headers: { location: target.toString(), 'cache-control': 'no-store' },
  })
}
