// @vitest-environment happy-dom

import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { act } from 'react'
import { createRoot, type Root } from 'react-dom/client'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { App } from '../App'
import { localeFromPath } from '../lib/router'

let root: Root
let host: HTMLDivElement

beforeEach(() => {
  globalThis.IS_REACT_ACT_ENVIRONMENT = true
  vi.stubGlobal('matchMedia', () => ({
    matches: false,
    addEventListener: vi.fn(),
    removeEventListener: vi.fn(),
  }))
  vi.stubGlobal('requestAnimationFrame', vi.fn())
  window.history.replaceState(null, '', '/')
  document.documentElement.dataset.locale = 'zh-cn'
  document.cookie = 'umuo-lang=; max-age=0; path=/'
  window.localStorage.clear()
  window.sessionStorage.clear()
  document.documentElement.dataset.theme = 'dark'
  host = document.createElement('div')
  document.body.append(host)
  root = createRoot(host)
  act(() => root.render(<App />))
})

afterEach(() => {
  act(() => root.unmount())
  document.body.replaceChildren()
  vi.unstubAllGlobals()
  vi.restoreAllMocks()
})

function click(selector: string) {
  const link = host.querySelector<HTMLElement>(selector)
  if (!link) throw new Error(`找不到 ${selector}`)
  act(() => link.click())
}

describe('首页一屏', () => {
  it('地址永远是 /：只从旧的语言前缀地址里认出语言', () => {
    expect(localeFromPath('/en/')).toBe('en')
    expect(localeFromPath('/zh-cn/pricing')).toBe('zh-cn')
    expect(localeFromPath('/pricing')).toBeNull()
    expect(localeFromPath('/')).toBeNull()
  })

  it('页脚是可暂停的供应商滚动，下面只有条款与隐私政策两个链接', () => {
    const footer = host.querySelector('footer')
    expect(footer?.querySelectorAll('ul[aria-label="支持的模型供应商"] > li')).toHaveLength(6)
    // 首尾相接用的第二份不给读屏
    expect(footer?.querySelectorAll('ul:not([aria-hidden="true"])')).toHaveLength(1)
    expect(footer?.querySelectorAll('.provider-list-repeat > li')).toHaveLength(6)
    click('.provider-pause')
    expect(footer?.querySelector('.provider-pause')?.getAttribute('aria-pressed')).toBe('true')
    expect(footer?.querySelector('.provider-rail')?.hasAttribute('data-paused')).toBe(true)
    expect(footer?.textContent).not.toContain('©')
    expect([...(footer?.querySelectorAll('a') ?? [])].map((a) => a.getAttribute('href'))).toEqual([
      '/terms',
      '/privacy',
    ])
    expect(host.querySelector('main .provider-list')).toBeNull()
  })

  it('页眉左边 logo、右边定价、语言、主题与 GitHub', () => {
    const links = [...(host.querySelector('header')?.querySelectorAll('a') ?? [])]
    expect(links.map((link) => link.getAttribute('href'))).toEqual([
      '/',
      '/pricing',
      'https://github.com/youming-ai/umuo',
    ])
    expect(links[1]?.textContent).toBe('定价')
    expect(links[2]?.getAttribute('aria-label')).toBe('GitHub')
    expect(links[2]?.querySelector('svg[aria-hidden="true"]')).not.toBeNull()
    expect(host.querySelector('header')?.textContent).not.toContain('免费与开源')
    const language = host.querySelector('header button[aria-expanded]')
    expect(language?.textContent).toBe('')
    expect(language?.getAttribute('aria-label')).toContain('简体中文')
    const controls = [...host.querySelectorAll('header .nav-control')]
    expect(controls).toHaveLength(3)
    expect(controls.every((control) => control.querySelectorAll('svg').length === 1)).toBe(true)
    const themeBtn = host.querySelector('header button[aria-label="切换到浅色主题"]')
    expect(themeBtn).not.toBeNull()
    expect(themeBtn?.querySelector('.theme-icon-sun')).not.toBeNull()
    expect(themeBtn?.querySelector('.theme-icon-moon')).not.toBeNull()
  })

  it('在固定语言地址 /<locale> 下，品牌 Logo 链接保留当前语言并随切换更新', () => {
    act(() => root.unmount())
    window.history.replaceState(null, '', '/ja')
    document.documentElement.dataset.locale = 'ja'
    root = createRoot(host)
    act(() => root.render(<App />))
    expect(host.querySelector('header a.nav-brand')?.getAttribute('href')).toBe('/ja')
    click('header button[aria-expanded]')
    click('header a[href="/ko"]')
    expect(window.location.pathname).toBe('/ko')
    expect(host.querySelector('header a.nav-brand')?.getAttribute('href')).toBe('/ko')
  })

  it('标题「所见皆可译」原位换词、可以暂停，放完撤掉按钮；无眉题', () => {
    expect(host.querySelector('.hero-shortcut')).toBeNull()
    const words = [...host.querySelectorAll('.hero-title-words > span')]
    expect(words.map((word) => word.textContent)).toEqual(['见', '写', '说'])
    expect(host.querySelector('.hero-title-cycle')?.getAttribute('aria-hidden')).toBe('true')
    const pause = () => host.querySelector('.hero-title-pause')
    click('.hero-title-pause')
    expect(pause()?.getAttribute('aria-pressed')).toBe('true')
    expect(host.querySelector('.hero-heading')?.hasAttribute('data-paused')).toBe(true)
    act(() => words[0]?.dispatchEvent(new Event('animationend', { bubbles: true })))
    expect(pause()).toBeNull()
    expect(host.querySelector('h1 .hero-title-full')?.textContent).toBe(
      '看见的、写下的、\n说出口的，都能译',
    )
    expect(host.querySelectorAll('ul[aria-label="支持的模型供应商"] > li')).toHaveLength(6)
    expect(host.querySelector('.hero-motion')).toBeNull()
  })

  it('演示可以点击切换，也可以直接按快捷键', () => {
    const pressed = () => host.querySelector('.demo-tabs [aria-selected="true"]')?.textContent
    // 默认停在第一项闪电替换（主卖点「写回」）
    expect(pressed()).toContain('闪电替换')
    // 标准选项卡：只有当前一项可以 Tab 进入，中缝的键位随模式变化
    expect(host.querySelectorAll('.demo-tabs [tabindex="0"]')).toHaveLength(1)
    const keys = () => host.querySelector('.demo-scene[data-active] .demo-keys')?.textContent
    expect(keys()).toBe('⇧⇧')
    expect(host.querySelector('.demo-replaced')?.textContent).toContain('这锅我不背')
    click('.demo-tabs [role="tab"]:nth-child(2)')
    expect(pressed()).toContain('划词翻译')
    expect(keys()).toBe('⌥D')
    // ←/→ 在选项卡之间循环切换
    const arrow = (k: string) =>
      act(() =>
        host
          .querySelector('.demo-tabs [aria-selected="true"]')
          ?.dispatchEvent(new KeyboardEvent('keydown', { key: k, bubbles: true })),
      )
    arrow('ArrowLeft')
    expect(pressed()).toContain('闪电替换')
    arrow('ArrowLeft')
    expect(pressed()).toContain('语音输入')
    arrow('Home')
    expect(pressed()).toContain('闪电替换')
    click('.demo-tabs [role="tab"]:nth-child(3)')
    expect(pressed()).toContain('截图翻译')
    expect(host.querySelector('.demo-shot')?.textContent).toContain('FEED THE PRINTER')
    click('.demo-tabs [role="tab"]:nth-child(2)')
    const key = (type: string, init: KeyboardEventInit) =>
      act(() => window.dispatchEvent(new KeyboardEvent(type, init)))
    let now = 0
    vi.spyOn(performance, 'now').mockImplementation(() => now)
    const tap = (code: string) => {
      key('keydown', { code, shiftKey: true })
      now += 60
      key('keyup', { code })
      now += 100
    }
    tap('ShiftLeft')
    tap('ShiftLeft')
    expect(pressed()).toContain('闪电替换')
    key('keydown', { code: 'KeyD', altKey: true })
    key('keyup', { code: 'KeyD' })
    expect(pressed()).toContain('划词翻译')
    // 左 ⇧ 接右 ⇧、中间按了别的键、⌥⌘D 都不算
    tap('ShiftLeft')
    tap('ShiftRight')
    tap('ShiftLeft')
    key('keydown', { code: 'KeyC' })
    tap('ShiftLeft')
    key('keydown', { code: 'KeyD', altKey: true, metaKey: true })
    expect(pressed()).toContain('划词翻译')
    // 按住修饰键不切换模式：语音（Fn）与截图一样只能点选项卡
    key('keydown', { code: 'ShiftRight', shiftKey: true })
    now += 400
    key('keyup', { code: 'ShiftRight' })
    tap('ShiftRight')
    expect(pressed()).toContain('划词翻译')
  })

  it('页眉向下展开九种语言，切换后关闭菜单', () => {
    expect(host.querySelector('header ul')).toBeNull()
    click('header button[aria-expanded]')
    const options = host.querySelectorAll('header ul a')
    expect([...options].map((option) => option.textContent)).toEqual([
      'English',
      '简体中文',
      '繁體中文',
      '日本語',
      '한국어',
      'Français',
      'Deutsch',
      'Español',
      'Tiếng Việt',
    ])
    expect(host.querySelector('header ul')?.className).toContain('top-full')
    // BCP-47 lang 属性与选中态勾选标记
    expect(host.querySelector('header a[href="/zh-cn"]')?.getAttribute('lang')).toBe('zh-Hans')
    expect(host.querySelector('header a[href="/zh-tw"]')?.getAttribute('lang')).toBe('zh-Hant')
    expect(
      host.querySelector('header a[href="/zh-cn"][aria-current="true"] svg.lang-check'),
    ).not.toBeNull()
    expect(host.querySelector('header a[href="/en"] svg.lang-check')).toBeNull()
    click('header a[href="/ko"]')
    // 就地切换：地址不变，语言记进 cookie 给 Worker 下次用
    expect(window.location.pathname).toBe('/')
    expect(document.documentElement.dataset.locale).toBe('ko')
    expect(document.cookie).toContain('umuo-lang=ko')
    expect(host.querySelector('h1')?.textContent).toContain('번역')
    expect(host.querySelector('header ul')).toBeNull()
    expect(
      host.querySelector('header button[aria-expanded]')?.getAttribute('aria-label'),
    ).toContain('한국어')
  })

  it('语言菜单支持 Escape、点外部与焦点移出（Tab 离开）关闭', () => {
    click('header button[aria-expanded]')
    act(() => document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' })))
    expect(host.querySelector('header ul')).toBeNull()
    expect(document.activeElement).toBe(host.querySelector('header button[aria-expanded]'))
    click('header button[aria-expanded]')
    act(() => document.body.dispatchEvent(new Event('pointerdown', { bubbles: true })))
    expect(host.querySelector('header ul')).toBeNull()
    // 菜单内部切换焦点保持展开，焦点移到菜单容器外自动关闭
    click('header button[aria-expanded]')
    const firstItem = host.querySelector<HTMLAnchorElement>('header ul a')
    const secondItem = host.querySelectorAll<HTMLAnchorElement>('header ul a')[1]
    const themeBtn = host.querySelector<HTMLButtonElement>(
      'header button[aria-label="切换到浅色主题"]',
    )
    act(() => {
      firstItem?.dispatchEvent(
        new FocusEvent('focusout', { bubbles: true, relatedTarget: secondItem }),
      )
    })
    expect(host.querySelector('header ul')).not.toBeNull()
    act(() => {
      secondItem?.dispatchEvent(
        new FocusEvent('focusout', { bubbles: true, relatedTarget: themeBtn }),
      )
    })
    expect(host.querySelector('header ul')).toBeNull()
  })

  it('页眉主题切换在用户操作后保存主题并更新无障碍标签', () => {
    expect(host.querySelector('footer button[aria-label*="主题"]')).toBeNull()
    expect(window.localStorage.getItem('umuo-theme')).toBeNull()
    click('header button[aria-label="切换到浅色主题"]')
    expect(document.documentElement.dataset.theme).toBe('light')
    expect(window.localStorage.getItem('umuo-theme')).toBe('light')
    const toDarkBtn = host.querySelector('header button[aria-label="切换到深色主题"]')
    expect(toDarkBtn).not.toBeNull()
    expect(toDarkBtn?.getAttribute('title')).toBe('切换到深色主题')
    click('header button[aria-label="切换到深色主题"]')
    expect(document.documentElement.dataset.theme).toBe('dark')
    expect(window.localStorage.getItem('umuo-theme')).toBe('dark')
    expect(host.querySelector('header button[aria-label="切换到浅色主题"]')).not.toBeNull()
  })

  it('aria-live 持久挂载，点了下载后在其中显示步骤且保留系统要求行', () => {
    const download = host.querySelector<HTMLAnchorElement>('#download a.btn-solid')
    const describedBy = download?.getAttribute('aria-describedby')
    expect(describedBy && document.getElementById(describedBy)?.textContent).toContain('macOS 14')
    const live = host.querySelector('.download-live')
    expect(live?.getAttribute('aria-live')).toBe('polite')
    expect(live?.textContent).toBe('')
    // 不让 happy-dom 真的跟着链接走；React 的 onClick 照常触发
    document.addEventListener('click', (event) => event.preventDefault(), { once: true })
    // 两种状态之外还有一份隐形影子占高度（读屏与键盘都碰不到），只看真正显示的那一份
    const shown = (selector: string) =>
      [...host.querySelectorAll(selector)].filter((node) => !node.closest('.download-ghost'))
    const ghost = () => host.querySelector('.download-ghost')
    expect(shown('.download-next')).toHaveLength(0)
    expect(ghost()?.getAttribute('aria-hidden')).toBe('true')
    expect(ghost()?.hasAttribute('inert')).toBe(true)
    act(() => download?.click())
    expect(live?.querySelector('.download-next')?.textContent).toContain('接下来')
    expect(shown('.download-requirement')).toHaveLength(1)
    expect(shown('.download-requirement')[0]?.textContent).toContain('macOS 14')
    expect(ghost()?.querySelector('[id]')).toBeNull()
    expect(describedBy && document.getElementById(describedBy)?.textContent).toContain('macOS 14')
  })

  it('下载按钮指向 Worker 给出的最新安装包，带预览版标签，不再提示放行未公证的包', () => {
    const download = host.querySelector<HTMLAnchorElement>('#download a.btn-solid')
    expect(download?.getAttribute('href')).toBe('/download/macos')
    expect(download?.textContent).toContain('预览版')
    expect(host.querySelector('#download')?.textContent).not.toContain('仍要打开')
    expect(host.querySelector('form')).toBeNull()
    // 卖点里「开源」链到仓库；下载后的退路链到最新 Release
    expect(host.querySelector('.download-offer a.inline-link')?.getAttribute('href')).toBe(
      'https://github.com/youming-ai/umuo',
    )
    act(() => download?.click())
    const fallback = [...host.querySelectorAll('.download-fallback a')].find(
      (a) => !a.closest('.download-ghost'),
    )
    expect(fallback?.getAttribute('href')).toBe(
      'https://github.com/youming-ai/umuo/releases/latest',
    )
    expect(fallback?.textContent).toBe('前往 GitHub Releases')
    expect(host.querySelector('footer a[href="https://github.com/youming-ai/umuo"]')).toBeNull()
  })
})

describe('手机端：文字、下载与演示排成一列', () => {
  // happy-dom 不计算媒体查询：桌面与手机共用同一份 DOM，手机上的隐藏只能从样式表里断言
  const css = readFileSync(join(import.meta.dirname, '../styles/app.css'), 'utf8')
  const touch = '@media (hover: none) and (pointer: coarse) {'
  const touchBlocks = css
    .split(touch)
    .slice(1)
    .map((rest) => rest.slice(0, rest.indexOf('\n  }\n')))

  it('触屏条件下字符网格、演示与下载按钮都照常显示', () => {
    expect(
      touchBlocks.some((block) =>
        /(?:\.language-grid|\.hero-demo|\.download-panel)\s*\{[^}]*display: none;/.test(block),
      ),
    ).toBe(false)
    // 按视口高度给手机分档的规则已经删掉
    expect(css).not.toMatch(/max-height/)
    expect(css).not.toContain(':has(.download-next)')
  })

  it('触屏端展示「复制链接，在 Mac 上打开」次按钮并支持一键复制，桌面端隐藏', async () => {
    expect(css).toMatch(/\.download-copy-link\s*\{\s*display: none;/)
    expect(
      touchBlocks.some((block) =>
        /\.download-copy-link\s*\{[^}]*display: inline-flex;/.test(block),
      ),
    ).toBe(true)
    expect(host.querySelectorAll('#download .download-panel .btn-solid')).toHaveLength(1)
    const writeText = vi.fn().mockResolvedValue(undefined)
    Object.defineProperty(navigator, 'clipboard', {
      configurable: true,
      value: { writeText },
    })
    const copyBtn = host.querySelector<HTMLButtonElement>('.download-copy-link')
    expect(copyBtn?.textContent).toBe('复制链接，在 Mac 上打开')
    await act(async () => {
      copyBtn?.click()
      await Promise.resolve()
    })
    expect(writeText).toHaveBeenCalledWith(window.location.href)
    expect(copyBtn?.textContent).toBe('已复制链接')
  })

  it('触屏语言菜单按两列排列并使用站点语言链接', () => {
    expect(css).toMatch(/\.site-nav \.lang-menu\s*\{[^}]*grid-template-columns: repeat\(2,/)
    expect(host.querySelector('header select')).toBeNull()
    click('header button[aria-expanded]')
    click('header a[href="/ja"]')
    expect(document.cookie).toContain('umuo-lang=ja')
    expect(document.documentElement.dataset.locale).toBe('ja')
    expect(host.querySelector('header ul')).toBeNull()
  })
})

describe('已删除的页面', () => {
  it('页面上没有激活页的链接（旧地址由 Worker 回 404）', () => {
    expect(host.querySelector('a[href="/activate"]')).toBeNull()
  })
})

describe('性能、语义令牌与边界条件', () => {
  const css = readFileSync(join(import.meta.dirname, '../styles/app.css'), 'utf8')

  it('隐藏占位与非激活场景不运行动画，rise-in 不使用 blur 滤镜', () => {
    expect(css).toContain('.download-live .download-next-title')
    expect(css).toContain('.demo-scene[data-active] .demo-wave > span')
    expect(css).not.toContain('filter: blur(')
    expect(css).toMatch(/@media \(max-width: 859px\)[\s\S]*?\.download-ghost\s*\{\s*display: none;/)
  })

  it('状态标签、演示面板与浮窗使用主题语义令牌而非硬编码 rgb', () => {
    expect(css).toContain('--status-tag-border:')
    expect(css).toContain('--shadow-panel:')
    expect(css).toContain('--shadow-popover:')
    expect(css).toContain('border: 1px solid var(--status-tag-border);')
    expect(css).toContain('box-shadow: var(--shadow-panel);')
    expect(css).toContain('box-shadow: var(--shadow-popover);')
  })

  it('SOURCE_PUBLIC 关闭时不渲染不可点击的 GitHub Releases 退路文案', async () => {
    vi.resetModules()
    vi.doMock('../config', async (importOriginal) => {
      const original = await importOriginal<typeof import('../config')>()
      return { ...original, SOURCE_PUBLIC: false }
    })
    try {
      const [{ DownloadPanel }, { zhCn }] = await Promise.all([
        import('../components/DownloadButton'),
        import('../content/zh-cn'),
      ])
      const box = document.createElement('div')
      document.body.append(box)
      const privateRoot = createRoot(box)
      act(() => privateRoot.render(<DownloadPanel platform={zhCn.hero.platform} />))
      document.addEventListener('click', (event) => event.preventDefault(), { once: true })
      const btn = box.querySelector<HTMLAnchorElement>('a.btn-solid')
      act(() => btn?.click())
      expect(box.querySelector('.download-fallback')).toBeNull()
      expect(box.textContent).not.toContain('GitHub Releases')
      act(() => privateRoot.unmount())
      box.remove()
    } finally {
      vi.doUnmock('../config')
      vi.resetModules()
    }
  })
})

describe('支持者许可', () => {
  it('定价页写明价格与不解锁功能，购买按钮跳去收银台', async () => {
    act(() => root.unmount())
    window.history.replaceState(null, '', '/zh-cn/pricing')
    const assign = vi.spyOn(window.location, 'assign').mockImplementation(() => {})
    const fetchMock = vi
      .fn()
      .mockResolvedValue(new Response(JSON.stringify({ url: 'https://pay.example/x' })))
    vi.stubGlobal('fetch', fetchMock)
    root = createRoot(host)
    act(() => root.render(<App />))
    expect(host.querySelector('.price-spread')?.textContent).toContain('US$9')
    expect(host.querySelector('.price-spread')?.textContent).toContain('不额外解锁功能')
    await act(async () =>
      host.querySelector<HTMLButtonElement>('.support-line .btn-solid')?.click(),
    )
    expect(fetchMock.mock.calls[0]?.[0]).toBe('/api/checkout')
    expect(assign).toHaveBeenCalledWith('https://pay.example/x')
  })

  it('付完跳回 ?claim= 时把领取码从地址栏抹掉，轮询拿到密钥后显示', async () => {
    act(() => root.unmount())
    window.history.replaceState(null, '', '/en?claim=tok&utm_source=x')
    const fetchMock = vi
      .fn()
      .mockResolvedValueOnce(new Response(JSON.stringify({ status: 'pending' })))
      .mockResolvedValueOnce(
        new Response(JSON.stringify({ licenseKey: 'UMUO-AAAAA-BBBBB-CCCCC-DDDDD' })),
      )
    vi.stubGlobal('fetch', fetchMock)
    vi.useFakeTimers()
    try {
      root = createRoot(host)
      await act(async () => root.render(<App />))
      expect(window.location.search).toBe('?utm_source=x')
      expect(host.querySelector('.support-line')?.textContent).toContain('正在确认付款')
      await act(async () => vi.advanceTimersByTimeAsync(2000))
      expect(fetchMock).toHaveBeenLastCalledWith('/api/license/claim?claim=tok')
      expect(host.querySelector('.license-key code')?.textContent).toBe(
        'UMUO-AAAAA-BBBBB-CCCCC-DDDDD',
      )
    } finally {
      vi.useRealTimers()
    }
  })

  it('首页平时不显示支持者许可；定价页点购买，没配好时就地说明，不跳转', async () => {
    expect(host.querySelector('.support-line')?.textContent).toBe('')
    act(() => root.unmount())
    window.history.replaceState(null, '', '/pricing')
    root = createRoot(host)
    act(() => root.render(<App />))
    const fetchMock = vi.fn().mockResolvedValue(new Response(null, { status: 503 }))
    vi.stubGlobal('fetch', fetchMock)
    await act(async () => {
      host.querySelector<HTMLButtonElement>('.support-line button')?.click()
    })
    expect(fetchMock).toHaveBeenCalledWith(
      '/api/checkout',
      expect.objectContaining({ method: 'POST' }),
    )
    expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toEqual({ locale: 'zh-cn' })
    expect(host.querySelector('.support-line')?.textContent).toContain('支付暂未开放')
  })
})
