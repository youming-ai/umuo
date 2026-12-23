// @vitest-environment happy-dom

import { act } from 'react'
import { hydrateRoot, type Root } from 'react-dom/client'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { App } from '../App'
import { LOCALES } from '../config'
import { render } from '../entry-server'

declare global {
  var IS_REACT_ACT_ENVIRONMENT: boolean
}

const roots: Root[] = []

beforeEach(() => {
  globalThis.IS_REACT_ACT_ENVIRONMENT = true
  vi.stubGlobal('matchMedia', (query: string) => ({
    matches: false,
    media: query,
    addEventListener: () => {},
    removeEventListener: () => {},
  }))
  window.localStorage.clear()
  document.documentElement.dataset.theme = 'dark'
})

afterEach(() => {
  act(() => {
    for (const root of roots.splice(0)) root.unmount()
  })
  document.body.replaceChildren()
  vi.unstubAllGlobals()
})

describe('各语言的预渲染均可 hydrate', () => {
  for (const locale of LOCALES) {
    it(`${locale}：真实 SSR 与客户端结构一致`, async () => {
      window.history.replaceState(null, '', '/')
      // 线上由 Worker 返回的预渲染页在 <html> 上带着 data-locale
      document.documentElement.dataset.locale = locale
      const browserWindow = window
      let html: string
      // 用实际构建入口，并移除 window，确保测试走真正的 SSR 路由分支。
      vi.stubGlobal('window', undefined)
      try {
        html = render(locale, 'home')
      } finally {
        vi.stubGlobal('window', browserWindow)
      }
      const container = document.createElement('div')
      container.innerHTML = html
      document.body.append(container)
      expect(container.querySelectorAll('h1')).toHaveLength(1)
      // 首页只有一屏：main 里只有首屏
      expect(container.querySelectorAll('main > section')).toHaveLength(1)
      expect(container.querySelector('#download')).not.toBeNull()
      // 服务端未知访客主题，客户端主题不同也不得重建 DOM。
      document.documentElement.dataset.theme = 'light'
      const errors: unknown[][] = []
      const spy = vi.spyOn(console, 'error').mockImplementation((...args) => errors.push(args))
      try {
        await act(async () => {
          roots.push(hydrateRoot(container, <App />))
        })
      } finally {
        spy.mockRestore()
      }
      expect(errors).toEqual([])
      expect(document.querySelector('link[rel="canonical"]')?.getAttribute('href')).toBe(
        `https://umuo.app/${locale}`,
      )
      expect(document.querySelector('meta[name="twitter:card"]')?.getAttribute('content')).toBe(
        'summary',
      )
      expect(container.querySelector('header a.nav-brand')?.getAttribute('href')).toBe('/')
    })
  }

  for (const page of ['pricing', 'terms', 'privacy'] as const) {
    it(`/ja/${page} 与 /${page} 的预渲染 hydrate 零告警`, async () => {
      document.documentElement.dataset.locale = 'ja'
      const browserWindow = window
      vi.stubGlobal('window', undefined)
      let html: string
      try {
        html = render('ja', page)
      } finally {
        vi.stubGlobal('window', browserWindow)
      }
      for (const path of [`/${page}`, `/ja/${page}`]) {
        window.history.replaceState(null, '', path)
        const container = document.createElement('div')
        container.innerHTML = html
        document.body.append(container)
        const spy = vi.spyOn(console, 'error').mockImplementation(() => {})
        await act(async () => {
          roots.push(hydrateRoot(container, <App />))
        })
        expect(spy).not.toHaveBeenCalled()
        spy.mockRestore()
        expect(container.querySelectorAll('h1')).toHaveLength(1)
        expect(container.querySelector('#download')).toBeNull()
        expect(document.querySelector('link[rel="canonical"]')?.getAttribute('href')).toBe(
          `https://umuo.app/ja/${page}`,
        )
      }
    })
  }

  it('固定语言地址 /ja 下 hydrate 同样零告警，挂载后同步 Logo 链接与主题无障碍标签', async () => {
    window.history.replaceState(null, '', '/ja')
    document.documentElement.dataset.locale = 'ja'
    const browserWindow = window
    let html: string
    vi.stubGlobal('window', undefined)
    try {
      html = render('ja', 'home')
    } finally {
      vi.stubGlobal('window', browserWindow)
    }
    const container = document.createElement('div')
    container.innerHTML = html
    document.body.append(container)
    window.localStorage.setItem('umuo-theme', 'light')
    document.documentElement.dataset.theme = 'light'
    const errors: unknown[][] = []
    const spy = vi.spyOn(console, 'error').mockImplementation((...args) => errors.push(args))
    try {
      await act(async () => {
        roots.push(hydrateRoot(container, <App />))
      })
    } finally {
      spy.mockRestore()
    }
    expect(errors).toEqual([])
    expect(container.querySelector('header a.nav-brand')?.getAttribute('href')).toBe('/ja')
    expect(
      container.querySelector('header button[aria-label="ダークテーマに切り替え"]'),
    ).not.toBeNull()
  })
})
