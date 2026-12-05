# 未定义行为（UB）排查清单

> 判定标准：只要**可能存在**下列情形之一，就按缺陷处理，不以"目前能跑"结案。

## 一、内存类

- [ ] 数组/缓冲区越界读写（含 `<=` 误用、`len+1` 分配、`strcpy` 系列）
- [ ] 释放后使用（UAF）
- [ ] 双重释放（含异常路径与正常路径都释放）
- [ ] 读取未初始化内存（含把未初始化内存当 `bool`/枚举/指针）
- [ ] 返回局部变量地址 / 引用
- [ ] 迭代器或指针在容器 realloc 后失效
- [ ] 未对齐指针解引用（`packed` 结构体取址、`reinterpret_cast` 提升对齐）
- [ ] 违反严格别名规则（`int*` 与 `float*` 指向同一对象；`-fstrict-aliasing` 下必炸）
- [ ] 空指针解引用 / 对空指针做算术
- [ ] `malloc(0)` 结果被当作有效可写内存
- [ ] 释放后未置空的指针被复用

## 二、整数与运算

- [ ] 有符号整数溢出（UB，不是回绕）
- [ ] 负数左移 / 移位量 ≥ 位宽
- [ ] 除以零 / 取模零（含 `INT_MIN / -1`）
- [ ] 有符号与无符号混比（`int i` 与 `sizeof()` 比较）
- [ ] 窄化转换导致截断且未检查
- [ ] 长度运算溢出导致"小分配大拷贝"

```c
/* 典型错误 */
size_t total = n * elem_size;      /* n 极大时溢出 */
void *p = malloc(total);            /* 得到小块 */
memcpy(p, src, n * elem_size);      /* 堆溢出 */

/* 正确 */
if (n > SIZE_MAX / elem_size) return ERR_OVERFLOW;
```

## 三、字符串与格式化

- [ ] `strcpy` / `strcat` / `sprintf` / `gets` 用于外部输入
- [ ] 格式化字符串由外部控制（`printf(user_input)`）
- [ ] 非 NUL 结尾缓冲区传给 `strlen`/`%s`
- [ ] 按字节截断多字节字符（UTF-8 半个汉字）
- [ ] 宽字符与窄字符混用

## 四、并发

- [ ] 无同步的非原子并发读写（数据竞争 = UB）
- [ ] `relaxed` 用于"数据 + 标志位"发布模式（应 `release`/`acquire`）
- [ ] 双重检查加锁未用原子或内存屏障
- [ ] 信号处理函数中调用非异步信号安全函数（`malloc`/`printf`/`pthread_mutex_lock`）
- [ ] 中断上下文与主循环共享变量未用 volatile + 屏障
- [ ] `volatile` 被当作原子性保证（它不提供）

## 五、生命周期与对象模型

- [ ] 通过已销毁对象的指针访问（含虚表调用）
- [ ] `delete` 基类指针而基类析构非虚
- [ ] 对象构造失败后仍被使用
- [ ] `memcpy` 拷贝含虚表/自引用指针的对象
- [ ] 类型双关（union 读非活跃成员，除 C 的公共初始序列）

## 六、验证手段（按缺陷类型选）

| 怀疑 | 工具 | 命令 |
|---|---|---|
| 越界 / UAF / 双重释放 | ASan | `-fsanitize=address -g` |
| 溢出 / 移位 / 对齐 | UBSan | `-fsanitize=undefined -fno-sanitize-recover` |
| 数据竞争 | TSan | `-fsanitize=thread -g` |
| 未初始化读 | MSan / valgrind | `-fsanitize=memory` / `valgrind --track-origins=yes` |
| 泄漏 | valgrind | `--leak-check=full --show-leak-kinds=all` |
| Rust unsafe | miri | `cargo +nightly miri test` |

- **必须**在 `-O2` 下也跑一遍：许多 UB 只在优化后暴露。
- **严禁**以"关掉优化就正常"作为结论——那正是 UB 的证据。

## 七、结论写法

```
缺陷：<一句话>
类型：越界写 / UAF / 有符号溢出 / 数据竞争 / ...
触发条件：<输入、并发度、优化级别>
证据：<sanitizer 输出片段、core dump 栈>
影响：<可导致崩溃 / 静默数据损坏 / 可被利用>
修法：<具体改动>
```

- **严禁**写"应该没问题""加个判断就行"这类无证据结论。
