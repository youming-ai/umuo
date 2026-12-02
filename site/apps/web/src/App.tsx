import { useEffect, useState } from 'react'
import { Footer } from './components/Footer'
import { Hero } from './components/Hero'
import { LanguageGrid } from './components/LanguageGrid'
import { Nav } from './components/Nav'
import { getContent } from './content'
import { useLocale } from './lib/router'
import { applySeo } from './lib/seo'
import { useTheme } from './lib/theme'

/** 全站只有首页一屏：页眉 logo、首屏、页脚，垫在全屏字符网格上。 */
export function App() {
  const locale = useLocale()
  const { theme, toggleTheme } = useTheme()
  const content = getContent(locale)
  const [motionPaused, setMotionPaused] = useState(false)

  useEffect(() => {
    applySeo(locale)
  }, [locale])

  return (
    <div
      id="top"
      className="landing bg-background text-text-primary"
      data-motion-paused={motionPaused || undefined}
    >
      <LanguageGrid />
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:absolute focus:top-3 focus:left-3 focus:z-50 focus:bg-surface focus:px-4 focus:py-2 focus:text-sm focus:text-text-primary"
      >
        {content.nav.skipToContent}
      </a>
      <Nav labels={content.nav} locale={locale} theme={theme} onToggleTheme={toggleTheme} />
      <main id="main">
        <Hero content={content} />
      </main>
      <Footer
        providersLabel={content.hero.providers}
        motionLabel={motionPaused ? content.hero.resumeMotion : content.hero.pauseMotion}
        onToggleMotion={() => setMotionPaused((paused) => !paused)}
      />
    </div>
  )
}
