// 品牌标志来自 @lobehub/icons-static-svg@1.78.0（MIT），许可随静态资源分发。
const providers = [
  ['openai', 'OpenAI'],
  ['anthropic', 'Anthropic'],
  ['gemini', 'Google Gemini'],
  ['deepseek', 'DeepSeek'],
  ['openrouter', 'OpenRouter'],
  ['ollama', 'Ollama'],
] as const

/**
 * 首页底部的模型供应商：一行匀速向左循环滚动，第二份只为首尾相接，读屏不读。
 * 悬停即停；减少动态效果时是静态的一份。
 */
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
    <div className="provider-bar container-page">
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
    </div>
  )
}
