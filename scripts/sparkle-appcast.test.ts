import { describe, expect, test } from 'bun:test'
import { generateKeyPairSync, sign } from 'node:crypto'
import { createAppcast, signToolCandidates } from './sparkle-appcast'

function fixture() {
  const { privateKey, publicKey } = generateKeyPairSync('ed25519')
  const archive = Buffer.from('本地测试更新包，不访问 Keychain')
  const signature = sign(null, archive, privateKey).toString('base64')
  return {
    version: '0.2.0',
    archive,
    signature,
    publicKey: publicKey.export({ format: 'der', type: 'spki' }).subarray(-32).toString('base64'),
    publishedAt: new Date('2026-10-23T00:00:00Z'),
  }
}

describe('Sparkle 更新清单', () => {
  test('为验签通过的包生成 macOS 14+ 更新与正确的长度', () => {
    const input = fixture()
    const xml = createAppcast(input)
    expect(xml).toContain('<sparkle:minimumSystemVersion>14.0.0</sparkle:minimumSystemVersion>')
    expect(xml).toContain(
      'https://github.com/youming-ai/umuo/releases/download/v0.2.0/umuo.app.tar.gz',
    )
    expect(xml).toContain(
      `sparkle:edSignature="${input.signature}" length="${input.archive.length}"`,
    )
    expect(xml).not.toContain('sparkle:format')
  })

  test('将 GitHub 更新说明作为独立的 Markdown 文本放入 item 并转义 XML', () => {
    const xml = createAppcast({
      ...fixture(),
      releaseNotes: '## 更新\n\n- 修复 A & B\n- `</description>]]>`',
    })
    expect(xml).toContain(
      '<description sparkle:format="markdown">## 更新\n\n- 修复 A &amp; B\n- `&lt;/description&gt;]]&gt;`</description>',
    )
    expect(xml.match(/<enclosure /g)).toHaveLength(1)
  })

  test('更新说明为空时链接到当前版本的发布页', () => {
    const xml = createAppcast({ ...fixture(), releaseNotes: '\n ' })
    expect(xml).toContain('sparkle:format="markdown"')
    expect(xml).toContain('https://github.com/youming-ai/umuo/releases/tag/v0.2.0')
  })

  test('错误私钥或被修改的包不生成清单', () => {
    const input = fixture()
    expect(() => createAppcast({ ...input, publicKey: fixture().publicKey })).toThrow('不匹配')
    expect(() => createAppcast({ ...input, archive: Buffer.from('篡改后的包') })).toThrow('不匹配')
    expect(() => createAppcast({ ...input, signature: '无效' })).toThrow('长度无效')
  })

  test('拒绝把非版本字符串插入 XML', () => {
    expect(() => createAppcast({ ...fixture(), version: '0.2.0</title>' })).toThrow('版本号')
  })
})

describe('sign_update 查找路径', () => {
  test('仓库路径含空格与中文时给出文件系统路径而不是百分号编码', () => {
    const [first] = signToolCandidates(
      new URL('file:///Users/me/我的 代码/umuo/apps/macos/.build/'),
    )
    expect(first).toBe(
      '/Users/me/我的 代码/umuo/apps/macos/.build/artifacts/sparkle/Sparkle/bin/sign_update',
    )
  })
})
