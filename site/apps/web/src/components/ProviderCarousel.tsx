// 品牌标志来自 @lobehub/icons-static-svg@1.78.0（MIT），许可随静态资源分发。
const providers = [
  ['openai', 'OpenAI'],
  ['anthropic', 'Anthropic'],
  ['gemini', 'Google Gemini'],
  ['deepseek', 'DeepSeek'],
  ['openrouter', 'OpenRouter'],
  ['ollama', 'Ollama'],
] as const

export function ProviderCarousel({ label }: { label: string }) {
  const logos = providers.map(([id, name]) => (
    <li className="provider-logo" key={id}>
      <span
        className="provider-mark"
        style={{ maskImage: `url(/providers/${id}.svg)` }}
        aria-hidden
      />
      {name}
    </li>
  ))

  return (
    <div className="provider-viewport">
      <div className="provider-track">
        <ul className="provider-list" aria-label={label}>
          {logos}
        </ul>
        <ul className="provider-list provider-list-repeat" aria-hidden>
          {logos}
        </ul>
      </div>
    </div>
  )
}
