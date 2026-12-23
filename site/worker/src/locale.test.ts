import { describe, expect, it } from 'vitest'
import {
  DEFAULT_LOCALE as WEB_DEFAULT_LOCALE,
  HTML_LANG as WEB_HTML_LANG,
  LOCALES as WEB_LOCALES,
  PAGES as WEB_PAGES,
} from '../../apps/web/src/config'
import { dispatch } from './dispatch'
import type { Env } from './env'
import { DEFAULT_LOCALE, HTML_LANG, LOCALES, PAGES, pickLocale } from './locale'

/** 假的静态资源：只有 /<locale>/ 返回写着语言名的 HTML，其余 404；记下被请求的路径 */
function fakeEnv(requested: string[] = []): Env {
  return {
    LICENSES: { get: async () => null, put: async () => {} },
    ASSETS: {
      async fetch(request) {
        const { pathname } = new URL(request.url)
        requested.push(pathname)
        const [locale, ...rest] = pathname.split('/').filter(Boolean)
        const known =
          pathname.endsWith('/') &&
          (LOCALES as readonly string[]).includes(locale ?? '') &&
          (rest.length === 0 ||
            (rest.length === 1 && ['pricing', 'terms', 'privacy'].includes(rest[0] ?? '')))
        if (!known) return new Response('not found', { status: 404 })
        return new Response(`<html data-locale="${locale}">`, {
          headers: { 'content-type': 'text/html; charset=utf-8' },
        })
      },
    },
  }
}

const request = (path: string, headers: Record<string, string> = {}) =>
  new Request(`https://umuo.app${path}`, { headers })

describe('按访客挑语言', () => {
  it('语言清单、默认语言与 <html lang> 映射都与官网一致', () => {
    expect([...LOCALES]).toEqual([...WEB_LOCALES])
    expect([...PAGES]).toEqual([...WEB_PAGES])
    expect(DEFAULT_LOCALE).toBe(WEB_DEFAULT_LOCALE)
    expect(HTML_LANG).toEqual(WEB_HTML_LANG)
  })

  it('cookie 优先，其次浏览器语言（按 q 值），最后简体中文', () => {
    expect(pickLocale(request('/', { cookie: 'a=1; umuo-lang=ja', 'accept-language': 'en' }))).toBe(
      'ja',
    )
    expect(pickLocale(request('/', { cookie: 'umuo-lang=xx', 'accept-language': 'ko-KR' }))).toBe(
      'ko',
    )
    expect(pickLocale(request('/', { 'accept-language': 'it;q=1, en-US;q=0.8, ja;q=0.9' }))).toBe(
      'ja',
    )
    expect(pickLocale(request('/', { 'accept-language': 'fr-CA,fr;q=0.9,en;q=0.8' }))).toBe('fr')
    expect(pickLocale(request('/', { 'accept-language': 'de-AT' }))).toBe('de')
    expect(pickLocale(request('/', { 'accept-language': 'es-419,es;q=0.9' }))).toBe('es')
    expect(pickLocale(request('/', { 'accept-language': 'vi-VN,vi;q=0.9' }))).toBe('vi')
    expect(pickLocale(request('/', { 'accept-language': 'zh-TW' }))).toBe('zh-tw')
    expect(pickLocale(request('/', { 'accept-language': 'zh-Hant-HK' }))).toBe('zh-tw')
    expect(pickLocale(request('/', { 'accept-language': 'zh-CN,zh;q=0.9' }))).toBe('zh-cn')
    expect(pickLocale(request('/', { 'accept-language': 'it, pt-BR' }))).toBe('zh-cn')
    expect(pickLocale(request('/'))).toBe('zh-cn')
  })
})

describe('首页地址', () => {
  it('/ 返回挑中语言的预渲染页，缓存按 Cookie 与 Accept-Language 区分', async () => {
    const requested: string[] = []
    const response = await dispatch(
      request('/', { 'accept-language': 'en-GB,en;q=0.9' }),
      fakeEnv(requested),
    )
    expect(response.status).toBe(200)
    expect(requested).toEqual(['/en/'])
    expect(await response.text()).toContain('data-locale="en"')
    expect(response.headers.get('vary')).toBe('Cookie, Accept-Language')
    expect(response.headers.get('content-language')).toBe('en')
  })

  it('/<locale> 固定那种语言：不看 cookie 与浏览器语言，也不写 cookie', async () => {
    const requested: string[] = []
    const response = await dispatch(
      request('/ko', { cookie: 'umuo-lang=ja', 'accept-language': 'en' }),
      fakeEnv(requested),
    )
    expect(response.status).toBe(200)
    expect(requested).toEqual(['/ko/'])
    expect(response.headers.get('content-language')).toBe('ko')
    expect(response.headers.get('vary')).toBeNull()
    expect(response.headers.get('set-cookie')).toBeNull()
  })

  it('/<locale>/ 与 /<locale>/<任意> 301 到 /<locale>，查询参数保留、不写 cookie', async () => {
    for (const path of ['/ko/', '/en/faq/', '/en/index.html']) {
      const response = await dispatch(request(path), fakeEnv())
      expect(response.status, path).toBe(301)
      expect(response.headers.get('location'), path).toBe(`https://umuo.app/${path.split('/')[1]}`)
      expect(response.headers.get('set-cookie'), path).toBeNull()
    }
    const tagged = await dispatch(request('/ja/?utm_source=x'), fakeEnv())
    expect(tagged.headers.get('location')).toBe('https://umuo.app/ja?utm_source=x')
  })

  it('/pricing 按访客挑语言，/<locale>/terms 固定语言；带斜杠的 301 到不带的', async () => {
    const requested: string[] = []
    const env = fakeEnv(requested)
    const auto = await dispatch(request('/pricing', { 'accept-language': 'en' }), env)
    expect(auto.status).toBe(200)
    expect(auto.headers.get('vary')).toBe('Cookie, Accept-Language')
    const fixed = await dispatch(request('/ja/terms', { cookie: 'umuo-lang=ko' }), env)
    expect(fixed.headers.get('content-language')).toBe('ja')
    expect(requested).toEqual(['/en/pricing/', '/ja/terms/'])
    for (const [from, to] of [
      ['/pricing/?a=1', '/pricing?a=1'],
      ['/en/terms/', '/en/terms'],
      ['/en/pricing/index.html', '/en/pricing'],
    ] as const) {
      const response = await dispatch(request(from), env)
      expect(response.status, from).toBe(301)
      expect(response.headers.get('location'), from).toBe(`https://umuo.app${to}`)
    }
  })

  it('已删除的 /activate 旧地址返回 404；带语言前缀的照通用规则 301 到那种语言', async () => {
    for (const path of ['/activate', '/activate/']) {
      const response = await dispatch(
        request(path, { cookie: 'umuo-lang=ja', accept: 'text/html' }),
        fakeEnv(),
      )
      expect(response.status, path).toBe(404)
      // 404 页按协商出的语言写 lang 与那句话
      const body = await response.text()
      expect(body, path).toContain('<html lang="ja">')
      expect(body, path).toContain('ページが見つかりません')
    }
    for (const path of ['/zh-cn/activate', '/en/activate/']) {
      const response = await dispatch(request(path), fakeEnv())
      expect(response.status, path).toBe(301)
      expect(response.headers.get('location'), path).toBe(`https://umuo.app/${path.split('/')[1]}`)
    }
  })

  it('/index.html 301 回 /，不留第二个首页地址', async () => {
    const response = await dispatch(request('/index.html?ref=a'), fakeEnv())
    expect(response.status).toBe(301)
    expect(response.headers.get('location')).toBe('https://umuo.app/?ref=a')
    expect(response.headers.get('set-cookie')).toBeNull()
  })

  it('挑中的语言页取不到时退回简体中文，都取不到返回 503', async () => {
    const requested: string[] = []
    const missingEn: Env = {
      ...fakeEnv(requested),
      ASSETS: {
        async fetch(req) {
          const { pathname } = new URL(req.url)
          requested.push(pathname)
          return pathname === '/en/'
            ? new Response('not found', { status: 404 })
            : new Response('<html data-locale="zh-cn">')
        },
      },
    }
    const fallback = await dispatch(request('/', { 'accept-language': 'en' }), missingEn)
    expect(fallback.status).toBe(200)
    expect(requested).toEqual(['/en/', '/zh-cn/'])
    expect(fallback.headers.get('content-language')).toBe('zh-cn')

    const broken: Env = {
      ...fakeEnv(),
      ASSETS: {
        fetch: async () => {
          throw new Error('binding down')
        },
      },
    }
    expect((await dispatch(request('/'), broken)).status).toBe(503)
  })

  it('不是语言前缀的未知路径仍然 404，默认简体中文、不用蓝色链接', async () => {
    const response = await dispatch(request('/english/'), fakeEnv())
    expect(response.status).toBe(404)
    const body = await response.text()
    expect(body).toContain('<html lang="zh-Hans">')
    expect(body).toContain('页面不存在')
    expect(body).not.toMatch(/#(0b57d0|9ecbff)/i)
    const en = await dispatch(request('/english/', { 'accept-language': 'en' }), fakeEnv())
    expect(await en.text()).toContain('<html lang="en">')
  })

  it('按协商语言转发 HEAD 和条件头，并保留 304', async () => {
    const visited: Request[] = []
    const env: Env = {
      ...fakeEnv(),
      ASSETS: {
        async fetch(req) {
          visited.push(req)
          if (new URL(req.url).pathname === '/en/') return new Response(null, { status: 404 })
          return new Response(null, { status: 304, headers: { etag: '"zh"' } })
        },
      },
    }
    const response = await dispatch(
      new Request('https://umuo.app/', {
        method: 'HEAD',
        headers: { 'accept-language': 'en', 'if-none-match': '"zh"' },
      }),
      env,
    )
    expect(visited.map((req) => [req.method, req.headers.get('if-none-match')])).toEqual([
      ['HEAD', '"zh"'],
      ['HEAD', '"zh"'],
    ])
    expect(response.status).toBe(304)
    expect(response.headers.get('content-language')).toBe('zh-cn')
    expect(response.body).toBeNull()
  })

  it('首页只认 GET / HEAD，其余方法 405 并给出 Allow', async () => {
    const requested: string[] = []
    const response = await dispatch(
      new Request('https://umuo.app/', { method: 'POST', body: 'x' }),
      fakeEnv(requested),
    )
    expect(response.status).toBe(405)
    expect(response.headers.get('allow')).toBe('GET, HEAD')
    expect(requested).toEqual([])
    const head = await dispatch(new Request('https://umuo.app/', { method: 'HEAD' }), fakeEnv())
    expect(head.status).toBe(200)
  })
})
