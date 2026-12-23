import { useEffect } from 'react'
import { Hero } from './components/Hero'
import { LanguageGrid } from './components/LanguageGrid'
import { LegalPage } from './components/LegalPage'
import { Nav } from './components/Nav'
import { PricingPage } from './components/PricingPage'
import { ProviderCarousel } from './components/ProviderCarousel'
import { getContent } from './content'
import { readPage, useLocale } from './lib/router'
import { applySeo } from './lib/seo'
import { useTheme } from './lib/theme'

/** 首页一屏，另有定价、条款与隐私政策三页；页眉共用，字符网格与底部的供应商滚动只在首页，没有页脚。 */
export function App() {
  const locale = useLocale()
  const page = readPage()
  const { theme, toggleTheme } = useTheme()
  const content = getContent(locale)

  useEffect(() => {
    applySeo(locale, page)
  }, [locale, page])

  return (
    <div id="top" className="landing bg-background text-text-primary">
      {page === 'home' ? <LanguageGrid /> : null}
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:absolute focus:top-3 focus:left-3 focus:z-50 focus:bg-surface focus:px-4 focus:py-2 focus:text-sm focus:text-text-primary"
      >
        {content.nav.skipToContent}
      </a>
      <Nav
        labels={content.nav}
        pages={content.pages}
        locale={locale}
        theme={theme}
        onToggleTheme={toggleTheme}
      />
      <main id="main">
        {page === 'pricing' ? (
          <PricingPage content={content} locale={locale} />
        ) : page === 'terms' || page === 'privacy' ? (
          <LegalPage content={content.pages[page]} />
        ) : (
          <Hero content={content} locale={locale} />
        )}
      </main>
      {page === 'home' ? <ProviderCarousel label={content.hero.providers} /> : null}
    </div>
  )
}
