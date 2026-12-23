/**
 * 用 cf 部署 Void 的 Vite 构建产物：先 `bun run build`，再
 *   bun scripts/cf-deploy.ts [--dry-run]
 *
 * 其余参数原样交给 `cf deploy --prebuilt`。Waffo 的 secret 从最新上传继承（见 docs/DEPLOY.md）。
 */
import { join } from 'node:path'
import { verifyCfBuildOutput } from './check-void-build'

const site = join(import.meta.dirname, '..')
const args = process.argv.slice(2)
const cf = join(site, 'node_modules/cf/bin/cf')

const { workerName } = verifyCfBuildOutput()
console.log(`✓ cf 构建输出已核对：${workerName}`)

const result = Bun.spawnSync({
  cmd: ['node', cf, 'deploy', '--prebuilt', ...args],
  cwd: site,
  stdout: 'inherit',
  stderr: 'inherit',
})
process.exitCode = result.exitCode ?? 1
