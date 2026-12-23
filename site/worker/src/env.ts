/**
 * Worker 的绑定。
 *
 * 这里手写而不提交生成类型：生成物要么提交（会与 void.config.ts 漂移），
 * 要么每次构建前重跑（构建多一步、失败多一种）。绑定只有几个，手写更不容易出错。
 * 安装包在 GitHub Releases，Worker 只做跳转（见 releases.ts）。
 */

/** 静态资源绑定的最小可用子集：Worker 用它取各语言的预渲染页面 */
export interface AssetFetcher {
  fetch(request: Request): Promise<Response>
}

/**
 * KV 的最小可用子集，而不是 `KVNamespace` 本身：真实的 `KVNamespace` 结构上满足它，
 * 测试里用一个几行的假实现替身即可。
 */
export interface KvStore {
  get(key: string): Promise<string | null>
  put(key: string, value: string, options?: { expirationTtl?: number }): Promise<void>
}

export interface Env {
  /** 官网静态产物（Void 生成的 assets.binding） */
  ASSETS: AssetFetcher
  /** 许可证与已激活设备、结账领取码、webhook 去重与限流计数（KV namespace: umuo-licenses，见 billing.ts） */
  LICENSES: KvStore
  /**
   * Waffo Pancake 收费配置。`WAFFO_PRIVATE_KEY` 是远端 secret，其余是 void.config.ts 的 vars。
   * 缺任何一项，结账与 webhook 都回 503（见 `waffoConfig`）；领取、激活、校验与解绑只依赖 KV。
   */
  WAFFO_ENV?: string
  WAFFO_MERCHANT_ID?: string
  WAFFO_PRIVATE_KEY?: string
  WAFFO_STORE_ID?: string
  /** 许可证（US$9 一次买断）商品 ID */
  WAFFO_PRODUCT_LICENSE?: string
}
