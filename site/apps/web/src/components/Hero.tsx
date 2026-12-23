import {
  type CSSProperties,
  type KeyboardEvent as ReactKeyboardEvent,
  useEffect,
  useId,
  useState,
} from 'react'
import type { DemoMode, DemoModeId, Locale, SiteContent } from '../content/types'
import { enterIndex } from '../lib/motion'
import { DownloadPanel } from './DownloadButton'
import { PauseIcon } from './icons'
import { LicenseLine } from './LicenseLine'

/**
 * 首页唯一的一屏：左边是标题与下载，右边是可以亲手试的演示。
 * 演示有闪电替换 / 划词 / 截图 / 语音四种模式，点上面的选项卡切换，划词与闪电替换也能直接按快捷键；
 * 默认停在第一项「闪电替换」；顺序由文案数据决定。
 * 切换时译文重新逐字流出（由访客触发的动效），首次加载时流一次。
 * 手机（触屏）上单栏排列：文字与下载在上，演示在下，可以滚动；桌面与手机共用一份预渲染 HTML。
 */
export function Hero({ content, locale }: { content: SiteContent; locale: Locale }) {
  const { hero } = content
  const headingId = useId()

  return (
    <section id="download" aria-labelledby={headingId} className="hero-stage">
      <div className="hero container-page">
        <div className="hero-head">
          <div className="hero-copy" style={enterIndex(0)}>
            <HeroTitle key={hero.title} id={headingId} hero={hero} />
            <p className="lead">{hero.subtitle}</p>
          </div>
          <div className="hero-action" style={enterIndex(1)}>
            <DownloadPanel platform={hero.platform} />
          </div>
          <LicenseLine license={hero.license} locale={locale} />
        </div>
        <HeroDemo demo={hero.demo} />
      </div>
    </section>
  )
}

/**
 * 「所见皆可译」：见 / 写 / 说在原位轮流出现，两圈后停在第一个词（时长在 app.css）。
 * 完整标题始终在 DOM 里给读屏与减少动态效果用。动画超过 5 秒，所以给暂停按钮（WCAG 2.2.2），放完就撤掉。
 */
function HeroTitle({ id, hero }: { id: string; hero: SiteContent['hero'] }) {
  const [paused, setPaused] = useState(false)
  const [done, setDone] = useState(false)
  const { before, words, after } = hero.titleCycle
  return (
    <div className="hero-heading" data-paused={paused || undefined}>
      <h1 id={id} className="hero-title">
        <span className="hero-title-full">{hero.title}</span>
        <span className="hero-title-cycle" aria-hidden="true">
          {before}
          <span className="hero-title-words">
            {words.map((word, index) => (
              <span
                key={word}
                style={{ '--i': index } as CSSProperties}
                onAnimationEnd={index === 0 ? () => setDone(true) : undefined}
              >
                {word}
              </span>
            ))}
          </span>
          {after}
        </span>
      </h1>
      {done ? null : (
        <button
          type="button"
          className="btn-ghost nav-control hero-title-pause"
          aria-label={hero.pauseTitle}
          aria-pressed={paused}
          onClick={() => setPaused(!paused)}
        >
          <PauseIcon paused={paused} />
        </button>
      )}
    </div>
  )
}

/**
 * 首次流出要等首屏进场收完。时刻由 app.css 的 `--stream-start` 从进场令牌算出来
 * （最后一块的序号 × `--stagger` + `--dur-enter` + 停顿），这里不再手算一个毫秒数。
 * 下面 `--enter-i` 的最大序号（演示面板 = 2）变了的话，同步改 `--stream-start` 里的倍数。
 */
const FIRST_STREAM_DELAY = 'var(--stream-start)'

function HeroDemo({ demo }: { demo: SiteContent['hero']['demo'] }) {
  const [modeId, setModeId] = useState<DemoModeId>(demo.modes[0].id)
  // 首次渲染的流式动画要等首屏稳定后再开始；之后每次切换（含再点一次当前模式）立即重新流出
  const [run, setRun] = useState(0)
  const mode = demo.modes.find((item) => item.id === modeId) ?? demo.modes[0]

  useEffect(() => {
    const choose = (id: DemoModeId) => {
      setModeId(id)
      setRun((value) => value + 1)
    }
    // ⌥S 与语音键 Fn 浏览器与系统都可能占用，截图与语音模式只能点按钮切换。
    // 与客户端同一套规则：⌥D 是划词；连按两下 ⇧ 是闪电替换——每一下 ≤250ms、
    // 两下间隔 ≤350ms、同一个物理键、中间没按别的键；按住超过 250ms 不算连按。
    let press: { code: string; at: number } | null = null
    let lastTap: { code: string; at: number } | null = null
    const onKeyDown = (event: KeyboardEvent) => {
      const target = event.target as HTMLElement | null
      if (target?.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(target?.tagName ?? ''))
        return
      if (event.repeat) return
      const held = [event.ctrlKey, event.altKey, event.shiftKey, event.metaKey].filter(Boolean)
      if (event.code === 'KeyD' && event.altKey && held.length === 1) {
        press = null
        lastTap = null
        choose('read')
      } else if (/^Shift(Left|Right)$/.test(event.code) && held.length === 1) {
        if (lastTap && lastTap.code !== event.code) lastTap = null
        press = { code: event.code, at: performance.now() }
      } else {
        press = null
        lastTap = null
      }
    }
    const onKeyUp = (event: KeyboardEvent) => {
      const now = performance.now()
      const current = press
      press = null
      if (current?.code !== event.code) {
        lastTap = null
        return
      }
      if (now - current.at > 250) {
        lastTap = null
      } else if (lastTap?.code === event.code && current.at - lastTap.at <= 350) {
        lastTap = null
        choose('write')
      } else {
        lastTap = { code: event.code, at: now }
      }
    }
    window.addEventListener('keydown', onKeyDown)
    window.addEventListener('keyup', onKeyUp)
    return () => {
      window.removeEventListener('keydown', onKeyDown)
      window.removeEventListener('keyup', onKeyUp)
    }
  }, [])

  const baseId = useId()
  const tabId = (id: DemoModeId) => `${baseId}-tab-${id}`
  const select = (id: DemoModeId, focus = false) => {
    setModeId(id)
    setRun((value) => value + 1)
    if (focus) document.getElementById(tabId(id))?.focus()
  }
  // 标准选项卡的键盘操作：←/→ 循环切换，Home/End 到头尾，切换即选中
  const onTabKey = (event: ReactKeyboardEvent<HTMLButtonElement>, index: number) => {
    const count = demo.modes.length
    const next =
      event.key === 'ArrowRight'
        ? (index + 1) % count
        : event.key === 'ArrowLeft'
          ? (index - 1 + count) % count
          : event.key === 'Home'
            ? 0
            : event.key === 'End'
              ? count - 1
              : -1
    if (next < 0) return
    event.preventDefault()
    select(demo.modes[next].id, true)
  }

  return (
    <figure aria-label={demo.label} className="hero-demo" style={enterIndex(2)}>
      {/* 书签式选项卡：当前一页是白页、和下面的舞台连成一体，其余退到纸背 */}
      <div className="demo-tabs" role="tablist" aria-label={demo.label}>
        {demo.modes.map((item, index) => {
          const selected = item.id === mode.id
          return (
            <button
              key={item.id}
              id={tabId(item.id)}
              type="button"
              role="tab"
              aria-selected={selected}
              aria-controls={`${baseId}-panel`}
              tabIndex={selected ? 0 : -1}
              onClick={() => select(item.id)}
              onKeyDown={(event) => onTabKey(event, index)}
            >
              <img src={`/modes/${item.id}.webp`} alt="" width="256" height="256" />
              {item.name}
            </button>
          )
        })}
      </div>
      {/* 四个场景叠在同一格里，只显示当前的一个：舞台高度始终等于最高的场景，切换时页面不跳 */}
      <div
        id={`${baseId}-panel`}
        className="demo-stage"
        role="tabpanel"
        aria-labelledby={tabId(mode.id)}
        aria-live="polite"
      >
        {demo.modes.map((item) =>
          item.id === mode.id ? (
            <div
              key={`${item.id}-${run}`}
              className="demo-scene"
              data-mode={item.id}
              data-active="true"
            >
              <DemoStage mode={item} delay={run > 0 ? 250 : FIRST_STREAM_DELAY} />
            </div>
          ) : (
            <div key={item.id} className="demo-scene" data-mode={item.id} aria-hidden="true">
              <DemoStage mode={item} />
            </div>
          ),
        )}
      </div>
    </figure>
  )
}

/**
 * 一个场景 = 一对书页：上页原文，中缝压着快捷键，下页译文（640–859px 时左右摆）。四种模式同一套记号：
 * 奶油选区、截图虚线框、划掉的草稿或声波是原文，浮窗或输入框里是译文。
 * 不带 delay 时是占位用的静态场景（只撑高度，不流式）。
 */
function DemoStage({ mode, delay }: { mode: DemoMode; delay?: StreamDelay }) {
  const popover = mode.id === 'read' || mode.id === 'ocr'
  return (
    <>
      <div className="demo-page">
        {mode.id === 'speak' ? (
          <div className="demo-wave" aria-hidden="true">
            {WAVE.map((height, index) => (
              <span key={index} style={{ '--h': `${height}%`, '--i': index } as CSSProperties} />
            ))}
          </div>
        ) : null}
        <p className="source-text" lang={mode.beforeLang}>
          <span className={SOURCE_MARK[mode.id]}>{mode.before}</span>
        </p>
      </div>
      <div className="demo-spine" aria-hidden="true">
        <span className="demo-keys">
          {mode.keys.map((key, index) => (
            <kbd key={index} className="keycap">
              {key}
            </kbd>
          ))}
        </span>
      </div>
      <div className="demo-page">
        <p
          className={`translation-text ${popover ? 'demo-popover' : 'demo-field'}`}
          lang={mode.afterLang}
        >
          {delay === undefined ? mode.after : <Stream text={mode.after} delay={delay} />}
        </p>
      </div>
    </>
  )
}

/** 原文的记号 */
const SOURCE_MARK: Record<DemoModeId, string | undefined> = {
  read: 'selection',
  ocr: 'demo-shot',
  write: 'demo-replaced',
  speak: undefined,
}

/** 流出的起始延迟：毫秒数，或一个 CSS 时间表达式（首次用令牌算出的 `--stream-start`） */
type StreamDelay = number | string

/** 「说」的声波条高度（百分比）。写死而不是随机，预渲染与 hydration 才一致 */
const WAVE = [30, 55, 80, 45, 95, 60, 35, 70, 50, 85, 40, 65, 25, 75, 45, 30, 60, 40]

/** 逐字流出。读屏只读整句；减少动态效果时直接显示全文。 */
function Stream({ text, delay }: { text: string; delay: StreamDelay }) {
  const start = typeof delay === 'number' ? `${delay}ms` : delay
  return (
    <>
      <span className="sr-only">{text}</span>
      <span aria-hidden="true" style={{ '--d': start } as CSSProperties}>
        {[...text].map((char, index) => (
          <span key={index} className="stream-char" style={{ '--i': index } as CSSProperties}>
            {char}
          </span>
        ))}
      </span>
    </>
  )
}
