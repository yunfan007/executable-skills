---
name: rust-programming
description: 'Rust 工程实践：借用与生命周期报错的定位路径、unsafe 与 FFI 的边界、async 取消安全、crate 拆分与依赖治理。给出可直接执行的 cargo 命令与真实踩坑点，不给语言教程。'
---

## 何时加载

- 写或改 Rust 代码，尤其是借用检查器报错、`Send`/`Sync` 不满足、生命周期标注解释不清时。
- 设计 crate 结构、选依赖、处理版本冲突或编译时间过长时。
- 审 Rust 的 unsafe 块、FFI 边界、并发原语时。

## 边界

- 纯 C/C++ 或汇编问题：用 low-level-programming。
- 要评一段 diff 的整体质量：用 code-review；要修一个具体崩溃：用 code-fixing。
- 只问语言新闻或生态八卦：不加载。

## 值钱的知识

命令，直接可跑：

    cargo fmt --all -- --check
    cargo clippy --all-targets --all-features -- -D warnings
    cargo nextest run --all-features
    cargo tree -d
    cargo tree -e features -i serde
    cargo +nightly miri test
    cargo audit
    RUSTFLAGS="-Zprint-type-sizes" cargo +nightly build --release

`-Zprint-type-sizes` 的输出里，结构体超过 128 字节就值得看是不是把大数组塞进了枚举变体；枚举大小由最大变体决定，这比加 `Box` 更常见的浪费源。

借用报错的高频真因：

- `let v = map.get(&k)` 之后再 `map.insert(...)` 必冲突，借用活到了后面；用 `copied()`、`cloned()`，或把 `get` 包进块。
- `if let Some(x) = opt { ... }` 里对同一结构的可变借用，会被判成与 `opt` 的借用重叠，先 `take()` 出来。
- 闭包捕获整结构导致 `&mut self` 冲突，改捕获字段：`let f = self.field`，或拆方法。
- 迭代器链里 `.iter()` 后再 `.push`，换成先收集索引再改。

async 的坑：

- `std::sync::MutexGuard` 跨 `.await` 会让 future 不 `Send`，报错点常常指向 `tokio::spawn`；换 `tokio::sync::Mutex` 或把锁范围缩到 await 之前。
- `select!` 分支里被取消的 future 可能停在半途，凡是“读一半再写”的逻辑都要检查取消安全。
- `async fn` 的返回值是匿名 future，写不进 trait 的关联类型，除非用 `impl Trait in trait`（1.75+）或 `async-trait`。

其他真实行为差异：

- debug 构建整数溢出 panic，release 回绕；同一个用例两种结论时先看 profile。
- `panic = "abort"` 下 `catch_unwind` 无效；测试与 release 别混用 panic 策略。
- Windows 链接错误先 `cargo build -vv` 看真实 `link.exe` 命令行，`LNK2019` 九成是 lib 名或架构不匹配。
- `#[inline]` 在 debug 下无效，性能结论必须 release 加基准，否则不可信。

## 可执行检查

在本技能目录下执行，脚本路径相对 SKILL.md 所在目录：

    pwsh -File .\scripts\check.ps1 -Path <crate 目录>

依次跑 fmt、clippy、test，输出三段结论与失败摘要；任一段失败时退出码为 1。clippy 用 `-D warnings`，任何告警都算失败。

## 参考文件

- templates\async-checklist.md：改 async 或并发代码前读，逐条对取消点与锁范围。
- templates\error-handling.md：定错误分层（库用 thiserror、应用用 anyhow）前读。
- templates\project-layout.md：新建 workspace、拆 crate、定 feature 边界时读。

## 硬约束

- 不许用 `#[allow(clippy::...)]` 消警告；确有例外，先把理由写进代码注释与提交说明。
- 修 bug 先给失败用例，再改实现，最后展示用例转绿。
- 性能结论必须写清构建配置、机器与基准命令，缺一样就不算结论。
