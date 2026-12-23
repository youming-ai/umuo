import { SOURCE_PUBLIC, SOURCE_URL } from '../config'
import type { Locale, NavContent } from '../content/types'
import { readPage, usePageHref } from '../lib/router'
import type { Theme } from '../lib/theme'
import { GitHubIcon, LogoMark } from './icons'
import { LanguageMenu } from './LanguageSwitcher'
import { ThemeToggle } from './ThemeToggle'

/** 页眉左侧返回首页，右侧是定价、语言、主题和源码入口。 */
export function Nav({
  labels,
  pricing,
  locale,
  theme,
  onToggleTheme,
}: {
  labels: NavContent
  /** 定价页的标题，兼作链接文字 */
  pricing: string
  locale: Locale
  theme: Theme
  onToggleTheme: () => void
}) {
  const homeHref = usePageHref(locale, 'home')
  const pricingHref = usePageHref(locale, 'pricing')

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
        <div className="-me-2.5 ms-auto flex items-center gap-0.5 sm:gap-1">
          <a
            href={pricingHref}
            className="nav-link"
            aria-current={readPage() === 'pricing' ? 'page' : undefined}
          >
            {pricing}
          </a>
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
