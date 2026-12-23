import { type MouseEvent, type ReactNode, useEffect, useState, useSyncExternalStore } from 'react'
import { DEFAULT_LOCALE, HTML_LANG, LOCALES, PAGES, type Page, pagePath } from '../config'
import type { Locale } from '../content/types'
import { withViewTransition } from './transition'

/**
 * 极简「路由」：页面有首页、`/pricing`、`/terms` 与 `/privacy`，每页都有自动挑语言的地址（`/`、`/pricing`）
 * 和固定语言的地址（`/<locale>`、`/<locale>/pricing`）。页面之间是普通链接，整页加载；页内只会切换语言。当前语言写在 `<html data-locale>` 上——预渲染时写好，Worker 挑对应的那份；
 * 切换语言时写 cookie 并就地换内容（在 `/<locale>` 上同时把地址换成新语言），下次访问 `/` 就直接给这种语言。
 */

function isLocale(value: string | undefined): value is Locale {
  return (LOCALES as readonly string[]).includes(value ?? '')
}

/** 从 pathname 里取语言前缀；没有已知前缀时返回 null */
export function localeFromPath(pathname: string): Locale | null {
  const segment = pathname.split('/').filter(Boolean)[0]
  return isLocale(segment) ? segment : null
}

/** 从 pathname 里取页面；认不出的都当首页 */
export function pageFromPath(pathname: string): Page {
  const segments = pathname.split('/').filter(Boolean)
  const segment = isLocale(segments[0]) ? segments[1] : segments[0]
  return PAGES.find((page) => page === segment) ?? 'home'
}

/** Worker 读这个 cookie 决定 `/` 返回哪种语言（见 worker/src/locale.ts） */
export const LOCALE_COOKIE = 'umuo-lang'

/** 页面当前的语言：预渲染 / Worker 写在 <html data-locale> 上 */
function documentLocale(): Locale | null {
  const value = document.documentElement.dataset.locale
  return isLocale(value) ? value : null
}

/** 就地切换语言：记进 cookie（一年），更新 <html data-locale>；在 `/<locale>` 上把地址换成新语言，在 `/` 上不变 */
export function switchLocale(locale: Locale) {
  document.cookie = `${LOCALE_COOKIE}=${locale}; path=/; max-age=31536000; samesite=lax`
  document.documentElement.dataset.locale = locale
  if (localeFromPath(window.location.pathname)) {
    window.history.replaceState(
      null,
      '',
      `/${locale}${pagePath(readPage())}${window.location.search}${window.location.hash}`,
    )
  }
  window.dispatchEvent(new Event('umuo:locale'))
}

/**
 * 构建期预渲染时由 `src/entry-server.tsx` 注入的语言。
 *
 * 之所以用模块级变量而不是 props：`App` 内部通过 [`useLocale`] 取语言，
 * 而服务端没有 `<html data-locale>` 可读。把语言从入口灌进来，能让客户端与服务端
 * 共用同一套组件，不需要为 SSR 复制一份 App。
 */
let ssrLocale: Locale | null = null
let ssrPage: Page = 'home'

export function setInitialRouteForSsr(locale: Locale, page: Page): void {
  ssrLocale = locale
  ssrPage = page
}

/** 当前页面。页面之间整页加载，不会在同一份文档里变 */
export function readPage(): Page {
  return typeof window === 'undefined' ? ssrPage : pageFromPath(window.location.pathname)
}

function readLocale(): Locale {
  // 服务端渲染（构建期预渲染）没有 window：语言由 entry-server 提前注入。
  // 没有这个分支的话，预渲染会直接抛 ReferenceError，而不是降级。
  if (typeof window === 'undefined') return ssrLocale ?? DEFAULT_LOCALE
  return documentLocale() ?? DEFAULT_LOCALE
}

/** 当前语言；切换语言后跟着更新 */
export function useLocale(): Locale {
  const [locale, setLocale] = useState(readLocale)

  useEffect(() => {
    const update = () => setLocale(readLocale())
    window.addEventListener('umuo:locale', update)
    return () => window.removeEventListener('umuo:locale', update)
  }, [])

  return locale
}

function subscribeFixedLocale(onStoreChange: () => void) {
  window.addEventListener('umuo:locale', onStoreChange)
  window.addEventListener('popstate', onStoreChange)
  return () => {
    window.removeEventListener('umuo:locale', onStoreChange)
    window.removeEventListener('popstate', onStoreChange)
  }
}

function getFixedLocaleSnapshot(): boolean {
  return localeFromPath(window.location.pathname) !== null
}

function getFixedLocaleServerSnapshot(): boolean {
  return false
}

/**
 * 站内页面链接：在固定语言地址下带 `/${locale}` 前缀，否则不带。
 * 同一份预渲染 HTML 同时服务两种地址，因此 SSR 与首次 hydration 阶段固定返回不带前缀的，
 * 挂载后再同步真实地址，避免 hydration 不一致。
 */
export function usePageHref(locale: Locale, page: Page): string {
  const fixed = useSyncExternalStore(
    subscribeFixedLocale,
    getFixedLocaleSnapshot,
    getFixedLocaleServerSnapshot,
  )
  return `${fixed ? `/${locale}` : ''}${pagePath(page)}` || '/'
}

interface LocaleLinkProps {
  locale: Locale
  children: ReactNode
  className?: string
  current?: boolean
  onNavigate?: () => void
}

/**
 * 语言切换链接。点击时就地切换（停在原位）；`href` 指向 `/<locale>`，中键新开、禁用 JS 时直接打开那种语言。
 */
export function LocaleLink({ locale, children, className, current, onNavigate }: LocaleLinkProps) {
  const handleClick = (event: MouseEvent<HTMLAnchorElement>) => {
    if (event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey)
      return
    event.preventDefault()
    // 换文案与收起菜单放进同一次过渡：各语言的行长不同，整页短淡化比硬切稳
    withViewTransition(() => {
      switchLocale(locale)
      onNavigate?.()
    })
  }

  return (
    <a
      href={`/${locale}${pagePath(readPage())}`}
      lang={HTML_LANG[locale] ?? locale}
      className={className}
      aria-current={current ? 'true' : undefined}
      onMouseDown={(event) => {
        if (event.button === 0) event.preventDefault()
      }}
      onClick={handleClick}
    >
      {children}
    </a>
  )
}
