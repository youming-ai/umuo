import { verifyWebhook as sdkVerifyWebhook, WaffoPancake } from '@waffo/pancake-ts'
import type { Env, KvStore } from './env'
import { json } from './http'
import { LOCALES } from './locale'

/**
 * 许可证（Waffo Pancake 代收）。客户端试用 7 天后要激活才能继续用；试用与到期停用都由客户端判断，这里只管密钥与设备。
 *
 * 商业规则：US$9 一次买断（不含税，Waffo 按地区计税），最多 3 台 Mac 同时激活，可自行解绑换机；退款后许可证吊销。
 *
 * 没有账号系统：每次结账随机生成一个买家身份（`buyerIdentity`），凭证是付款成功后发出的许可证密钥。
 *
 * 1. `POST /api/checkout`：生成身份与「领取码」，用认证结账打开 Waffo 收银台；付完跳回 `/<locale>?claim=<领取码>`。
 * 2. `POST /api/waffo/webhook`：验签、核对店铺与环境、去重；`order.completed` 签发许可证并挂到领取码上，
 *    `refund.succeeded` 吊销。
 * 3. `GET /api/license/claim`：首页轮询领取码，拿到密钥（首次领取后 1 小时内可重复读，之后失效）。
 * 4. `POST /api/license/activate` / `deactivate`：登记与解绑设备。
 * 5. `POST /api/license/verify`：客户端定期校验本机的许可证状态。
 *
 * 为什么身份是随机的而不是从邮箱推导：结账会给这个身份签发 Waffo 的客户会话令牌，
 * 如果身份能由邮箱算出来，知道别人邮箱的人就能拿到别人的令牌。
 *
 * 许可证与索引里只存密钥的哈希；明文密钥只暂存在领取码上，读走后 1 小时（没人读则 7 天）随领取码过期。
 * 没配齐 Waffo 的变量与私钥时，结账与 webhook 回 503；其余接口只依赖 KV。
 *
 * KV 没有事务，所以设备列表单独存在 `dev:<身份>`：webhook 只写 `lic:`，激活与解绑只写 `dev:`，
 * 两边并发时激活不可能把 `revoked` 写回 `active`。剩下两个窗口：
 * - KV 传播延迟内（通常 1 分钟左右），刚退款的许可证可能仍激活成功或校验为 active，下次校验就会回 revoked。
 * - shortcut: 同一许可证的两台 Mac 在传播延迟内（最长约 1 分钟）先后激活或解绑，读改写会互相覆盖：可能多登记，
 *   也可能漏登记一台——那台下次校验会得到 not_activated 而停用，重新激活即可。出现这类投诉时换 Durable Object。
 */

/** 每个许可证最多同时激活的 Mac 数量 */
export const MAX_DEVICES = 3

/** 领取码与 webhook 去重记录的保留时长：够访客付完款回来，也够 Waffo 重试完 */
const CLAIM_TTL_SECONDS = 7 * 24 * 60 * 60
/** 首次领到密钥后，领取码还能再读多久（刷新页面用）；过了就失效，地址泄露也拿不到密钥 */
const CLAIM_REVEAL_WINDOW_MS = 60 * 60 * 1000
/** 设备 ID 与设备名的长度上限：二者都会进 KV、再原样回给客户端 */
const MAX_DEVICE_ID_LENGTH = 128
const MAX_DEVICE_NAME_LENGTH = 64
const RATE_WINDOW_SECONDS = 60
const MAX_EMAIL_LENGTH = 254
/**
 * 每个 IP 每分钟的次数：领取页每 2 秒轮询一次；激活与解绑是人手动点的，但要挡住批量试密钥的脚本。
 * verify 只计密钥无效的请求：同一公网 IP 后面可能有很多台 Mac 在定期校验，它们的密钥有效，不占配额。
 */
const LIMITS = { checkout: 5, claim: 60, activate: 20, deactivate: 20, verify: 20 } as const

/** 官网的九种语言 → Waffo 收银台的默认语言；fr / de 收银台不支持，不传，由 Waffo 自己推断 */
const CASHIER_LANGUAGE = {
  'zh-cn': 'zh-Hans',
  'zh-tw': 'zh-Hant-TW',
  en: 'en',
  ja: 'ja-JP',
  ko: 'ko-KR',
  es: 'es-MX',
  vi: 'vi-VN',
} as const
type CashierLanguage = (typeof CASHIER_LANGUAGE)[keyof typeof CASHIER_LANGUAGE]

export interface WaffoConfig {
  environment: 'test' | 'prod'
  merchantId: string
  privateKey: string
  storeId: string
  /** 许可证（US$9 一次买断）商品 ID */
  productId: string
}

/** 读 Waffo 配置；缺任何一项都返回 null，调用方回 503 而不是带着半套配置去收钱 */
export function waffoConfig(env: Env): WaffoConfig | null {
  const environment = env.WAFFO_ENV === 'prod' ? 'prod' : env.WAFFO_ENV === 'test' ? 'test' : null
  const { WAFFO_MERCHANT_ID, WAFFO_PRIVATE_KEY, WAFFO_STORE_ID, WAFFO_PRODUCT_LICENSE } = env
  if (!environment || !WAFFO_MERCHANT_ID || !WAFFO_PRIVATE_KEY || !WAFFO_STORE_ID) return null
  if (!WAFFO_PRODUCT_LICENSE) return null
  return {
    environment,
    merchantId: WAFFO_MERCHANT_ID,
    privateKey: WAFFO_PRIVATE_KEY,
    storeId: WAFFO_STORE_ID,
    productId: WAFFO_PRODUCT_LICENSE,
  }
}

/** SDK 里我们用到的那一小块。测试用假实现替身，不打网络 */
export interface WaffoClient {
  createCheckout(params: {
    productId: string
    buyerIdentity: string
    buyerEmail?: string
    language?: CashierLanguage
    successUrl: string
    metadata: Record<string, string>
  }): Promise<{ checkoutUrl: string }>
}

export function sdkClient(config: WaffoConfig): WaffoClient {
  const client = new WaffoPancake({ merchantId: config.merchantId, privateKey: config.privateKey })
  return {
    async createCheckout(params) {
      const result = await client.checkout.authenticated.create({ ...params, currency: 'USD' })
      return { checkoutUrl: result.checkoutUrl }
    },
  }
}

/** Webhook 事件里我们读的字段（SDK 的 WebhookEvent 结构上满足它） */
export interface BillingEvent {
  /** 投递记录 ID；同一订单的不同事件可能相同，**不能单独用来去重** */
  id: string
  /** 业务事件 ID；与 `eventType` 一起才唯一（Waffo 文档：按事件类型 + eventId 去重） */
  eventId: string
  eventType: string
  /** 事件发生时间（ISO 8601），重试不会改它；用来丢弃晚到的旧事件 */
  timestamp: string
  mode: string
  /** 签名密钥是平台级的（所有店铺共用），所以必须核对事件属于我们的店铺 */
  storeId: string
  data: {
    orderId: string
    merchantProvidedBuyerIdentity?: string
    orderMetadata?: Record<string, string>
  }
}

export type VerifyWebhook = (body: string, signature: string, config: WaffoConfig) => BillingEvent

const sdkVerify: VerifyWebhook = (body, signature, config) =>
  sdkVerifyWebhook(body, signature, { environment: config.environment }) as BillingEvent

export interface BillingDeps {
  client?: (config: WaffoConfig) => WaffoClient
  verify?: VerifyWebhook
  now?: () => Date
}

// ---------------------------------------------------------------- 身份与密钥

function base64url(bytes: Uint8Array): string {
  let binary = ''
  for (const byte of bytes) binary += String.fromCharCode(byte)
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

/** 每次结账一个新身份：不可由任何访客能提供的信息推导出来（见文件头） */
export function newBuyerIdentity(): string {
  return `u_${base64url(crypto.getRandomValues(new Uint8Array(18)))}`
}

/** Crockford Base32：去掉了 I / L / O / U，抄错一个字符的可能更小 */
const KEY_ALPHABET = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'

/** `UMUO-XXXXX-XXXXX-XXXXX-XXXXX`：20 个字符、100 位随机 */
export function newLicenseKey(): string {
  const chars = [...crypto.getRandomValues(new Uint8Array(20))].map((b) => KEY_ALPHABET[b & 31])
  const groups = [0, 5, 10, 15].map((start) => chars.slice(start, start + 5).join(''))
  return `UMUO-${groups.join('-')}`
}

/** 用户可能带着空格、小写或换行粘贴密钥；统一之后再算哈希 */
export function normalizeLicenseKey(raw: unknown): string | null {
  if (typeof raw !== 'string') return null
  const key = raw.trim().toUpperCase()
  return /^UMUO(-[0-9A-HJKMNP-TV-Z]{5}){4}$/.test(key) ? key : null
}

export async function licenseKeyHash(key: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(key))
  return base64url(new Uint8Array(digest))
}

/** 邮箱只用来预填收银台：形状上要求「有 @、域名里有 .、没有空白」，宁可放过也别误拒 */
export function normalizeEmail(raw: unknown): string | null {
  if (typeof raw !== 'string') return null
  const email = raw.trim().toLowerCase()
  if (!email || email.length > MAX_EMAIL_LENGTH) return null
  return /^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$/.test(email) ? email : null
}

/** 去掉控制字符与零宽字符后的非空串，超长截断；不是字符串或清洗后为空时返回 null */
function cleanText(raw: unknown, max: number): string | null {
  if (typeof raw !== 'string') return null
  const value = raw.replace(/[\p{Cc}\p{Cf}\p{Cs}]/gu, '').trim()
  // 按码点截断：把 emoji 切成半个代理对，客户端会解不出整段 JSON
  return value ? [...value].slice(0, max).join('') : null
}

/** 设备 ID 由客户端生成，只作比对用：超长直接拒绝（截断会让两台设备撞成同一个） */
function normalizeDeviceId(raw: unknown): string | null {
  const value = cleanText(raw, MAX_DEVICE_ID_LENGTH + 1)
  return value && value.length <= MAX_DEVICE_ID_LENGTH ? value : null
}

// ---------------------------------------------------------------- 记录

export interface ClaimRecord {
  status: 'pending' | 'ready'
  /** 这次结账的买家身份：付款事件的身份对得上，才把密钥交给这张领取码 */
  identity: string
  key?: string
  /** 第一次被读到密钥的时间（ISO 8601）；过了 CLAIM_REVEAL_WINDOW_MS 就不再给 */
  revealedAt?: string
}

export interface Device {
  deviceId: string
  deviceName: string
  /** 首次激活时间（ISO 8601）；同一设备重复激活不改它 */
  activatedAt: string
}

/** 许可证只有两种状态：有效，或因退款被吊销（吊销后不再回到有效） */
export interface LicenseRecord {
  identity: string
  orderId: string
  status: 'active' | 'revoked'
  /** 退款先于付款事件到达时，先记下一条没有密钥的吊销记录 */
  keyHash: string | null
  mode: string
  /** 最后一次被采纳的事件时间：比它旧的事件一律忽略 */
  lastEventAt: string
  updatedAt: string
}

const claimKey = (token: string) => `claim:${token}`
const licenseKey = (identity: string) => `lic:${identity}`
const devicesKey = (identity: string) => `dev:${identity}`
const orderIndex = (orderId: string) => `order:${orderId}`
const keyIndex = (hash: string) => `key:${hash}`
const deliveryKey = (event: BillingEvent) => `whk:${event.eventType}:${event.eventId}`

async function readJson<T>(store: KvStore, key: string): Promise<T | null> {
  const raw = await store.get(key)
  if (!raw) return null
  try {
    return JSON.parse(raw) as T
  } catch {
    return null
  }
}

/**
 * 每次计数都把 60 秒重新算起。KV 没有原子自增，并发请求可能读到同一个计数——这是「降低滥用」，不是硬性配额。
 * `cf-connecting-ip` 由 Cloudflare 覆写，客户端伪造不了。
 */
async function allowed(request: Request, env: Env, scope: keyof typeof LIMITS): Promise<boolean> {
  const key = `rl:${scope}:${request.headers.get('cf-connecting-ip') ?? 'unknown'}`
  const used = Number((await env.LICENSES.get(key)) ?? 0)
  if (!Number.isFinite(used) || used < 0) return true
  if (used >= LIMITS[scope]) return false
  try {
    await env.LICENSES.put(key, String(used + 1), { expirationTtl: RATE_WINDOW_SECONDS })
  } catch {
    // KV 同一个键每秒只能写一次，超出会抛错：少计一次，不能让正常请求失败
  }
  return true
}

// ---------------------------------------------------------------- 接口

async function readBody(request: Request): Promise<Record<string, unknown> | null> {
  try {
    const value: unknown = await request.json()
    return typeof value === 'object' && value !== null ? (value as Record<string, unknown>) : null
  } catch {
    return null
  }
}

const notConfigured = () => json({ ok: false, error: 'billing_not_configured' }, 503)
const rateLimited = () => json({ ok: false, error: 'rate_limited' }, 429)
const invalidRequest = () => json({ error: 'invalid_request' }, 400)
const invalidLicense = () => json({ error: 'invalid_license' }, 404)
const revoked = () => json({ error: 'revoked' }, 403)
function methodNotAllowed(allow: string): Response {
  const response = json({ ok: false, error: 'method_not_allowed' }, 405)
  response.headers.set('allow', allow)
  return response
}

/**
 * `POST /api/checkout` `{ email?, locale? }` → `{ url }`（前端跳转过去）。
 * 邮箱只用来预填收银台，可以不给；给了就必须像个邮箱。付完跳回 `/<locale>?claim=…`（没给语言则 `/?claim=…`）。
 */
export async function handleCheckout(
  request: Request,
  env: Env,
  deps: BillingDeps = {},
): Promise<Response> {
  if (request.method !== 'POST') return methodNotAllowed('POST')
  const config = waffoConfig(env)
  if (!config) return notConfigured()

  const body = await readBody(request)
  if (!body) return invalidRequest()
  const email = body.email === undefined || body.email === '' ? null : normalizeEmail(body.email)
  if (email === null && body.email !== undefined && body.email !== '') {
    return json({ error: 'invalid_email' }, 400)
  }
  // 九种语言都决定付完跳回哪种语言的首页；收银台语言只映射它支持的那几种
  const locale = (LOCALES as readonly unknown[]).includes(body.locale)
    ? (body.locale as string)
    : null
  const language = locale ? CASHIER_LANGUAGE[locale as keyof typeof CASHIER_LANGUAGE] : undefined
  if (!(await allowed(request, env, 'checkout'))) return rateLimited()

  const token = base64url(crypto.getRandomValues(new Uint8Array(24)))
  const identity = newBuyerIdentity()
  const claim: ClaimRecord = { status: 'pending', identity }
  await env.LICENSES.put(claimKey(token), JSON.stringify(claim), {
    expirationTtl: CLAIM_TTL_SECONDS,
  })

  const successUrl = new URL(locale ? `/${locale}` : '/', request.url)
  successUrl.searchParams.set('claim', token)
  try {
    const { checkoutUrl } = await (deps.client ?? sdkClient)(config).createCheckout({
      productId: config.productId,
      buyerIdentity: identity,
      ...(email ? { buyerEmail: email } : {}),
      ...(language ? { language } : {}),
      successUrl: successUrl.toString(),
      metadata: { claim: token },
    })
    return json({ url: checkoutUrl })
  } catch {
    // 不把 SDK 的错误细节回给浏览器：里面可能有商户 ID、商品 ID
    return json({ error: 'checkout_failed' }, 502)
  }
}

/** `POST /api/waffo/webhook`：必须读原始文本再验签，先解析 JSON 会让签名失效 */
export async function handleWebhook(
  request: Request,
  env: Env,
  deps: BillingDeps = {},
): Promise<Response> {
  if (request.method !== 'POST') return methodNotAllowed('POST')
  const config = waffoConfig(env)
  if (!config) return notConfigured()

  const body = await request.text()
  const signature = request.headers.get('x-waffo-signature') ?? ''
  let event: BillingEvent
  try {
    event = (deps.verify ?? sdkVerify)(body, signature, config)
  } catch {
    return json({ ok: false, error: 'invalid_signature' }, 401)
  }
  // 签名密钥是平台级的：别的店铺的合法事件也能验签通过，必须核对店铺
  if (event.storeId !== config.storeId) return json({ ok: true, ignored: 'store' })
  // 测试环境的事件不能改正式环境的许可证，反之亦然
  if (event.mode !== config.environment) return json({ ok: true, ignored: 'mode' })
  // Waffo 会重试投递；同一类型的同一事件只处理一次
  if (await env.LICENSES.get(deliveryKey(event))) return json({ ok: true, duplicate: true })

  await applyEvent(env.LICENSES, event, (deps.now ?? (() => new Date()))())
  await env.LICENSES.put(deliveryKey(event), '1', { expirationTtl: CLAIM_TTL_SECONDS })
  return json({ ok: true })
}

/**
 * 按买家身份更新许可证，守住三条规则：
 *
 * 1. `order.completed` 签发许可证；同一身份已有许可证时不再生成第二把密钥。身份与领取码对得上，才把密钥交给领取码。
 * 2. `refund.succeeded` 吊销许可证。吊销是终态；退款比付款先到时先记吊销，后到的付款事件因此不再签发。
 * 3. 比上次采纳的事件旧的一律忽略（重试与 KV 读旧都会让事件乱序到达）。
 *
 * 其他事件一律忽略。
 */
export async function applyEvent(store: KvStore, event: BillingEvent, now: Date) {
  const isPayment = event.eventType === 'order.completed'
  const isRefund = event.eventType === 'refund.succeeded'
  if (!isPayment && !isRefund) return

  const { data } = event
  const claimToken = data.orderMetadata?.claim
  const claim = claimToken ? await readJson<ClaimRecord>(store, claimKey(claimToken)) : null
  const identity =
    data.merchantProvidedBuyerIdentity ??
    claim?.identity ??
    (await store.get(orderIndex(data.orderId)))
  // 不是我们结账发起的订单（没有身份可对），不碰
  if (!identity) return
  await store.put(orderIndex(data.orderId), identity)

  const existing = await readJson<LicenseRecord>(store, licenseKey(identity))
  if (existing && Date.parse(event.timestamp) < Date.parse(existing.lastEventAt)) return

  const save = (record: LicenseRecord) => store.put(licenseKey(identity), JSON.stringify(record))

  if (isRefund) {
    if (existing && existing.orderId !== data.orderId) return
    await save({
      identity,
      orderId: data.orderId,
      status: 'revoked',
      keyHash: existing?.keyHash ?? null,
      mode: event.mode,
      lastEventAt: event.timestamp,
      updatedAt: now.toISOString(),
    })
    return
  }

  // 付款成功：已经有许可证（含已吊销的）就不再签发
  if (existing) return
  // 上次投递写到一半失败、Waffo 重试时，沿用已经交给领取码的那把密钥
  const key = (claim?.identity === identity && claim.key) || newLicenseKey()
  const keyHash = await licenseKeyHash(key)
  await store.put(keyIndex(keyHash), identity)
  // 许可证最后写：它一存在，重试就不再处理，密钥必须先已交到领取码上
  if (claimToken && claim && claim.identity === identity) {
    const ready: ClaimRecord = { ...claim, status: 'ready', key }
    await store.put(claimKey(claimToken), JSON.stringify(ready), {
      expirationTtl: CLAIM_TTL_SECONDS,
    })
  }
  await save({
    identity,
    orderId: data.orderId,
    status: 'active',
    keyHash,
    mode: event.mode,
    lastEventAt: event.timestamp,
    updatedAt: now.toISOString(),
  })
}

/**
 * `GET /api/license/claim?claim=<领取码>` → `{ licenseKey }`；付款结果还没到时 `{ status: 'pending' }`。
 * 第一次读到密钥后只再给 1 小时（够刷新页面），之后当作不存在。
 */
export async function handleClaim(
  request: Request,
  env: Env,
  deps: BillingDeps = {},
): Promise<Response> {
  if (request.method !== 'GET') return methodNotAllowed('GET')
  if (!(await allowed(request, env, 'claim'))) return rateLimited()
  const token = new URL(request.url).searchParams.get('claim') ?? ''
  const claim = token ? await readJson<ClaimRecord>(env.LICENSES, claimKey(token)) : null
  if (!claim) return json({ error: 'unknown_claim' }, 404)
  if (claim.status !== 'ready' || !claim.key) return json({ status: 'pending' })

  const now = (deps.now ?? (() => new Date()))()
  if (!claim.revealedAt) {
    const revealed: ClaimRecord = { ...claim, revealedAt: now.toISOString() }
    await env.LICENSES.put(claimKey(token), JSON.stringify(revealed), {
      expirationTtl: CLAIM_REVEAL_WINDOW_MS / 1000,
    })
  } else if (now.getTime() - Date.parse(claim.revealedAt) > CLAIM_REVEAL_WINDOW_MS) {
    return json({ error: 'unknown_claim' }, 404)
  }
  const response = json({ licenseKey: claim.key })
  response.headers.set('referrer-policy', 'no-referrer')
  return response
}

/** 密钥 → 许可证。只认记录里当前那把密钥的哈希 */
async function findLicense(env: Env, rawKey: unknown): Promise<LicenseRecord | null> {
  const key = normalizeLicenseKey(rawKey)
  if (!key) return null
  const hash = await licenseKeyHash(key)
  const identity = await env.LICENSES.get(keyIndex(hash))
  const record = identity ? await readJson<LicenseRecord>(env.LICENSES, licenseKey(identity)) : null
  return record?.keyHash === hash ? record : null
}

/** 还没激活过任何设备的许可证（含加回设备登记之前签发的）没有这条记录 */
const readDevices = async (env: Env, license: LicenseRecord): Promise<Device[]> =>
  (await readJson<Device[]>(env.LICENSES, devicesKey(license.identity))) ?? []

/** KV 同一个键每秒只能写一次：满 3 台时客户端解绑后会立刻激活本机，第二次写要等一等再试 */
async function saveDevices(env: Env, license: LicenseRecord, devices: Device[], retries = 2) {
  try {
    await env.LICENSES.put(devicesKey(license.identity), JSON.stringify(devices))
  } catch (error) {
    if (retries === 0) throw error
    await new Promise((resolve) => setTimeout(resolve, 1100))
    await saveDevices(env, license, devices, retries - 1)
  }
}

/**
 * `POST /api/license/activate` `{ licenseKey, deviceId, deviceName }`：登记本机。
 * - 200 `{ status: 'active', devices, maxDevices }`；同一 deviceId 重复激活是幂等的（只更新设备名）。
 * - 409 `{ error: 'device_limit', devices, maxDevices }`：已满 3 台，客户端据此让用户选一台解绑。
 * - 404 `{ error: 'invalid_license' }`；403 `{ error: 'revoked' }`（已退款）；400 `{ error: 'invalid_request' }`。
 */
export async function handleActivate(
  request: Request,
  env: Env,
  deps: BillingDeps = {},
): Promise<Response> {
  if (request.method !== 'POST') return methodNotAllowed('POST')
  const body = await readBody(request)
  const deviceId = normalizeDeviceId(body?.deviceId)
  const deviceName = cleanText(body?.deviceName, MAX_DEVICE_NAME_LENGTH)
  if (!body || !deviceId || !deviceName) return invalidRequest()
  if (!(await allowed(request, env, 'activate'))) return rateLimited()

  const license = await findLicense(env, body.licenseKey)
  if (!license) return invalidLicense()
  if (license.status !== 'active') return revoked()

  const current = await readDevices(env, license)
  const known = current.find((device) => device.deviceId === deviceId)
  if (!known && current.length >= MAX_DEVICES) {
    return json({ error: 'device_limit', devices: current, maxDevices: MAX_DEVICES }, 409)
  }
  const now = (deps.now ?? (() => new Date()))()
  const devices = known
    ? current.map((device) => (device === known ? { ...device, deviceName } : device))
    : [...current, { deviceId, deviceName, activatedAt: now.toISOString() }]
  if (known?.deviceName !== deviceName) await saveDevices(env, license, devices)
  return json({ status: 'active', devices, maxDevices: MAX_DEVICES })
}

/**
 * `POST /api/license/verify` `{ licenseKey, deviceId }` → 200 `{ status }`：
 * `active`（本机已激活）/ `revoked`（已退款）/ `not_activated`（密钥有效但本机不在列表里，
 * 例如在别的 Mac 上被解绑了）/ `invalid`（密钥不存在或格式不对）。
 */
export async function handleVerify(request: Request, env: Env): Promise<Response> {
  if (request.method !== 'POST') return methodNotAllowed('POST')
  const body = await readBody(request)
  const deviceId = normalizeDeviceId(body?.deviceId)
  if (!body || !deviceId) return invalidRequest()

  const license = await findLicense(env, body.licenseKey)
  if (!license) {
    return (await allowed(request, env, 'verify')) ? json({ status: 'invalid' }) : rateLimited()
  }
  if (license.status !== 'active') return json({ status: 'revoked' })
  const devices = await readDevices(env, license)
  const activated = devices.some((device) => device.deviceId === deviceId)
  return json({ status: activated ? 'active' : 'not_activated' })
}

/**
 * `POST /api/license/deactivate` `{ licenseKey, deviceId }` → 200 `{ devices, maxDevices }`；404 / 403 与激活一致。
 * 凭密钥可以解绑任一设备（换机时旧 Mac 可能已经不在手边）；解绑不存在的设备也回 200（幂等）。
 */
export async function handleDeactivate(request: Request, env: Env): Promise<Response> {
  if (request.method !== 'POST') return methodNotAllowed('POST')
  const body = await readBody(request)
  const deviceId = normalizeDeviceId(body?.deviceId)
  if (!body || !deviceId) return invalidRequest()
  if (!(await allowed(request, env, 'deactivate'))) return rateLimited()

  const license = await findLicense(env, body.licenseKey)
  if (!license) return invalidLicense()
  if (license.status !== 'active') return revoked()

  const current = await readDevices(env, license)
  const devices = current.filter((device) => device.deviceId !== deviceId)
  if (devices.length !== current.length) await saveDevices(env, license, devices)
  return json({ devices, maxDevices: MAX_DEVICES })
}
