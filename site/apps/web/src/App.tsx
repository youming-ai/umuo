import { useEffect } from 'react'
import { Footer } from './components/Footer'
import { Hero } from './components/Hero'
import { LanguageGrid } from './components/LanguageGrid'
import { LegalPage } from './components/LegalPage'
import { Nav } from './components/Nav'
import { PricingPage } from './components/PricingPage'
import { getContent } from './content'
import { readPage, useLocale } from './lib/router'
import { applySeo } from './lib/seo'
import { useTheme } from './lib/theme'

/** 首页一屏，另有定价、条款与隐私政策三页；页眉与页脚共用，字符网格只垫在首页。 */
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
        pricing={content.pages.pricing.title}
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
      <Footer content={content} locale={locale} providers={page === 'home'} />
    </div>
  )
}
