import { useEffect, useState } from 'react'
import type { Locale, SupportContent } from '../content/types'
import { CheckIcon, CopyIcon } from './icons'

/** 轮询间隔与次数：webhook 通常几秒内到，等满一分半还没到就停 */
const POLL_MS = 2000
const MAX_POLLS = 45
/** 连续这么多次网络错误才放弃；之前按退避重试 */
const MAX_FAILURES = 5
/** 领取码离开地址栏后存在这里：刷新页面还能继续，但不留在浏览器历史里 */
const CLAIM_STORAGE = 'umuo-claim'

type State =
  | { kind: 'idle' }
  | { kind: 'opening' }
  | { kind: 'unavailable' }
  | { kind: 'error' }
  | { kind: 'pending' }
  | { kind: 'ready'; key: string }
  | { kind: 'failed' }

function storage(action: (store: Storage) => string | null | undefined): string | null {
  try {
    return action(window.sessionStorage) ?? null
  } catch {
    // 隐私模式等情况下 sessionStorage 不可用：只是刷新后领不回来
    return null
  }
}

/** 读领取码：优先地址栏（读到后从地址里抹掉），其次本标签页之前存下的 */
function takeClaim(): string | null {
  const params = new URLSearchParams(window.location.search)
  const fromUrl = params.get('claim')
  if (!fromUrl) return storage((store) => store.getItem(CLAIM_STORAGE))
  storage((store) => void store.setItem(CLAIM_STORAGE, fromUrl))
  params.delete('claim')
  const rest = params.toString()
  window.history.replaceState(
    null,
    '',
    `${window.location.pathname}${rest ? `?${rest}` : ''}${window.location.hash}`,
  )
  return fromUrl
}

/** 文案里 `[ ]` 标出的那段 */
function split(text: string) {
  const [head = '', label = '', tail = ''] = text.split(/\[(.+?)\]/)
  return { head, label, tail }
}

/**
 * 下载区下面的一行：「喜欢 umuo？[支持一下]」。功能不锁，只是可选的 US$9 支持者许可。
 *
 * 点了向 Worker 要 Waffo 收银台链接（`POST /api/checkout`）再跳过去；付完 Waffo 跳回 `/<locale>?claim=…`，
 * 这一行就地换成领取状态：轮询 `/api/license/claim`，拿到密钥后显示并可复制。
 * 领取码是拿密钥的凭证：读到就从地址栏抹掉，只存在本标签页。渲染期不读 window（预渲染要能 hydrate）。
 */
export function SupportLine({
  support,
  locale,
  buyLabel,
}: {
  support: SupportContent
  locale: Locale
  /** 定价页：给了就用实心购买按钮代替首页那行小字 */
  buyLabel?: string
}) {
  const [state, setState] = useState<State>({ kind: 'idle' })
  const [copied, setCopied] = useState(false)

  useEffect(() => {
    const claim = takeClaim()
    if (!claim) return
    let stopped = false
    let timer: ReturnType<typeof setTimeout> | undefined
    const next = (polls: number, failures: number, delay: number) => {
      if (polls >= MAX_POLLS) return setState({ kind: 'failed' })
      setState({ kind: 'pending' })
      timer = setTimeout(() => void poll(polls, failures), delay)
    }
    async function poll(polls: number, failures: number) {
      try {
        const response = await fetch(
          `/api/license/claim?claim=${encodeURIComponent(claim as string)}`,
        )
        if (stopped) return
        if (response.status === 404) {
          storage((store) => void store.removeItem(CLAIM_STORAGE))
          return setState({ kind: 'failed' })
        }
        // 429、5xx 与网络错误一样算临时故障，下面统一退避重试
        if (!response.ok) throw new Error(String(response.status))
        const body = (await response.json()) as { licenseKey?: unknown }
        if (typeof body.licenseKey === 'string' && body.licenseKey) {
          return setState({ kind: 'ready', key: body.licenseKey })
        }
        next(polls + 1, 0, POLL_MS)
      } catch {
        if (stopped) return
        if (failures + 1 >= MAX_FAILURES) return setState({ kind: 'failed' })
        next(polls + 1, failures + 1, POLL_MS * 2 ** failures)
      }
    }
    void poll(0, 0)
    return () => {
      stopped = true
      clearTimeout(timer)
    }
  }, [])

  async function buy() {
    setState({ kind: 'opening' })
    try {
      const response = await fetch('/api/checkout', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ locale }),
      })
      // 503：收银台还没配好，不是访客的问题
      if (response.status === 503) return setState({ kind: 'unavailable' })
      const body = response.ok ? ((await response.json()) as { url?: unknown }) : null
      if (typeof body?.url !== 'string') return setState({ kind: 'error' })
      window.location.assign(body.url)
    } catch {
      setState({ kind: 'error' })
    }
  }

  async function copy(key: string) {
    try {
      await navigator.clipboard.writeText(key)
      setCopied(true)
    } catch {
      // 剪贴板被拒时密钥仍在页面上，可以手动选中复制
    }
  }

  const { head, label, tail } = split(support.offer)
  const message =
    state.kind === 'opening'
      ? support.opening
      : state.kind === 'unavailable'
        ? support.unavailable
        : state.kind === 'error'
          ? support.error
          : state.kind === 'pending'
            ? support.pending
            : state.kind === 'failed'
              ? support.failed
              : null

  return (
    <div className="support-line" aria-live="polite">
      {state.kind === 'ready' ? (
        <>
          <p>{support.ready}</p>
          <p className="license-key">
            <span className="sr-only">{support.keyLabel}</span>
            <code>{state.key}</code>
            <button type="button" className="btn-ghost" onClick={() => void copy(state.key)}>
              {copied ? <CheckIcon className="h-4 w-4" /> : <CopyIcon className="h-4 w-4" />}
              {copied ? support.copied : support.copy}
            </button>
          </p>
          <p>{support.howTo}</p>
        </>
      ) : state.kind === 'pending' || state.kind === 'failed' ? (
        <p>{message}</p>
      ) : (
        <>
          <p>
            {buyLabel ? null : head}
            <button
              type="button"
              className={buyLabel ? 'btn-solid' : 'inline-link'}
              disabled={state.kind === 'opening'}
              onClick={() => void buy()}
            >
              {buyLabel ?? label}
            </button>
            {buyLabel ? null : tail}
          </p>
          {message ? <p>{message}</p> : null}
        </>
      )}
    </div>
  )
}
