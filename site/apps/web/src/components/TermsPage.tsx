import type { TermsContent } from '../content/types'

export function TermsPage({ terms }: { terms: TermsContent }) {
  return (
    <article className="text-page container-page">
      <h1 className="page-title">{terms.title}</h1>
      <p className="page-meta">{terms.updated}</p>
      {terms.sections.map(({ heading, body }) => (
        <section key={heading}>
          <h2>{heading}</h2>
          <p>{body}</p>
        </section>
      ))}
    </article>
  )
}
