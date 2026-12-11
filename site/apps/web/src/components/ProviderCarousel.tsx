// 品牌标志来自 @lobehub/icons-static-svg@1.78.0（MIT），许可随静态资源分发。
const providers = [
  ['openai', 'OpenAI'],
  ['anthropic', 'Anthropic'],
  ['gemini', 'Google Gemini'],
  ['deepseek', 'DeepSeek'],
  ['openrouter', 'OpenRouter'],
  ['ollama', 'Ollama'],
] as const

/** 页脚静态展示支持的模型供应商，桌面单行平铺、窄屏自然折行，不做循环滚动。 */
export function ProviderCarousel({ label }: { label: string }) {
  return (
    <ul className="provider-list" aria-label={label}>
      {providers.map(([id, name]) => (
        <li className="provider-logo" key={id}>
          <span
            className="provider-mark"
            style={{ maskImage: `url(/providers/${id}.svg)` }}
            aria-hidden
          />
          {name}
        </li>
      ))}
    </ul>
  )
}
