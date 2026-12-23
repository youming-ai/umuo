import type { Locale, PricePlan, SiteContent } from '../content/types'
import { SupportLine } from './SupportLine'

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

/** 定价：左页是免费的 umuo，右页是可选的支持者许可与购买按钮。必须写明许可不解锁功能。 */
export function PricingPage({ content, locale }: { content: SiteContent; locale: Locale }) {
  const { pricing } = content.pages
  return (
    <article className="text-page container-page">
      <h1 className="page-title">{pricing.title}</h1>
      <p className="lead hero-gap">{pricing.lead}</p>
      <div className="price-spread">
        <section>
          <Plan plan={pricing.free} />
        </section>
        <section>
          <Plan plan={pricing.supporter} />
          <SupportLine support={content.hero.support} locale={locale} buyLabel={pricing.buy} />
          <p className="page-meta">{pricing.note}</p>
        </section>
      </div>
    </article>
  )
}
