import type { Locale, SiteContent } from '../content/types'
import { usePageHref } from '../lib/router'
import { ProviderCarousel } from './ProviderCarousel'

export function Footer({ content, locale }: { content: SiteContent; locale: Locale }) {
  const { pricing, terms, privacy } = content.pages
  const pricingHref = usePageHref(locale, 'pricing')
  const termsHref = usePageHref(locale, 'terms')
  const privacyHref = usePageHref(locale, 'privacy')
  return (
    <footer className="provider-rail container-page">
      <ProviderCarousel label={content.hero.providers} />
      <p className="footer-links">
        <a className="inline-link" href={pricingHref}>
          {pricing.title}
        </a>
        <a className="inline-link" href={termsHref}>
          {terms.title}
        </a>
        <a className="inline-link" href={privacyHref}>
          {privacy.title}
        </a>
      </p>
    </footer>
  )
}
