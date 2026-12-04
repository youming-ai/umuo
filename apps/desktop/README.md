# apps/desktop

跨平台迁移期的 Rust + Rune 客户端原型，方案见 [跨平台方案](../../docs/CROSS-PLATFORM.md)，任务见 [任务清单](../../docs/CROSS-PLATFORM-TASKS.md)。

- **不随客户端发版**：这里是独立的 Cargo workspace（自带 `Cargo.lock` 与 release profile），不在 `release.yml` 的触发路径里，可以持续合入 `main`。正式客户端仍是 `apps/macos/`，直到阶段 2 切换。
- **共享代码**：以 path 依赖引用 `crates/umuo-app`。改 `crates/*/src` 会触发发版，要攒批随正常客户端发版合入。
- **release profile** 与根 `Cargo.toml` 保持一致，改一处要同步另一处。

```sh
cargo build --manifest-path apps/desktop/Cargo.toml
cargo test --manifest-path apps/desktop/Cargo.toml
```
