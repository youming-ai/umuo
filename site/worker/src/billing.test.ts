import { describe, expect, it } from 'vitest'
import {
  type BillingDeps,
  type BillingEvent,
  type ClaimRecord,
  handleActivate,
  handleCheckout,
  handleClaim,
  handleWebhook,
  type LicenseRecord,
  licenseKeyHash,
  newBuyerIdentity,
  newLicenseKey,
  normalizeLicenseKey,
  type WaffoClient,
  waffoConfig,
} from './billing'
import { dispatch } from './dispatch'
import type { Env, KvStore } from './env'

/** 假 KV：只实现两个方法 */
function fakeStore() {
  const entries = new Map<string, string>()
  const store: KvStore = {
    async get(key) {
      return entries.get(key) ?? null
    },
    async put(key, value) {
      entries.set(key, value)
    },
  }
  return { store, entries }
}

const STORE_ID = 'STO_3x7Kp9QwZr2Lm8NvB4tYcd'
const CONFIGURED = {
  WAFFO_ENV: 'test',
  WAFFO_MERCHANT_ID: 'MER_3x7Kp9QwZr2Lm8NvB4tYcd',
  WAFFO_PRIVATE_KEY: '-----BEGIN PRIVATE KEY-----',
  WAFFO_STORE_ID: STORE_ID,
  WAFFO_PRODUCT_LICENSE: 'PROD_license',
}

function makeEnv(store: KvStore, waffo: Partial<Env> = CONFIGURED): Env {
  return {
    ASSETS: { fetch: async () => new Response(null, { status: 404 }) },
    LICENSES: store,
    ...waffo,
  }
}

/** 假 Waffo：记下收到的参数，返回固定链接；不打网络 */
function fakeClient() {
  const calls: { checkout: Array<Record<string, unknown>> } = { checkout: [] }
  const client: WaffoClient = {
    async createCheckout(params) {
      calls.checkout.push(params)
      return { checkoutUrl: 'https://pancake.waffo.ai/checkout#token=t' }
    },
  }
  return { deps: { client: () => client } satisfies BillingDeps, calls }
}

const post = (path: string, body: unknown, headers: Record<string, string> = {}) =>
  new Request(`https://umuo.app${path}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'cf-connecting-ip': '203.0.113.7', ...headers },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  })

/**
 * 按 Waffo 文档的形状造事件：一次性商品付款成功是 `order.completed`（eventId 是付款号），
 * 退款是 `refund.succeeded`（eventId 是退款号）。同一订单的两个事件 `id` 可能相同——不能只按 id 去重。
 */
let clock = Date.parse('2026-12-16T00:00:00Z')
function event(
  eventType: string,
  data: Partial<BillingEvent['data']>,
  extra: Partial<BillingEvent> = {},
): BillingEvent {
  const orderId = data.orderId ?? 'ORD_1'
  clock += 60_000
  return {
    id: orderId,
    eventId: eventType === 'refund.succeeded' ? `REF_${clock}` : `PAY_${clock}`,
    eventType,
    timestamp: new Date(clock).toISOString(),
    mode: 'test',
    storeId: STORE_ID,
    ...extra,
    data: { orderId, ...data },
  }
}

/** 假验签：签名必须是 "ok"，事件由 body 直接给出 */
const verifyDeps: BillingDeps = {
  verify(body, signature) {
    if (signature !== 'ok') throw new Error('bad signature')
    return JSON.parse(body) as BillingEvent
  },
  now: () => new Date('2026-12-16T00:00:00Z'),
}

const webhook = (store: KvStore, e: BillingEvent, signature = 'ok') =>
  handleWebhook(
    post('/api/waffo/webhook', e, { 'x-waffo-signature': signature }),
    makeEnv(store),
    verifyDeps,
  )

const claimRequest = (token: string) =>
  new Request(`https://umuo.app/api/license/claim?claim=${token}`, {
    headers: { 'cf-connecting-ip': '203.0.113.7' },
  })

/** 走一遍结账，返回领取码与这次结账的身份 */
async function checkout(store: KvStore) {
  const { deps, calls } = fakeClient()
  await handleCheckout(
    post('/api/checkout', { email: 'ada@example.com', locale: 'en' }),
    makeEnv(store),
    deps,
  )
  const params = calls.checkout[0] as { buyerIdentity: string; metadata: Record<string, string> }
  return { token: params.metadata.claim as string, identity: params.buyerIdentity }
}

const paid = (identity: string, token: string, orderId = 'ORD_1') =>
  event('order.completed', {
    orderId,
    merchantProvidedBuyerIdentity: identity,
    orderMetadata: { claim: token },
  })

/** 结账 + 付款成功，返回密钥 */
async function purchase(store: KvStore, entries: Map<string, string>) {
  const { token, identity } = await checkout(store)
  await webhook(store, paid(identity, token))
  const key = (JSON.parse(entries.get(`claim:${token}`) ?? '') as ClaimRecord).key as string
  return { token, identity, key }
}

const activate = async (store: KvStore, licenseKey: unknown) => {
  const response = await handleActivate(
    post('/api/license/activate', { licenseKey }),
    makeEnv(store),
  )
  return { status: response.status, body: (await response.json()) as Record<string, unknown> }
}

describe('waffoConfig', () => {
  it('缺任何一项都不算配好——宁可 503，也不带着半套配置去收钱', () => {
    const store = fakeStore().store
    expect(waffoConfig(makeEnv(store, {}))).toBeNull()
    expect(waffoConfig(makeEnv(store, { ...CONFIGURED, WAFFO_PRIVATE_KEY: '' }))).toBeNull()
    expect(waffoConfig(makeEnv(store, { ...CONFIGURED, WAFFO_PRODUCT_LICENSE: '' }))).toBeNull()
    expect(waffoConfig(makeEnv(store, { ...CONFIGURED, WAFFO_ENV: 'staging' }))).toBeNull()
  })

  it('配齐时给出支持者许可商品 ID', () => {
    expect(waffoConfig(makeEnv(fakeStore().store))?.productId).toBe('PROD_license')
  })
})

describe('身份与密钥', () => {
  it('密钥格式固定、可以原样校验回来；粘贴时的空白与小写不影响', () => {
    const key = newLicenseKey()
    expect(key).toMatch(/^UMUO(-[0-9A-Z]{5}){4}$/)
    expect(normalizeLicenseKey(`  ${key.toLowerCase()}\n`)).toBe(key)
  })

  it('不认含 I / L / O / U 的串——这些字符不在字母表里，多半是抄错了', () => {
    expect(normalizeLicenseKey('UMUO-IIIII-00000-00000-00000')).toBeNull()
    expect(normalizeLicenseKey(42)).toBeNull()
  })

  it('每次结账的买家身份都是随机的，同一个邮箱也不相同（防止凭邮箱冒领他人的会话）', async () => {
    const { store } = fakeStore()
    const { deps, calls } = fakeClient()
    const body = { email: 'ada@example.com', locale: 'en' }
    await handleCheckout(post('/api/checkout', body), makeEnv(store), deps)
    await handleCheckout(post('/api/checkout', body), makeEnv(store), deps)
    const [first, second] = calls.checkout.map((params) => params.buyerIdentity)
    expect(first).not.toBe(second)
    expect(newBuyerIdentity()).toMatch(/^u_[\w-]{24}$/)
  })
})

describe('POST /api/checkout', () => {
  it('没配 Waffo（含正式环境还没建买断商品）时回 503', async () => {
    const { WAFFO_PRODUCT_LICENSE: _, ...withoutProduct } = CONFIGURED
    for (const waffo of [{}, withoutProduct]) {
      const response = await handleCheckout(
        post('/api/checkout', { email: 'ada@example.com', locale: 'en' }),
        makeEnv(fakeStore().store, waffo),
      )
      expect(response.status).toBe(503)
    }
  })

  it('请求体不是 JSON 对象、或给了不像邮箱的邮箱时回 400，不碰 Waffo', async () => {
    const { store } = fakeStore()
    const { deps, calls } = fakeClient()
    const env = makeEnv(store)
    for (const body of ['nope', { email: 'x' }, { email: 42 }]) {
      expect((await handleCheckout(post('/api/checkout', body), env, deps)).status).toBe(400)
    }
    expect(calls.checkout).toHaveLength(0)
  })

  it('返回 { url }；领取码记下这次的身份，付完跳回该语言首页；邮箱只用来预填，语言映射到收银台', async () => {
    const { store, entries } = fakeStore()
    const { deps, calls } = fakeClient()
    const response = await handleCheckout(
      post('/api/checkout', { email: ' Ada@Example.com ', locale: 'zh-tw' }),
      makeEnv(store),
      deps,
    )
    expect(await response.json()).toEqual({ url: 'https://pancake.waffo.ai/checkout#token=t' })
    const params = calls.checkout[0] as Record<string, unknown>
    const token = (params.metadata as Record<string, string>).claim
    expect(params).toEqual({
      productId: 'PROD_license',
      buyerIdentity: expect.stringMatching(/^u_/),
      buyerEmail: 'ada@example.com',
      language: 'zh-Hant-TW',
      successUrl: `https://umuo.app/zh-tw?claim=${token}`,
      metadata: { claim: token },
    })
    expect(JSON.parse(entries.get(`claim:${token}`) ?? '')).toEqual({
      status: 'pending',
      identity: params.buyerIdentity,
    })
  })

  it('邮箱可以不给（收银台自己会收），未知语言就交给 Waffo 自己推断', async () => {
    const { deps, calls } = fakeClient()
    const response = await handleCheckout(
      post('/api/checkout', { locale: 'fr' }),
      makeEnv(fakeStore().store),
      deps,
    )
    expect(response.status).toBe(200)
    expect(calls.checkout[0]).not.toHaveProperty('buyerEmail')
    expect(calls.checkout[0]).not.toHaveProperty('language')
  })

  it('Waffo 出错时回 502，不把错误细节交给浏览器', async () => {
    const deps: BillingDeps = {
      client: () => ({
        createCheckout: async () => {
          throw new Error('MER_secret PROD_secret')
        },
      }),
    }
    const response = await handleCheckout(
      post('/api/checkout', { email: 'ada@example.com' }),
      makeEnv(fakeStore().store),
      deps,
    )
    expect(response.status).toBe(502)
    expect(await response.text()).not.toContain('secret')
  })
})

describe('POST /api/waffo/webhook', () => {
  it('签名不对回 401，什么都不写', async () => {
    const { store, entries } = fakeStore()
    expect((await webhook(store, paid('u_x', 'c'), 'bad')).status).toBe(401)
    expect(entries.size).toBe(0)
  })

  it('别的店铺的事件（签名同样合法：密钥是平台级的）直接忽略，抢不走领取码', async () => {
    const { store, entries } = fakeStore()
    const { token } = await checkout(store)
    const foreign = { ...paid('u_attacker', token), storeId: 'STO_someoneElse0000000000' }
    expect(await (await webhook(store, foreign)).json()).toMatchObject({ ignored: 'store' })
    expect(JSON.parse(entries.get(`claim:${token}`) ?? '').status).toBe('pending')
  })

  it('本店铺的事件，身份对不上领取码时也不交出密钥', async () => {
    const { store, entries } = fakeStore()
    const { token } = await checkout(store)
    await webhook(store, paid('u_someoneElse', token))
    expect(JSON.parse(entries.get(`claim:${token}`) ?? '').status).toBe('pending')
  })

  it('另一个环境的事件直接忽略', async () => {
    const { store, entries } = fakeStore()
    await webhook(store, { ...paid('u_x', 'c'), mode: 'prod' })
    expect(entries.size).toBe(0)
  })

  it('付款成功：签发许可证、挂到领取码上；KV 里只有密钥的哈希', async () => {
    const { store, entries } = fakeStore()
    const { identity, key } = await purchase(store, entries)
    expect(normalizeLicenseKey(key)).toBe(key)
    expect(entries.get(`key:${await licenseKeyHash(key)}`)).toBe(identity)
    const record = JSON.parse(entries.get(`lic:${identity}`) ?? '') as LicenseRecord
    expect(record).toMatchObject({ status: 'active', orderId: 'ORD_1' })
    expect(entries.get(`lic:${identity}`)).not.toContain(key)
  })

  it('同一事件重试时不再处理（不会生成第二把密钥）', async () => {
    const { store, entries } = fakeStore()
    const { token, identity } = await checkout(store)
    const completed = paid(identity, token)
    await webhook(store, completed)
    const first = entries.get(`claim:${token}`)
    expect(await (await webhook(store, completed)).json()).toMatchObject({ duplicate: true })
    expect(entries.get(`claim:${token}`)).toBe(first)
  })

  it('同一订单再来一条不同 eventId 的付款事件，也不会换掉已发出的密钥', async () => {
    const { store, entries } = fakeStore()
    const { token, identity, key } = await purchase(store, entries)
    await webhook(store, paid(identity, token))
    expect((JSON.parse(entries.get(`claim:${token}`) ?? '') as ClaimRecord).key).toBe(key)
    expect((await activate(store, key)).status).toBe(200)
  })

  it('退款吊销许可证：激活回 403；晚到的旧付款事件改不回来', async () => {
    const { store, entries } = fakeStore()
    const { token, identity } = await checkout(store)
    // 先造出一个时间更早的付款事件，再让它在退款之后重投
    const completed = paid(identity, token)
    await webhook(store, completed)
    const key = (JSON.parse(entries.get(`claim:${token}`) ?? '') as ClaimRecord).key as string
    expect(await activate(store, key)).toEqual({ status: 200, body: { status: 'active' } })
    await webhook(
      store,
      event('refund.succeeded', {
        merchantProvidedBuyerIdentity: identity,
      }),
    )
    await webhook(store, { ...completed, eventId: 'PAY_retry' })
    expect(await activate(store, key)).toEqual({ status: 403, body: { error: 'revoked' } })
  })

  it('退款事件不带身份时按订单号找到许可证', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    await webhook(store, event('refund.succeeded', {}))
    expect((await activate(store, key)).status).toBe(403)
  })

  it('退款比付款先到：先记吊销，后到的付款事件不再签发密钥', async () => {
    const { store, entries } = fakeStore()
    const { token, identity } = await checkout(store)
    const completed = paid(identity, token)
    await webhook(store, event('refund.succeeded', { merchantProvidedBuyerIdentity: identity }))
    await webhook(store, completed)
    expect(JSON.parse(entries.get(`claim:${token}`) ?? '').status).toBe('pending')
    expect(JSON.parse(entries.get(`lic:${identity}`) ?? '').status).toBe('revoked')
  })

  it('订阅类事件与找不到身份的订单都不碰', async () => {
    const { store, entries } = fakeStore()
    const { token, identity } = await checkout(store)
    await webhook(
      store,
      event('subscription.activated', {
        merchantProvidedBuyerIdentity: identity,
        orderMetadata: { claim: token },
      }),
    )
    await webhook(store, event('order.completed', { orderId: 'ORD_unknown' }))
    expect([...entries.keys()].some((key) => key.startsWith('lic:'))).toBe(false)
  })
})

describe('GET /api/license/claim', () => {
  it('首次领到后 1 小时内可重复读（刷新页面），之后失效', async () => {
    const { store, entries } = fakeStore()
    const { token, key } = await purchase(store, entries)
    const read = (now: string) =>
      handleClaim(claimRequest(token), makeEnv(store), { now: () => new Date(now) })
    expect(await (await read('2026-12-16T00:00:00Z')).json()).toEqual({ licenseKey: key })
    expect(await (await read('2026-12-16T00:59:00Z')).json()).toEqual({ licenseKey: key })
    const expired = await read('2026-12-16T01:01:00Z')
    expect(expired.status).toBe(404)
    expect(await expired.json()).toEqual({ error: 'unknown_claim' })
  })

  it('付款前是 pending，未知的回 404', async () => {
    const { store, entries } = fakeStore()
    entries.set('claim:waiting', JSON.stringify({ status: 'pending', identity: 'u_x' }))
    const env = makeEnv(store)
    expect(await (await handleClaim(claimRequest('waiting'), env)).json()).toEqual({
      status: 'pending',
    })
    expect((await handleClaim(claimRequest('nope'), env)).status).toBe(404)
  })
})

describe('POST /api/license/activate', () => {
  it('粘贴时的空白与小写不影响；未知或格式不对的密钥回 404，不是 JSON 对象回 400', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    expect(await activate(store, ` ${key.toLowerCase()}\n`)).toEqual({
      status: 200,
      body: { status: 'active' },
    })
    expect((await activate(store, newLicenseKey())).body).toEqual({ error: 'invalid_license' })
    expect((await activate(store, 'nope')).status).toBe(404)
    const bad = await handleActivate(post('/api/license/activate', 'not json'), makeEnv(store))
    expect(bad.status).toBe(400)
  })

  it('同一 IP 刷太多次时回 429（挡住批量试密钥）', async () => {
    const { store } = fakeStore()
    const statuses: number[] = []
    for (let i = 0; i < 21; i++) statuses.push((await activate(store, newLicenseKey())).status)
    expect(statuses.at(-1)).toBe(429)
    expect(statuses.slice(0, 20).every((status) => status === 404)).toBe(true)
  })

  it('没配 Waffo 也能激活与领取（只依赖 KV）；路由经 dispatch 接上', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    const response = await dispatch(
      post('/api/license/activate', { licenseKey: key }),
      makeEnv(store, {}),
    )
    expect(response.status).toBe(200)
    const checkoutResponse = await dispatch(post('/api/checkout', {}), makeEnv(store, {}))
    expect(checkoutResponse.status).toBe(503)
  })
})
