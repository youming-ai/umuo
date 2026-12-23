import type { Locale, PricePlan, SiteContent } from '../content/types'
import { DownloadButton } from './DownloadButton'
import { LicenseLine } from './LicenseLine'

function Plan({ plan }: { plan: PricePlan }) {
  return (
    <>
      <h2>{plan.name}</h2>
      <p className="price-amount">{plan.amount}</p>
      <p className="page-meta">{plan.cadence}</p>
      <ul>
        {plan.items.map((item) => (
          <li key={item}>{item}</li>
        ))}
      </ul>
    </>
  )
}

/** 定价：左页是 7 天试用与下载，右页是 US$9 许可证与购买按钮。 */
export function PricingPage({ content, locale }: { content: SiteContent; locale: Locale }) {
  const { pricing } = content.pages
  const { platform } = content.hero
  return (
    <article className="text-page container-page">
      <h1 className="page-title">{pricing.title}</h1>
      <div className="price-spread">
        <section>
          <Plan plan={pricing.trial} />
          <div className="price-action">
            <DownloadButton label={platform.actionLabel} status={platform.statusLabel} />
          </div>
        </section>
        <section>
          <Plan plan={pricing.license} />
          <div className="price-action">
            <LicenseLine license={content.hero.license} locale={locale} buyLabel={pricing.buy} />
          </div>
        </section>
      </div>
      <p className="page-meta price-note">{pricing.note}</p>
    </article>
  )
}
