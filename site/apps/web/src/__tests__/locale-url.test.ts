// @vitest-environment happy-dom

import { describe, expect, it } from 'vitest'
import { switchLocale } from '../lib/router'
import { headTags } from '../lib/seo'

describe('语言地址', () => {
  it('canonical 是 /<locale>，hreflang 列出各语言并以 / 作 x-default', () => {
    const head = headTags('ja')
    expect(head.canonical).toBe('https://umuo.app/ja')
    expect(head.meta).toContainEqual(['property', 'og:url', 'https://umuo.app/ja'])
    expect(head.alternates).toContainEqual(['zh-Hans', 'https://umuo.app/zh-cn'])
    expect(head.alternates).toContainEqual(['ja', 'https://umuo.app/ja'])
    expect(head.alternates.at(-1)).toEqual(['x-default', 'https://umuo.app/'])
  })

  it('定价与条款页各有自己的 canonical 与标题，切换语言留在本页', () => {
    const head = headTags('en', 'pricing')
    expect(head.title).toBe('Pricing — umuo')
    expect(head.canonical).toBe('https://umuo.app/en/pricing')
    expect(head.alternates.at(-1)).toEqual(['x-default', 'https://umuo.app/pricing'])
    window.history.replaceState(null, '', '/ja/terms')
    switchLocale('ko')
    expect(window.location.pathname).toBe('/ko/terms')
    window.history.replaceState(null, '', '/pricing')
    switchLocale('en')
    expect(window.location.pathname).toBe('/pricing')
  })

  it('在 /<locale> 上切换语言把地址换成新语言（保留查询参数），在 / 上地址不变', () => {
    window.history.replaceState(null, '', '/ja?utm_source=x')
    switchLocale('ko')
    expect(window.location.pathname + window.location.search).toBe('/ko?utm_source=x')
    window.history.replaceState(null, '', '/')
    switchLocale('en')
    expect(window.location.pathname).toBe('/')
    expect(document.documentElement.dataset.locale).toBe('en')
  })
})
