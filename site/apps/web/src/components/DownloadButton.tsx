import { useId, useState } from 'react'
import { MACOS_DOWNLOAD_URL, SOURCE_PUBLIC, SOURCE_URL } from '../config'
import type { PlatformCard } from '../content/types'
import { enterIndex } from '../lib/motion'
import { DownloadIcon } from './icons'

/**
 * 下载按钮，里面带一枚状态标签（如「预览版」）。安装包地址未配置时不放假链接：
 * 按钮保持实心但不可点，读起来是「还没发布」而不是「坏了」。
 */
export function DownloadButton({
  label,
  status,
  describedBy,
  onDownload,
}: {
  label: string
  status: string
  describedBy?: string
  onDownload?: () => void
}) {
  if (MACOS_DOWNLOAD_URL) {
    return (
      // 不加 download 属性：Safari 会拿地址最后一段（macos）当文件名，压过跳转后 GitHub 给的 Content-Disposition
      <a
        href={MACOS_DOWNLOAD_URL}
        className="btn-solid"
        aria-label={`${label} ${status}`}
        aria-describedby={describedBy}
        onClick={onDownload}
      >
        <DownloadIcon className="h-4 w-4" />
        {label}
        <span className="status-tag">{status}</span>
      </a>
    )
  }
  return (
    <button
      type="button"
      disabled
      aria-label={`${label} ${status}`}
      aria-describedby={describedBy}
      className="btn-solid is-pending"
    >
      <DownloadIcon className="h-4 w-4" />
      {label}
      <span className="status-tag">{status}</span>
    </button>
  )
}

/** 文案里 `[ ]` 标出的那段渲染成链接；仓库未公开（`SOURCE_PUBLIC` 关）时只留文字，不放打不开的链接 */
function linked(text: string, href: string) {
  const [head, label, tail] = text.split(/\[(.+?)\]/)
  if (label === undefined) return text
  return (
    <>
      {head}
      {SOURCE_PUBLIC ? (
        <a href={href} className="inline-link">
          {label}
        </a>
      ) : (
        label
      )}
      {tail}
    </>
  )
}

/**
 * 首页的下载区：按钮 + 卖点 + 系统要求。
 * 点了下载之后，卖点就地换成「接下来」两步（拖进应用程序、填 Key），系统要求行保持可见，
 * 以便用户始终能确认 Apple Silicon 与 macOS 14+ 要求。
 *
 * `aria-live="polite"` 容器在首屏渲染时即挂载在 DOM 中，点击下载后向其中注入步骤，
 * 确保 VoiceOver / NVDA 可靠播报。两种状态叠在同一格，另一种以隐形影子占位（`download-ghost`），
 * 桌面上点下载时左栏不跳；触屏端由 CSS 隐藏影子。
 */
export function DownloadPanel({ platform }: { platform: PlatformCard }) {
  const noteId = useId()
  const [started, setStarted] = useState(false)
  const next = (live: boolean, reqId?: string) => (
    <div className="download-next">
      <p className="download-next-title" style={live ? enterIndex(0) : undefined}>
        {platform.afterDownload.title}
      </p>
      <ol>
        {platform.afterDownload.steps.map((step, index) => (
          <li key={step} style={live ? enterIndex(index + 1) : undefined}>
            {step}
          </li>
        ))}
      </ol>
      {SOURCE_PUBLIC ? (
        <p
          className="download-fallback"
          style={live ? enterIndex(platform.afterDownload.steps.length + 1) : undefined}
        >
          {linked(platform.afterDownload.fallback, `${SOURCE_URL}/releases/latest`)}
        </p>
      ) : null}
      <p id={reqId} className="download-requirement">
        {platform.requirement}
      </p>
    </div>
  )
  const before = (reqId?: string) => (
    <div className="download-before">
      <p className="download-offer">{linked(platform.offer, SOURCE_URL)}</p>
      <p id={reqId} className="download-requirement">
        {platform.requirement}
      </p>
    </div>
  )

  return (
    <div className="download-panel">
      <div className="download-actions">
        <DownloadButton
          label={platform.actionLabel}
          status={platform.statusLabel}
          describedBy={noteId}
          onDownload={() => setStarted(true)}
        />
      </div>
      <div className="download-swap">
        {started ? null : before(noteId)}
        <div className="download-live" aria-live="polite" aria-atomic="true">
          {started ? next(true, noteId) : null}
        </div>
        {MACOS_DOWNLOAD_URL ? (
          <div className="download-ghost" aria-hidden="true" inert>
            {started ? before() : next(false)}
          </div>
        ) : null}
      </div>
    </div>
  )
}
