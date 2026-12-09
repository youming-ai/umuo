import { expect, test } from 'bun:test'
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'

const script = fileURLToPath(
  new URL('../.github/scripts/import-signing-identity.sh', import.meta.url),
)

// 所有签名命令都替换成假实现，不读真实私钥、不碰 Keychain 或证书信任。
function runImport(options: { local?: boolean; denySign?: boolean; sha1?: string } = {}) {
  const dir = mkdtempSync(join(tmpdir(), 'umuo-signing-test-'))
  const bin = join(dir, 'bin')
  const runner = join(dir, 'runner')
  const envFile = join(dir, 'github-env')
  const callsFile = join(dir, 'calls')
  const searchList = join(dir, 'search-list')
  const existingKeychain = join(dir, 'existing keychain-db')
  mkdirSync(bin)
  mkdirSync(runner)
  writeFileSync(envFile, '')
  writeFileSync(callsFile, '')
  writeFileSync(searchList, `${existingKeychain}\n`)
  writeFileSync(
    join(bin, 'openssl'),
    '#!/bin/sh\ncase "$1" in rand) echo fake-password ;; x509) echo SHA1=AA:BB:CC ;; esac\n',
    { mode: 0o700 },
  )
  writeFileSync(
    join(bin, 'security'),
    `#!/bin/sh
echo "$1" >> "$SIGNING_TEST_CALLS"
case "$1" in
  list-keychains)
    if [ "$4" = -s ]; then
      shift 4
      printf '%s\\n' "$@" > "$SIGNING_TEST_SEARCH_LIST"
    else
      while IFS= read -r entry; do printf '    "%s"\\n' "$entry"; done < "$SIGNING_TEST_SEARCH_LIST"
    fi ;;
  find-identity) echo '1) AABBCC "Developer ID Application: Test (TEAMID)"' ;;
esac
`,
    { mode: 0o700 },
  )
  writeFileSync(
    join(bin, 'codesign'),
    `#!/bin/sh
echo "codesign $1" >> "$SIGNING_TEST_CALLS"
[ "$SIGNING_TEST_DENY_SIGN" != 1 ] || exit 12
# 模拟 codesign 的证书链查找：显式 --keychain 不能替代用户搜索列表。
grep -Fxq "$RUNNER_TEMP/umuo-signing.keychain-db" "$SIGNING_TEST_SEARCH_LIST"
`,
    { mode: 0o700 },
  )
  try {
    const result = Bun.spawnSync(['sh', script], {
      env: {
        ...process.env,
        PATH: `${bin}:${process.env.PATH}`,
        GITHUB_ACTIONS: options.local ? 'false' : 'true',
        RUNNER_TEMP: runner,
        GITHUB_ENV: envFile,
        UMUO_SIGNING_P12_BASE64: Buffer.from('fake-p12').toString('base64'),
        UMUO_SIGNING_P12_PASSWORD: 'fake-p12-password',
        SIGNING_CERT_SHA1: options.sha1 ?? 'AABBCC',
        SIGNING_TEST_CALLS: callsFile,
        SIGNING_TEST_DENY_SIGN: options.denySign ? '1' : '0',
        SIGNING_TEST_SEARCH_LIST: searchList,
      },
      timeout: 5000,
    })
    return {
      exitCode: result.exitCode,
      stdout: result.stdout.toString(),
      calls: readFileSync(callsFile, 'utf8'),
      exported: readFileSync(envFile, 'utf8'),
      leftovers: readdirSync(runner),
      searchList: readFileSync(searchList, 'utf8'),
      existingKeychain,
    }
  } finally {
    rmSync(dir, { recursive: true, force: true })
  }
}

test('核验 Developer ID 证书的 SHA-1 后才导出钥匙串，不留临时文件也不打印密钥', () => {
  const result = runImport()
  expect(result.exitCode).toBe(0)
  expect(result.calls).toContain('find-identity')
  expect(result.calls).not.toContain('add-trusted-cert')
  expect(result.exported).toContain('APPLE_SIGNING_KEYCHAIN=')
  expect(result.leftovers).toEqual([])
  expect(result.stdout).not.toContain('fake-p12-password')
  expect(result.stdout).not.toContain(Buffer.from('fake-p12').toString('base64'))
})

test('证书 SHA-1 对不上就停止，不导出签名配置且删除临时 p12', () => {
  const result = runImport({ sha1: 'DDEEFF' })
  expect(result.exitCode).not.toBe(0)
  expect(result.calls).not.toContain('codesign')
  expect(result.exported).toBe('')
  expect(result.leftovers).toEqual([])
})

test('拒绝在本机执行', () => {
  const result = runImport({ local: true })
  expect(result.exitCode).not.toBe(0)
  expect(result.calls).toBe('')
  expect(result.exported).toBe('')
})

test('试签前将临时钥匙串加入搜索列表，并保留含空格的原有路径', () => {
  const result = runImport()
  expect(result.exitCode).toBe(0)
  expect(result.searchList).toContain('/umuo-signing.keychain-db\n')
  expect(result.searchList).toContain(`${result.existingKeychain}\n`)
  expect(result.calls).toContain('codesign --force')
  expect(result.calls).toContain('codesign --verify')
})

test('身份能查到但实际试签失败时，不导出配置并清理临时文件', () => {
  const result = runImport({ denySign: true })
  expect(result.exitCode).not.toBe(0)
  expect(result.exported).toBe('')
  expect(result.leftovers).toEqual([])
})
