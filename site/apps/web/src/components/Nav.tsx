import { SOURCE_PUBLIC, SOURCE_URL } from '../config'
import type { Locale, NavContent, SiteContent } from '../content/types'
import { readPage, usePageHref } from '../lib/router'
import type { Theme } from '../lib/theme'
import { GitHubIcon, LogoMark } from './icons'
import { LanguageMenu } from './LanguageSwitcher'
import { ThemeToggle } from './ThemeToggle'

/** 页眉左侧返回首页，右侧是定价、条款、隐私政策（窄屏排到第二行）、语言、主题和源码入口。 */
export function Nav({
  labels,
  pages,
  locale,
  theme,
  onToggleTheme,
}: {
  labels: NavContent
  /** 各页标题兼作链接文字 */
  pages: SiteContent['pages']
  locale: Locale
  theme: Theme
  onToggleTheme: () => void
}) {
  const homeHref = usePageHref(locale, 'home')
  const links = [
    { page: 'pricing', href: usePageHref(locale, 'pricing') },
    { page: 'terms', href: usePageHref(locale, 'terms') },
    { page: 'privacy', href: usePageHref(locale, 'privacy') },
  ] as const
  const current = readPage()

  return (
    <header className="site-nav absolute z-40">
      <div className="container-page flex items-center">
        <a
          href={homeHref}
          className="nav-brand flex items-center gap-2 text-lg font-semibold tracking-tight text-text-primary !no-underline"
        >
          <LogoMark className="h-8 w-8" />
          <span>umuo</span>
        </a>
        <div className="nav-links">
          {links.map(({ page, href }) => (
            <a
              key={page}
              href={href}
              className="nav-link"
              aria-current={current === page ? 'page' : undefined}
            >
              {pages[page].title}
            </a>
          ))}
        </div>
        <div className="nav-tools">
          <LanguageMenu locale={locale} label={labels.languageLabel} />
          <ThemeToggle theme={theme} onToggleTheme={onToggleTheme} labels={labels} />
          {SOURCE_PUBLIC ? (
            <a
              href={SOURCE_URL}
              aria-label="GitHub"
              title="GitHub"
              className="nav-control nav-icon-link text-text-secondary hover:text-text-primary"
            >
              <GitHubIcon />
            </a>
          ) : null}
        </div>
      </div>
    </header>
  )
}
