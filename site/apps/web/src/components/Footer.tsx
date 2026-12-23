import type { Locale, SiteContent } from '../content/types'
import { usePageHref } from '../lib/router'
import { ProviderCarousel } from './ProviderCarousel'

/** 页脚：首页先是一行滚动的模型供应商，下面靠右是条款与隐私政策（Waffo 审核要求每页都有）。 */
export function Footer({
  content,
  locale,
  providers,
}: {
  content: SiteContent
  locale: Locale
  providers: boolean
}) {
  const { terms, privacy } = content.pages
  const termsHref = usePageHref(locale, 'terms')
  const privacyHref = usePageHref(locale, 'privacy')
  return (
    <footer className="site-footer container-page">
      {providers ? (
        <ProviderCarousel label={content.hero.providers} pauseLabel={content.hero.pauseProviders} />
      ) : null}
      <p className="footer-links">
        <a href={termsHref}>{terms.title}</a>
        <a href={privacyHref}>{privacy.title}</a>
      </p>
    </footer>
  )
}
