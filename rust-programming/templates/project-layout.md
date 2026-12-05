# Rust 项目结构模板

## 单 crate（默认）

```
myapp/
├── Cargo.toml
├── src/
│   ├── main.rs        # 只做装配：解析参数、初始化日志、调用 run()
│   ├── lib.rs         # 核心逻辑入口，便于集成测试与复用
│   ├── config.rs      # 配置结构体 + 加载 + 默认值
│   ├── domain/        # 纯业务：无 IO、无框架依赖
│   │   ├── mod.rs
│   │   └── order.rs
│   ├── adapters/      # 外部依赖实现：db、http、mq
│   │   ├── mod.rs
│   │   └── pg.rs
│   └── error.rs       # 统一错误类型（thiserror）
└── tests/
    └── e2e.rs         # 集成测试，走公开 API
```

## 多 crate workspace

```
repo/
├── Cargo.toml                 # 仅 [workspace]，无 [package]
├── crates/
│   ├── app/                   # bin：装配 + CLI
│   ├── core/                  # 纯逻辑，禁止依赖 infra
│   └── infra/                 # 实现 core 定义的 trait
└── .cargo/config.toml
```

依赖方向：`app → infra → core`，`core` 不得反向依赖。

## 根 Cargo.toml

```toml
[workspace]
resolver = "2"
members = ["crates/*"]

[workspace.package]
edition = "2021"
rust-version = "1.75"
license = "MIT"

[workspace.dependencies]
serde = { version = "1", features = ["derive"] }
thiserror = "1"
anyhow = "1"
tokio = { version = "1", features = ["rt-multi-thread", "macros", "time", "sync"] }

[profile.release]
lto = "thin"
codegen-units = 1
strip = "symbols"

[profile.bench]
lto = "thin"
```

## 子 crate Cargo.toml 关键项

```toml
[package]
name = "core"
version.workspace = true
edition.workspace = true

[dependencies]
serde.workspace = true
thiserror.workspace = true
# 禁止在此出现 tokio / sqlx 等 IO 依赖

[dev-dependencies]
proptest = "1"
```

## 检查清单

- [ ] `main.rs` 是否只做装配，业务逻辑在 `lib.rs` 或 `core`？
- [ ] `core` 是否零 IO 依赖，可单独测试？
- [ ] 是否所有 `pub` 都最小化（优先 `pub(crate)`）？
- [ ] 依赖版本是否锁定语义（无 `*`）？
- [ ] workspace 是否使用 `workspace.dependencies` 统一版本？
