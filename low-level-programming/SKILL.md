---
name: low-level-programming
description: '机器层事实与工具：结构体真实布局与对齐、Windows x64 调用约定、UB 的真实触发条件、崩溃现场怎么读、性能计数器怎么看。给命令与偏移量，不讲语言入门。'
---

## 何时加载

- 排查崩溃、越界、堆破坏、数据错位，或解释“这段代码在机器层到底做了什么”。
- 写驱动、协议解析、序列化格式、FFI 结构体，需要确保两端布局一致时。
- 读 perf、VTune、WPA 的输出，或怀疑伪共享、缓存行、内存序问题时。

## 边界

- 纯 Rust 借用与类型问题：rust-programming。
- 上层业务逻辑与接口设计：不加载。

## 值钱的知识

布局与对齐，Windows x64 的默认规则：

- 成员按自身对齐排布，结构体对齐取成员最大值，总大小向上取整到对齐的倍数。`struct { char c; int i; }` 是 8 字节，不是 5。
- 把 8 字节成员放前面、1 字节放后面，通常能省 4 到 8 字节；`char` 打头最费。
- MSVC 默认 `/Zp8`；`#pragma pack(1)` 会取消填充但让成员跨缓存行，只用于磁盘格式，不要用于运行期结构。
- 布尔按 1 字节，但 `BOOL` 是 4 字节；把 C 的 `BOOL` 映射成 `bool` 是经典错位。
- 柔性数组、零长数组、`offsetof` 三者在跨编译器时行为不同，协议头别用。

Windows x64 调用约定：

- 只有一种：前四个整数或指针参数走 RCX、RDX、R8、R9，浮点走 XMM0 到 XMM3，其余压栈。
- 调用者必须在栈上留 32 字节影子空间，少留会在被调方第一次写参时踩栈。
- 返回值：整数在 RAX，浮点在 XMM0，大于 8 字节的结构体由调用者传隐藏指针，走 RCX 之外的寄存器位。
- 栈 16 字节对齐在 `call` 前必须满足，手写汇编最容易错这一条。

调试与检查工具，按可用性挑：

    dumpbin /headers app.exe       看节表、子系统、是否大地址感知
    dumpbin /imports app.exe       看依赖 DLL 与导出符号名
    cdb -g -G app.exe              命令行调试，脚本化断点
    windbg -c "!analyze -v" -z dump 分析转储
    gflags /p /enable app.exe /full 开页堆，抓越界写
    appverif -enable Heaps Handles -for app.exe

崩溃现场读法：先看异常码。`0xC0000005` 是访问违例，读还是写看异常参数第一位；`0xC00000FD` 是栈溢出，看递归或大局部数组；`0xC0000374` 是堆损坏，八成是越界写或重复释放，用页堆复现。调用栈里出现 `ntdll!RtlpAllocateHeap` 通常说明破坏发生在更早。

UB 的真实触发条件（不是“理论上”）：

- 有符号溢出在 `-O2` 下会被当作不会发生，`if (x + 1 < x)` 直接被优化掉。
- 越界访问未定义，但常常“能跑”，直到某次分配换了大小；这类 bug 只能靠 ASan 或页堆抓。
- 未初始化读在 debug 下是 0xCCCCCCCC，release 下是残留值，别拿 debug 现象当结论。
- `memcpy` 重叠区域必须用 `memmove`；某些 CRT 版本 `memcpy` 恰好正确，换版本就坏。
- 严格别名违规（用 `int*` 读 `float` 的内存）在 GCC/Clang 的 `-O2` 下会真的出错，MSVC 宽松。

性能与并发：

- 两个线程写同一缓存行的不同字段，性能能掉一个数量级；把热字段按 64 字节隔离。
- `std::atomic` 默认 `seq_cst`，读多写少时换 `acquire/release` 能省 fence，但别在没证明的情况下换。
- `volatile` 不提供原子性与顺序，只阻止编译器优化；跨线程同步用原子或锁。

## 可执行检查

在本技能目录下执行，脚本路径相对 SKILL.md 所在目录：

    pwsh -File .\scripts\check.ps1 -Path <源码目录>

扫描常见 UB 与移植风险：`sizeof(指针)` 当数组长度、`memcpy` 长度取 `sizeof` 参数、`malloc` 未判空、`strcpy/strcat/sprintf`、结构体跨 `#pragma pack` 使用、`volatile` 当同步用。输出文件与行号，命中即退出码 1。

## 参考文件

- templates\memory-layout.md：定协议结构或核对两端布局时读，含逐字段偏移算法与实例。
- templates\ub-checklist.md：交付前逐条过，按语言与编译器分列。
- templates\debugging-playbook.md：拿到转储或崩溃栈时读，按异常码分派处置步骤。

## 硬约束

- 跨进程或跨语言的结构体，必须在文档里写死偏移与大小，并用 `static_assert` 或运行期断言锁住。
- 不许用 `#pragma pack(1)` 处理运行期结构；要紧凑就重排字段。
- 崩溃结论必须附异常码、模块与偏移；只说“空指针”不算定位。
