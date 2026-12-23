import { describe, expect, it, vi } from 'vitest'
import {
  type BillingDeps,
  type BillingEvent,
  type ClaimRecord,
  handleActivate,
  handleCheckout,
  handleClaim,
  handleDeactivate,
  handleVerify,
  handleWebhook,
  type LicenseRecord,
  licenseKeyHash,
  MAX_DEVICES,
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

const call = async (
  handler: (request: Request, env: Env, deps?: BillingDeps) => Promise<Response>,
  path: string,
  store: KvStore,
  body: unknown,
) => {
  const response = await handler(post(path, body), makeEnv(store), { now: verifyDeps.now })
  return { status: response.status, body: (await response.json()) as Record<string, unknown> }
}
const activate = (store: KvStore, licenseKey: string, deviceId: string, deviceName = 'Mac') =>
  call(handleActivate, '/api/license/activate', store, { licenseKey, deviceId, deviceName })
const verify = (store: KvStore, licenseKey: string, deviceId: string) =>
  call(handleVerify, '/api/license/verify', store, { licenseKey, deviceId })
const deactivate = (store: KvStore, licenseKey: string, deviceId: string) =>
  call(handleDeactivate, '/api/license/deactivate', store, { licenseKey, deviceId })

describe('waffoConfig', () => {
  it('缺任何一项都不算配好——宁可 503，也不带着半套配置去收钱', () => {
    const store = fakeStore().store
    expect(waffoConfig(makeEnv(store, {}))).toBeNull()
    expect(waffoConfig(makeEnv(store, { ...CONFIGURED, WAFFO_PRIVATE_KEY: '' }))).toBeNull()
    expect(waffoConfig(makeEnv(store, { ...CONFIGURED, WAFFO_PRODUCT_LICENSE: '' }))).toBeNull()
    expect(waffoConfig(makeEnv(store, { ...CONFIGURED, WAFFO_ENV: 'staging' }))).toBeNull()
  })

  it('配齐时给出许可证商品 ID', () => {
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
    expect((await activate(store, key, 'mac-1')).status).toBe(200)
  })

  it('退款吊销许可证：激活与解绑回 403，校验回 revoked；晚到的旧付款事件改不回来', async () => {
    const { store, entries } = fakeStore()
    const { token, identity } = await checkout(store)
    // 先造出一个时间更早的付款事件，再让它在退款之后重投
    const completed = paid(identity, token)
    await webhook(store, completed)
    const key = (JSON.parse(entries.get(`claim:${token}`) ?? '') as ClaimRecord).key as string
    expect((await activate(store, key, 'mac-1')).status).toBe(200)
    await webhook(
      store,
      event('refund.succeeded', {
        merchantProvidedBuyerIdentity: identity,
      }),
    )
    await webhook(store, { ...completed, eventId: 'PAY_retry' })
    const rejected = { status: 403, body: { error: 'revoked' } }
    expect(await activate(store, key, 'mac-1')).toEqual(rejected)
    expect(await deactivate(store, key, 'mac-1')).toEqual(rejected)
    expect((await verify(store, key, 'mac-1')).body).toEqual({ status: 'revoked' })
  })

  it('退款事件不带身份时按订单号找到许可证', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    await webhook(store, event('refund.succeeded', {}))
    expect((await activate(store, key, 'mac-1')).status).toBe(403)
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

describe('激活、校验与解绑', () => {
  it(`激活到第 ${MAX_DEVICES} 台都成功，第 4 台回 409 并带上已激活的设备`, async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    for (const [index, id] of ['mac-1', 'mac-2', 'mac-3'].entries()) {
      const result = await activate(store, key, id, `Mac ${index + 1}`)
      expect(result.status).toBe(200)
      expect(result.body).toMatchObject({ status: 'active', maxDevices: 3 })
      expect(result.body.devices).toHaveLength(index + 1)
    }
    const full = await activate(store, key, 'mac-4')
    expect(full.status).toBe(409)
    expect(full.body).toEqual({
      error: 'device_limit',
      maxDevices: 3,
      devices: ['mac-1', 'mac-2', 'mac-3'].map((deviceId, index) => ({
        deviceId,
        deviceName: `Mac ${index + 1}`,
        activatedAt: '2026-12-16T00:00:00.000Z',
      })),
    })
  })

  it('同一 deviceId 重复激活是幂等的：不占新名额，激活时间不变，设备名随之更新', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    await activate(store, key, 'mac-1', 'Old name')
    await activate(store, key, 'mac-2')
    await activate(store, key, 'mac-3')
    const again = await activate(store, key, 'mac-1', 'New name')
    expect(again.status).toBe(200)
    expect(again.body.devices).toHaveLength(3)
    expect((again.body.devices as Array<Record<string, string>>)[0]).toEqual({
      deviceId: 'mac-1',
      deviceName: 'New name',
      activatedAt: '2026-12-16T00:00:00.000Z',
    })
  })

  it('解绑任一设备后腾出名额，新设备可以激活；解绑不存在的设备也回 200', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    for (const id of ['mac-1', 'mac-2', 'mac-3']) await activate(store, key, id)
    const removed = await deactivate(store, key, 'mac-2')
    expect(removed.status).toBe(200)
    expect(removed.body.maxDevices).toBe(3)
    expect((removed.body.devices as Array<{ deviceId: string }>).map((d) => d.deviceId)).toEqual([
      'mac-1',
      'mac-3',
    ])
    expect((await verify(store, key, 'mac-2')).body).toEqual({ status: 'not_activated' })
    expect((await activate(store, key, 'mac-4')).status).toBe(200)
    expect((await deactivate(store, key, 'gone')).status).toBe(200)
  })

  it('verify 的四种状态：active / not_activated / revoked / invalid，都是 200', async () => {
    const { store, entries } = fakeStore()
    const { identity, key } = await purchase(store, entries)
    await activate(store, key, 'mac-1')
    expect(await verify(store, key, 'mac-1')).toEqual({ status: 200, body: { status: 'active' } })
    expect(await verify(store, key.toLowerCase(), 'mac-1')).toEqual({
      status: 200,
      body: { status: 'active' },
    })
    expect(await verify(store, key, 'mac-9')).toEqual({
      status: 200,
      body: { status: 'not_activated' },
    })
    for (const bad of [newLicenseKey(), 'x', undefined]) {
      expect(await verify(store, bad as string, 'mac-1')).toEqual({
        status: 200,
        body: { status: 'invalid' },
      })
    }
    await webhook(store, event('refund.succeeded', { merchantProvidedBuyerIdentity: identity }))
    expect(await verify(store, key, 'mac-1')).toEqual({ status: 200, body: { status: 'revoked' } })
  })

  it('无效密钥：激活与解绑回 404 invalid_license', async () => {
    const { store } = fakeStore()
    for (const key of [newLicenseKey(), 'x']) {
      expect(await activate(store, key, 'mac-1')).toEqual({
        status: 404,
        body: { error: 'invalid_license' },
      })
      expect(await deactivate(store, key, 'mac-1')).toEqual({
        status: 404,
        body: { error: 'invalid_license' },
      })
    }
  })

  it('缺 deviceId / deviceName 回 400；设备名去掉控制字符并截断，超长的 deviceId 拒绝', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    const bad = [
      { licenseKey: key, deviceName: 'Mac' },
      { licenseKey: key, deviceId: 'mac-1' },
      { licenseKey: key, deviceId: 'mac-1', deviceName: '\u0000​' },
      { licenseKey: key, deviceId: 'x'.repeat(129), deviceName: 'Mac' },
    ]
    for (const body of bad) {
      expect((await call(handleActivate, '/api/license/activate', store, body)).status).toBe(400)
    }
    expect(
      (await call(handleVerify, '/api/license/verify', store, { licenseKey: key })).status,
    ).toBe(400)
    const ok = await activate(store, key, 'mac-1', `Ada\n的 MacBook${'!'.repeat(100)}`)
    const [device] = ok.body.devices as Array<{ deviceName: string }>
    expect(device?.deviceName).toMatch(/^Ada的 MacBook!+$/)
    expect(device?.deviceName.length).toBe(64)
  })

  it('设备名按码点截断，不会把 emoji 切成半个', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    const { body } = await activate(store, key, 'mac-1', `${'a'.repeat(63)}😀😀`)
    expect(body.devices).toMatchObject([{ deviceName: `${'a'.repeat(63)}😀` }])
  })

  it('没有设备记录的已有许可证按空列表处理：verify 回 not_activated，可以直接激活', async () => {
    const { store, entries } = fakeStore()
    const { identity, key } = await purchase(store, entries)
    expect(entries.has(`dev:${identity}`)).toBe(false)
    expect((await verify(store, key, 'mac-1')).body).toEqual({ status: 'not_activated' })
    expect(await deactivate(store, key, 'mac-1')).toEqual({
      status: 200,
      body: { devices: [], maxDevices: 3 },
    })
    expect((await activate(store, key, 'mac-1')).body.devices).toHaveLength(1)
  })

  it.each([
    ['激活', (store: KvStore, key: string) => activate(store, key, 'mac-2')],
    ['解绑', (store: KvStore, key: string) => deactivate(store, key, 'mac-1')],
  ])('%s途中到达的退款不会被写回 active', async (_name, update) => {
    const { store, entries } = fakeStore()
    const { identity, key } = await purchase(store, entries)
    await activate(store, key, 'mac-1')
    // 读完许可证（还是 active）、写设备之前，退款 webhook 先落库
    let refunded = false
    const racing: KvStore = {
      get: store.get,
      async put(name, value) {
        if (name.startsWith('dev:')) {
          refunded = true
          await webhook(
            store,
            event('refund.succeeded', { merchantProvidedBuyerIdentity: identity }),
          )
        }
        await store.put(name, value)
      },
    }
    expect((await update(racing, key)).status).toBe(200)
    expect(refunded).toBe(true)
    expect((JSON.parse(entries.get(`lic:${identity}`) ?? '') as LicenseRecord).status).toBe(
      'revoked',
    )
    expect((await verify(store, key, 'mac-1')).body).toEqual({ status: 'revoked' })
  })

  it('签发途中写入失败：Waffo 重试后密钥仍能领到，并且能激活', async () => {
    const { store, entries } = fakeStore()
    const { token, identity } = await checkout(store)
    let fail = true
    const flaky: KvStore = {
      get: store.get,
      async put(key, value) {
        if (fail && key.startsWith('lic:')) throw new Error('KV PUT 500')
        await store.put(key, value)
      },
    }
    await expect(webhook(flaky, paid(identity, token))).rejects.toThrow()
    const read = () =>
      (JSON.parse(entries.get(`claim:${token}`) ?? '') as ClaimRecord).key as string
    const first = read()
    fail = false
    await webhook(flaky, paid(identity, token))
    expect(read()).toBe(first)
    expect((await activate(store, first, 'mac-1')).status).toBe(200)
  })

  it('KV 同一个键每秒只能写一次：解绑后立刻激活会等一等再写，不会失败', async () => {
    vi.useFakeTimers()
    try {
      const { store, entries } = fakeStore()
      const lastPut = new Map<string, number>()
      const limited: KvStore = {
        get: store.get,
        async put(key, value) {
          if (Date.now() - (lastPut.get(key) ?? -Infinity) < 1000) throw new Error('KV PUT 429')
          lastPut.set(key, Date.now())
          await store.put(key, value)
        },
      }
      const { key } = await purchase(store, entries)
      for (const id of ['mac-1', 'mac-2', 'mac-3']) {
        expect((await activate(limited, key, id)).status).toBe(200)
        await vi.advanceTimersByTimeAsync(1100)
      }
      expect((await deactivate(limited, key, 'mac-1')).status).toBe(200)
      const retried = activate(limited, key, 'mac-4')
      await vi.advanceTimersByTimeAsync(2500)
      expect((await retried).status).toBe(200)
      expect((await verify(limited, key, 'mac-4')).body).toEqual({ status: 'active' })
    } finally {
      vi.useRealTimers()
    }
  })

  it('verify：同一 IP 后面的有效密钥不占配额；批量试无效密钥回 429', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    await activate(store, key, 'mac-1')
    for (let i = 0; i < 200; i++) expect((await verify(store, key, 'mac-1')).status).toBe(200)
    for (let i = 0; i < 20; i++) {
      expect((await verify(store, newLicenseKey(), 'mac-1')).body).toEqual({ status: 'invalid' })
    }
    expect((await verify(store, newLicenseKey(), 'mac-1')).status).toBe(429)
  })

  it.each([
    ['激活', activate],
    ['解绑', deactivate],
  ])('%s被同一 IP 刷太多次时回 429（挡住批量试密钥）', async (_name, attempt) => {
    const { store } = fakeStore()
    for (let i = 0; i < 20; i++) {
      expect((await attempt(store, newLicenseKey(), 'mac-1')).status).toBe(404)
    }
    expect((await attempt(store, newLicenseKey(), 'mac-1')).status).toBe(429)
  })

  it('没配 Waffo 也能激活、校验与解绑（只依赖 KV）；路由经 dispatch 接上', async () => {
    const { store, entries } = fakeStore()
    const { key } = await purchase(store, entries)
    const body = { licenseKey: key, deviceId: 'mac-1', deviceName: 'Mac' }
    const statuses: unknown[] = []
    for (const action of ['activate', 'verify', 'deactivate']) {
      const response = await dispatch(post(`/api/license/${action}`, body), makeEnv(store, {}))
      expect(response.status).toBe(200)
      statuses.push(((await response.json()) as { status?: string }).status)
    }
    expect(statuses).toEqual(['active', 'active', undefined])
    const checkoutResponse = await dispatch(post('/api/checkout', {}), makeEnv(store, {}))
    expect(checkoutResponse.status).toBe(503)
  })
})
