//! 迁移期占位：只证明 path 依赖 `umuo-app` 能在独立 workspace 里解析和链接。
//! 阶段 0 在这里搭 Rune 外壳（docs/CROSS-PLATFORM-TASKS.md P0-*）。

use std::path::Path;

fn main() {
    // PM1-03 spike：引用一个 Rune 类型，保证 rune 真的被编译进来
    let _ = std::mem::size_of::<rune::El>();
    let home = std::env::var_os("HOME").unwrap_or_default();
    println!(
        "{}",
        umuo_app::paths::config_dir_for(Path::new(&home)).display()
    );
}

#[cfg(test)]
mod tests {
    #[test]
    fn links_umuo_app() {
        assert_eq!(umuo_app::paths::BUNDLE_ID, "app.umuo.desktop");
    }
}
