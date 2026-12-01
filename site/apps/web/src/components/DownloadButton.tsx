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
 * 首页的下载区：按钮 + 系统要求 + 未公证预览版的放行说明。
 * 点了下载之后，要求与放行说明就地换成「接下来」三步（拖进应用程序、放行、填 Key）：访客最容易放弃的那几步在站外，
 * 至少走之前把路标给全。手机上同样显示这一套。
 *
 * 两种状态叠在同一格里，另一种状态以隐形的「影子」占位（`download-ghost`，读屏与键盘都碰不到）：
 * 格子始终按较高的那种状态定高，点下载时左栏不会因为重新垂直居中而往上跳、把按钮从指针下面挪走。
 */
export function DownloadPanel({ platform }: { platform: PlatformCard }) {
  const noteId = useId()
  const [started, setStarted] = useState(false)
  const next = (live: boolean) => (
    <div className="download-next" aria-live={live ? 'polite' : undefined}>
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
      <p
        className="download-fallback"
        style={live ? enterIndex(platform.afterDownload.steps.length + 1) : undefined}
      >
        {linked(platform.afterDownload.fallback, `${SOURCE_URL}/releases/latest`)}
      </p>
    </div>
  )
  const before = (id?: string) => (
    <div>
      <p className="download-offer">{linked(platform.offer, SOURCE_URL)}</p>
      <p id={id} className="download-requirement">
        {platform.requirement}
      </p>
      {MACOS_DOWNLOAD_URL ? <p className="download-note">{platform.note}</p> : null}
    </div>
  )

  return (
    <div className="download-panel">
      <div className="download-actions">
        <DownloadButton
          label={platform.actionLabel}
          status={platform.statusLabel}
          // 点了之后系统要求那段换成「接下来」三步，描述随之撤掉，不能指向已经不在的元素
          describedBy={started ? undefined : noteId}
          onDownload={() => setStarted(true)}
        />
      </div>
      <div className="download-swap">
        {started ? next(true) : before(noteId)}
        {MACOS_DOWNLOAD_URL ? (
          <div className="download-ghost" aria-hidden="true" inert>
            {started ? before() : next(false)}
          </div>
        ) : null}
      </div>
    </div>
  )
}
