import { useState } from 'react'
import { PauseIcon } from './icons'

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
 * 首页页脚的模型供应商：一行匀速向左循环滚动，第二份只为首尾相接，读屏不读。
 * 一直在动，所以悬停即停，并给常显的暂停按钮（WCAG 2.2.2）；减少动态效果时是静态的一份。
 */
export function ProviderCarousel({ label, pauseLabel }: { label: string; pauseLabel: string }) {
  const [paused, setPaused] = useState(false)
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
    <div className="provider-rail" data-paused={paused || undefined}>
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
      <button
        type="button"
        className="btn-ghost nav-control provider-pause"
        aria-label={pauseLabel}
        aria-pressed={paused}
        onClick={() => setPaused(!paused)}
      >
        <PauseIcon paused={paused} />
      </button>
    </div>
  )
}
