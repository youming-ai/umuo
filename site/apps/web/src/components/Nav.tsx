import { SOURCE_PUBLIC, SOURCE_URL } from '../config'
import type { Locale, NavContent } from '../content/types'
import { usePageHref } from '../lib/router'
import type { Theme } from '../lib/theme'
import { GitHubIcon, LogoMark } from './icons'
import { LanguageMenu } from './LanguageSwitcher'
import { ThemeToggle } from './ThemeToggle'

/** 页眉左侧返回首页，右侧集中放语言、主题和源码入口。 */
export function Nav({
  labels,
  locale,
  theme,
  onToggleTheme,
}: {
  labels: NavContent
  locale: Locale
  theme: Theme
  onToggleTheme: () => void
}) {
  const homeHref = usePageHref(locale, 'home')

  return (
    <header className="site-nav absolute z-40">
      <div className="container-page flex items-center">
        <a
          href={homeHref}
          className="nav-brand flex items-center gap-2.5 text-xl font-semibold tracking-tight text-text-primary !no-underline"
        >
          <LogoMark className="h-10 w-10" />
          <span>umuo</span>
        </a>
        <div className="-me-2.5 ms-auto flex items-center gap-1 sm:gap-2">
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
