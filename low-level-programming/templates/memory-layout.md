# 内存布局核对模板

## 一、先算清楚（动手前填完）

| 项 | 值 | 依据 |
|---|---|---|
| 目标架构 | x86-64 / aarch64 / riscv32 | 构建配置 |
| 数据模型 | LP64 / ILP32 / LLP64 | 平台文档 |
| 默认对齐 | 通常 = 最大成员对齐 | ABI 文档 |
| 结构体总大小 | `sizeof` 实测 | 静态断言 |
| 是否跨进程/落盘 | 是 / 否 | 决定是否 packed |

## 二、静态断言（必须写进代码）

```c
#include <stddef.h>
#include <assert.h>

struct header {
    uint32_t magic;   /* offset 0  */
    uint8_t  version; /* offset 4  */
    uint8_t  flags;   /* offset 5  */
    uint16_t length;  /* offset 6  */
    uint32_t crc;     /* offset 8  */
};
_Static_assert(sizeof(struct header) == 12, "header must be 12 bytes");
_Static_assert(offsetof(struct header, crc) == 8, "crc offset changed");
```

Rust 侧

```rust
#[repr(C)]
struct Header { magic: u32, version: u8, flags: u8, length: u16, crc: u32 }

const _: () = assert!(std::mem::size_of::<Header>() == 12);
const _: () = assert!(std::mem::offset_of!(Header, crc) == 8);
```

## 三、对齐与 padding 速查

| 声明顺序 | 大小 | 说明 |
|---|---|---|
| `char, int, char` | 12 | a(1)+pad(3)+b(4)+c(1)+pad(3) |
| `int, char, char` | 8 | b(4)+a(1)+c(1)+pad(2) |
| `char, char, int` | 8 | a(1)+c(1)+pad(2)+b(4) |

结论：**按对齐从大到小排列**可减少 padding；但顺序若来自协议，**严禁**重排。

## 四、packed 的正确用法

```c
#pragma pack(push, 1)
struct wire_msg { uint8_t type; uint32_t seq; uint16_t len; };
#pragma pack(pop)

static inline uint32_t msg_seq(const struct wire_msg *m) {
    uint32_t v;
    memcpy(&v, &m->seq, sizeof v);   /* 避免未对齐取址 */
    return ntohl(v);
}
```

- **严禁** `&m->seq` 直接取址传参（可能未对齐，UB）。
- **严禁**把 packed 结构体用于热路径。

## 五、端序转换

```c
uint32_t be = htonl(host);
uint32_t host = ntohl(be);
```

Rust

```rust
let v = u32::from_be_bytes(buf[0..4].try_into().unwrap());
```

- 协议字段**必须**显式转换；**严禁** `memcpy` 后按本机端序解释。
- 位域**严禁**用于协议：位序由实现定义。

## 六、缓存友好性检查

- [ ] 热结构体是否 ≤ 1~2 个 cache line（64B）？
- [ ] 遍历是否与内存布局同序（行优先）？
- [ ] 多线程写同一结构体不同字段时，是否因共享 cache line 产生伪共享？
      → 按 `alignas(64)` 或分片拆开
- [ ] 指针追逐是否过多（链表/树遍历）？是否可改连续数组？

## 七、自检

- [ ] `sizeof`/`offsetof` 是否已用静态断言固定？
- [ ] 跨边界结构体是否显式指定 packed 与端序？
- [ ] packed 字段是否全部经 `memcpy` 访问？
- [ ] 位域是否已改为掩码？
- [ ] 结构体大小变化是否会破坏已落盘数据（需版本字段）？
