import type { LegalContent } from '../content/types'

export function LegalPage({ content }: { content: LegalContent }) {
  return (
    <article className="text-page container-page">
      <h1 className="page-title">{content.title}</h1>
      <p className="page-meta">{content.updated}</p>
      {content.sections.map(({ heading, body }) => (
        <section key={heading}>
          <h2>{heading}</h2>
          <p>{body}</p>
        </section>
      ))}
    </article>
  )
}
