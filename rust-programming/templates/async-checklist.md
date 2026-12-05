# Rust 并发与 async 检查表

## 一、编译期不通过时先看这里

| 报错 | 常见原因 | 处理 |
|---|---|---|
| `future cannot be sent between threads safely` | 跨 await 持有 `Rc` / `RefCell` / `MutexGuard` / 裸指针 | 换 `Arc` / `tokio::sync`；或缩小 await 区间 |
| `borrowed value does not live long enough` | 借用跨出作用域 / 存进结构体 | 改持有所有权或 `Cow` |
| `cannot borrow as mutable` | 已有不可变借用存活 | 缩短作用域；先收集再改 |
| `trait bound not satisfied: Sync` | 共享 `Cell` / 非线程安全内部可变 | `Mutex`/`RwLock`/`AtomicXxx` |
| `use of moved value` | 值被 `async move` 捕获后又使用 | 提前 clone 或改引用 |

## 二、async 红线

- [ ] 有没有 `std::fs` / `std::net` / `thread::sleep` / 重 CPU 计算在 async 函数里？
      → 改 `tokio::fs` / `spawn_blocking`
- [ ] 有没有跨 `.await` 持有 `std::sync::MutexGuard`？
      → 用块作用域包住，或换 `tokio::sync::Mutex`
- [ ] 所有外部调用是否有超时？

```rust
let out = tokio::time::timeout(Duration::from_secs(5), client.get(url))
    .await
    .map_err(|_| Error::Timeout)??;
```

- [ ] `select!` 分支是否取消安全？
      `read_exact` / 事务提交 / 半写文件 → 非取消安全，需 `CancellationToken` 或改为可重试幂等
- [ ] `tokio::spawn` 的 `JoinHandle` 是否被持有或显式注明 detach？
- [ ] CPU 密集任务是否限流？

```rust
let permits = Arc::new(tokio::sync::Semaphore::new(num_cpus::get()));
let p = permits.clone().acquire_owned().await?;
tokio::task::spawn_blocking(move || heavy(p)).await??;
```

## 三、同步原语选型

| 需求 | 选择 | 注意 |
|---|---|---|
| 计数 / 标志 | `AtomicUsize` / `AtomicBool` | 注意内存序，发布数据用 `Release`/`Acquire` |
| 单值最新状态广播 | `tokio::sync::watch` | 只保留最新值 |
| 事件广播多消费者 | `broadcast` | 有界，慢消费者会 lag |
| 请求-响应一次 | `oneshot` | — |
| 背压队列 | `mpsc`（有界） | 严禁无界承接不可控生产者 |
| 共享可变状态（异步） | `tokio::sync::Mutex` | 临界区尽量短 |
| 读多写少 | `RwLock` | 写者饥饿需评估 |
| 初始化一次 | `OnceCell` / `OnceLock` | 避免双重检查加锁手写 |

## 四、关闭流程

```rust
let (tx, mut rx) = tokio::sync::watch::channel(false);
tokio::spawn(async move {
    tokio::signal::ctrl_c().await.ok();
    let _ = tx.send(true);
});

tokio::select! {
    _ = rx.changed() => { /* 开始优雅退出 */ }
    _ = run() => {}
}
// 优雅退出：停止接收新任务 → 等待在途任务（带超时）→ 强杀
```

- [ ] 是否停止接收新任务？
- [ ] 在途任务是否有超时上限？
- [ ] 资源（连接、文件）是否在退出路径释放？

## 五、测试

- [ ] `#[tokio::test(flavor = "multi_thread")]` 覆盖并发路径？
- [ ] 是否用 `loom` 验证过关键原子逻辑（高价值场景）？
- [ ] 是否有取消测试（中途 drop future 后状态仍一致）？
