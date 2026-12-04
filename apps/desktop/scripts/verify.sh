#!/bin/sh
# apps/desktop 的门禁：fmt → clippy → test，只作用于这个独立 workspace（不碰根 workspace）。
# CI 的 desktop 工作流（macOS + Windows）直接调用本脚本，本机与 CI 不会各写一份而漂移。
#
#   sh apps/desktop/scripts/verify.sh
#
# macOS 与 Windows（Git Bash）都能跑。目前没有只属于某个平台的步骤；以后加了，按 uname 跳过非本平台的那步。
set -eu
# 回到仓库根：rustup 从当前目录向上找 rust-toolchain.toml，与根 workspace 用同一套工具链
cd "$(dirname "$0")/../../.."
manifest=apps/desktop/Cargo.toml

cargo fmt --manifest-path "$manifest" --all -- --check
cargo clippy --manifest-path "$manifest" --all-targets -- -D warnings
cargo test --manifest-path "$manifest"
