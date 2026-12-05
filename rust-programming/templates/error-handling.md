# Rust 错误处理模板

## 一、库 crate（thiserror）

```rust
use std::path::PathBuf;

#[derive(Debug, thiserror::Error)]
pub enum ConfigError {
    #[error("config file not found: {path}")]
    NotFound { path: PathBuf },

    #[error("invalid value for `{key}`: {reason}")]
    Invalid { key: &'static str, reason: String },

    #[error("failed to read {path}")]
    Io {
        path: PathBuf,
        #[source]
        source: std::io::Error,
    },
}
```

要点

- 每个变体带**可定位**信息（路径、键名、ID），不写 `#[error("error")]`。
- 包装底层错误时**必须** `#[source]`，否则错误链断掉。
- `&'static str` 用于固定键名，`String` 用于运行时值。

## 二、构造期校验（不变量）

```rust
pub struct Email(String);

impl Email {
    pub fn parse(raw: impl Into<String>) -> Result<Self, EmailError> {
        let s = raw.into();
        let s = s.trim();
        // 只做结构校验，不发验证邮件
        if !s.contains('@') || s.len() > 254 {
            return Err(EmailError::Invalid { value: s });
        }
        Ok(Self(s.to_ascii_lowercase()))
    }

    pub fn as_str(&self) -> &str { &self.0 }
}
```

要点：字段私有 → 构造即合法 → 下游免检。

## 三、应用层（anyhow + context）

```rust
use anyhow::{Context, Result};

fn load_config(path: &Path) -> Result<Config> {
    let raw = std::fs::read_to_string(path)
        .with_context(|| format!("reading config from {}", path.display()))?;
    let cfg: Config = toml::from_str(&raw)
        .with_context(|| format!("parsing config from {}", path.display()))?;
    Ok(cfg)
}
```

要点：`context` 补"在做什么"，底层错误保留为 cause。

## 四、禁止与替代

| 禁止 | 替代 |
|---|---|
| `unwrap()` | `ok_or(Error::Missing)?` / `match` |
| `expect("should work")` | 同上；仅不变量可保留并写明理由 |
| `let _ = result;` | `result?` 或显式 `if let Err(e) = ... { log }` |
| `Box<dyn Error>` 作为库公开返回类型 | 自定义 `enum` |
| `panic!` 做业务分支 | `Result` |
| 空 `catch` 等价物（`if let Err(_) = ...`） | 至少记录日志 + 决定是否上抛 |

## 五、跨 FFI 边界

```rust
#[no_mangle]
pub extern "C" fn process(ptr: *const u8, len: usize) -> i32 {
    let result = std::panic::catch_unwind(|| {
        let slice = unsafe { std::slice::from_raw_parts(ptr, len) };
        run(slice)
    });
    match result {
        Ok(Ok(())) => 0,
        Ok(Err(e)) => { /* 写入线程局部错误码 */ -1 }
        Err(_) => -2, // panic 已被拦住，绝不跨边界
    }
}
```

## 六、自检

- [ ] 每个 `unwrap` 都能说明为何不可能失败？
- [ ] 所有 `#[source]` 是否补齐？
- [ ] 错误信息是否包含定位所需字段？
- [ ] 是否区分了"可恢复"与"程序缺陷"？
- [ ] panic 是否可能越过 `extern "C"`？
