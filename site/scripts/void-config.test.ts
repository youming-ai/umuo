import base from '../void.config'

describe('Void', () => {
  it('正式配置保留域名、现有绑定与访问开关', () => {
    expect(base.cloudflare).toMatchObject({
      name: 'umuo',
      routes: [{ pattern: 'umuo.app', custom_domain: true }],
      workers_dev: false,
      preview_urls: false,
      version_metadata: { binding: 'VERSION_METADATA' },
    })
    // 只绑定支持者许可的 KV；安装包（R2）已下线
    expect(base.cloudflare?.kv_namespaces).toEqual([
      { binding: 'LICENSES', id: expect.any(String) },
    ])
    // 私钥只能是远端 secret，不能写进 vars
    expect(base.worker?.vars).not.toHaveProperty('WAFFO_PRIVATE_KEY')
    expect(base.cloudflare).not.toHaveProperty('r2_buckets')
    expect(base.worker?.compatibility_date).toBe('2026-07-17')
    expect(base.worker?.compatibility_flags).toEqual(['nodejs_compat'])
  })
})
