#!/bin/sh
# Release runner 导入 Developer ID Application 身份（证书、私钥与 Developer ID G2 中间证书）；
# 按 SHA-1 核对是同一张证书，不输出私钥或密码。
set -eu
umask 077
if [ "${GITHUB_ACTIONS:-}" != true ]; then
  echo '此脚本只用于 GitHub Actions 临时 runner；本机请使用已有签名钥匙串' >&2
  exit 1
fi
test -n "${UMUO_SIGNING_P12_BASE64:-}"
test -n "${UMUO_SIGNING_P12_PASSWORD:-}"
test -n "${SIGNING_CERT_SHA1:-}"
test -n "${RUNNER_TEMP:-}"
test -n "${GITHUB_ENV:-}"

keychain="$RUNNER_TEMP/umuo-signing.keychain-db"
p12="$(mktemp "$RUNNER_TEMP/umuo-signing.XXXXXX")"
search_list="$(mktemp "$RUNNER_TEMP/umuo-signing-search-list.XXXXXX")"
probe="$(mktemp "$RUNNER_TEMP/umuo-signing-probe.XXXXXX")"
trap 'rm -f "$p12" "$search_list" "$probe"' EXIT
password="$(openssl rand -hex 32)"
echo "::add-mask::$password"
echo '→ 解码签名身份并创建临时钥匙串'
printf '%s' "$UMUO_SIGNING_P12_BASE64" | base64 --decode > "$p12"
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 21600 "$keychain"
security unlock-keychain -p "$password" "$keychain"
echo '→ 导入证书与私钥，允许 codesign 非交互访问'
security import "$p12" -f pkcs12 -k "$keychain" -P "$UMUO_SIGNING_P12_PASSWORD" -T /usr/bin/codesign -T /usr/bin/security >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
echo '→ 核对 Developer ID 证书的 SHA-1'
# 每次发版都用同一张证书，designated requirement 与 Keychain 访问分区才保持不变
security find-identity -v -p codesigning "$keychain" | grep -Fq "$SIGNING_CERT_SHA1"
echo '→ 将临时钥匙串加入 runner 搜索列表，保留原有钥匙串'
# --keychain 只限定身份匹配；codesign 仍从用户搜索列表构建证书链。
# 不用 eval 或按空白拆词，已有路径可能包含空格。
security list-keychains -d user > "$search_list"
set -- "$keychain"
while IFS= read -r entry; do
  entry="$(printf '%s\n' "$entry" | sed 's/^[[:space:]]*"//; s/"[[:space:]]*$//')"
  if [ -n "$entry" ] && [ "$entry" != "$keychain" ]; then
    set -- "$@" "$entry"
  fi
done < "$search_list"
security list-keychains -d user -s "$@"
echo '→ 试签并验证临时程序，确认私钥访问与证书链均可用'
cp /usr/bin/true "$probe"
codesign --force --options runtime --timestamp=none --keychain "$keychain" --sign "$SIGNING_CERT_SHA1" "$probe"
codesign --verify --strict "$probe"
printf 'APPLE_SIGNING_KEYCHAIN=%s\n' "$keychain" >> "$GITHUB_ENV"
echo '✓ Developer ID 签名身份已就绪'
