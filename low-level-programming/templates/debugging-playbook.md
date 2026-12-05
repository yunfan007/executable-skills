# 底层问题排查手册

## 一、固定顺序（不可跳步）

```
1 复现 → 2 缩小 → 3 归类 → 4 定位 → 5 验证 → 6 回归
```

1. **复现**：记录输入、环境（编译选项、优化级别）、复现率。
2. **缩小**：
   - 输入：二分裁剪，保留最小触发数据。
   - 代码：注释法/二分提交（`git bisect`）。
   - 环境：单线程→多线程、`-O0`↔`-O2`、换平台。
3. **归类**：崩溃？错值？卡死？性能退化？内存增长？（决定工具）
4. **定位**：拿到"首次出错点"，不是"报错点"。
5. **验证**：修后原复现消失，且 sanitizer 干净。
6. **回归**：跑相关测试 + 同类模式排查。

**关键判据**：
- 只在 `-O2` 崩 → 几乎必是 UB。
- 只在多线程崩 → 竞态。
- 只在数据量大时崩 → 越界/溢出/栈深度。
- 每次运行崩溃位置不同 → 内存破坏或竞态。

## 二、崩溃定位

```bash
# 现场
gdb ./app core
(gdb) bt full
(gdb) info registers
(gdb) frame 3
(gdb) info locals
(gdb) x/32xb $rsp

# 多线程
(gdb) thread apply all bt

# 反汇编核对
objdump -d --demangle ./app | less
```

要点：`bt full` 才有局部变量；release 版栈可能被优化掉，需 `-g` 或 `-fno-omit-frame-pointer`。

## 三、内存错误

```bash
# ASan（最常用）
gcc -fsanitize=address -fno-omit-frame-pointer -g -O1 app.c
ASAN_OPTIONS=detect_leaks=1:abort_on_error=1 ./a.out

# UBSan（溢出/移位/对齐/空指针）
gcc -fsanitize=undefined -fno-sanitize-recover=all -g app.c

# TSan（数据竞争，与 ASan 互斥）
gcc -fsanitize=thread -g app.c

# valgrind（无源码也可）
valgrind --leak-check=full --show-leak-kinds=all --track-origins=yes ./a.out
```

读 ASan 报告的顺序：**先看第一处 ERROR**（后续多为连带），再看 `freed by` / `previously allocated by` 两条栈。

## 四、性能

```bash
perf stat -e cycles,instructions,cache-misses,branch-misses ./app
perf record -F 999 -g -- ./app && perf report
perf top

valgrind --tool=cachegrind --cache-sim=yes ./app
```

判读：

| 指标 | 含义 | 处置 |
|---|---|---|
| IPC < 1 | 停顿多 | 查依赖链、cache miss |
| cache-miss 高 | 访问模式差 | 改布局、分块、预取 |
| branch-misses 高 | 分支不可预测 | 去分支、排序、查表 |
| 指令数高但 IPC 好 | 算法问题 | 换算法 |
| sys 时间占比高 | 系统调用多 | 批量、缓冲、`io_uring` |

**严禁**在无数据时改代码。

## 五、卡死 / 无响应

```bash
# 抓栈
gdb -p <pid> -batch -ex "thread apply all bt"
# 或者
cat /proc/<pid>/stack
cat /proc/<pid>/wchan
```

| 现象 | 可能 |
|---|---|
| 全部线程停在同一 mutex | 死锁（查加锁顺序） |
| 停在 `read`/`epoll_wait` | 无数据/事件丢失 |
| 停在自旋 | 无退避忙等 / 原子变量未被其他线程更新 |
| 栈很深且重复 | 无限递归 |

## 六、内存持续增长

```bash
valgrind --leak-check=full ./app             # 明确泄漏
heaptrack ./app                              # 分配热点
# 或周期采样 RSS
```

区分：

- **泄漏**：分配后永不释放 → 查异常路径、提前 return。
- **缓存无界**：有释放但无上限 → 加容量与过期。
- **碎片**：RSS 涨但活跃内存不涨 → 改分配策略/对象池。
- **误判**：分配器未归还 OS → 用 `malloc_trim` 或换分配器验证。

## 七、嵌入式专查

- [ ] 寄存器是否全部 `volatile`？
- [ ] 中断与主循环共享变量是否 volatile + 屏障？
- [ ] 中断内是否调用了不可重入函数？
- [ ] 栈深度是否实测（最坏路径）？
- [ ] 看门狗喂狗点是否可能在死循环里？
- [ ] DMA 缓冲区对齐与 cache 一致性是否处理？

## 八、报告模板

```
现象：<客观描述>
复现：<输入/环境/复现率>
缩小过程：<做了什么，得到什么>
定位：首次出错点 <file:line>，机理 <...>
证据：<sanitizer / 栈 / perf 片段>
修复：<改动>
验证：原复现消失 + sanitizer 干净 + 回归通过
同类排查：<grep 模式与命中数>
```
