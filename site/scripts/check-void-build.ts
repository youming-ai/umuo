/** 校验 Void 实际部署构建产出 cf Build Output v1，并核对域名、绑定、访问开关与版本就绪探针。 */
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import config from '../void.config'

const site = join(import.meta.dirname, '..')
const expected = config.cloudflare as Record<string, unknown>

export const CF_WORKER_DIR = join(site, '.cloudflare/output/v1/workers/default')
export const CF_WORKER_CONFIG = join(CF_WORKER_DIR, 'worker.config.json')

export function verifyCfBuildOutput() {
  const worker = JSON.parse(readFileSync(CF_WORKER_CONFIG, 'utf8'))
  const entry = readFileSync(join(site, '.void/entry.ts'), 'utf8')
  const routes = expected.routes as { pattern: string }[] | undefined
  const version = expected.version_metadata as { binding: string }

  assert.equal(worker.name, expected.name, 'Worker 名称不一致')
  assert.deepEqual(worker.domains ?? [], routes?.map((route) => route.pattern) ?? [], '域名不一致')
  assert.equal(worker.workersDev, expected.workers_dev, 'workers.dev 开关不一致')
  assert.equal(worker.previewUrls, expected.preview_urls, 'Version URL 开关不一致')
  assert.equal(
    worker.compatibilityDate,
    config.worker?.compatibility_date,
    'compatibility_date 不一致',
  )
  assert.deepEqual(
    worker.compatibilityFlags,
    config.worker?.compatibility_flags,
    'compatibility_flags 不一致',
  )
  assert.deepEqual(
    worker.observability,
    {
      enabled: true,
      logs: { enabled: true, persist: true, invocationLogs: true },
      traces: { enabled: false },
    },
    'observability 不一致',
  )
  assert.deepEqual(worker.assets?.runWorkerFirst, ['/**'], 'assets.runWorkerFirst 不一致')
  assert.equal(worker.env?.VERSION_METADATA?.type, 'version-metadata', '版本元数据绑定缺失')
  assert.equal(worker.env?.ASSETS?.type, 'assets', '静态资源绑定缺失')
  // 支持者许可的 KV 与 void.config.ts 声明的 Waffo 变量；没有 R2（安装包在 GitHub Releases）。
  // WAFFO_PRIVATE_KEY 是远端 secret，不在构建输出里
  const kv = (expected.kv_namespaces as { binding: string; id: string }[] | undefined) ?? []
  for (const { binding, id } of kv) {
    assert.deepEqual(worker.env?.[binding], { type: 'kv', id }, `KV 绑定 ${binding} 不一致`)
  }
  assert.deepEqual(
    Object.keys(worker.env ?? {}).sort(),
    [
      'ASSETS',
      'VERSION_METADATA',
      ...kv.map((item) => item.binding),
      ...Object.keys(config.worker?.vars ?? {}),
    ].sort(),
    'cf 构建输出包含未声明的额外绑定',
  )
  assert.ok(!('WAFFO_PRIVATE_KEY' in (worker.env ?? {})), '私钥不能进构建输出')
  assert.ok(
    entry.includes(`versionMetadataBinding: ${JSON.stringify(version.binding)}`),
    'Void 就绪探针没有携带版本元数据',
  )

  return { workerName: worker.name as string }
}

if (import.meta.main) {
  verifyCfBuildOutput()
  console.log('✓ Void 构建已核对 cf Build Output v1 绑定、访问开关与版本就绪探针')
}
