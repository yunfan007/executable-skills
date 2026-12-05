# 取证信号目录

> 强度说明：**强** = 可单独定性；**中** = 需 2 项以上同向；**弱** = 仅作加权，不可单独定性。

## 一、声明层（最强，先找）

| 信号 | 取证 | 指向 | 强度 |
|---|---|---|---|
| 提交尾部署名 | `git log --format='%B' \| grep -iE 'co-authored-by: (copilot\|claude\|cursor\|codex)'` | 直接生成 | 强 |
| `Generated with ...` 标记 | 同上，grep `generated with` | 直接生成 | 强 |
| AI 分支前缀 | `git branch -a` 含 `claude/`、`copilot/`、`cursor/` | 工具在用 | 中 |
| AI 工具配置入仓 | `.cursorrules`、`.cursor/`、`.claude/`、`CLAUDE.md`、`.github/copilot-instructions.md`、`AGENTS.md`、`.aider*`、`.continue/`、`.windsurf/` | 工具在用 | 弱（不等于生成） |
| git notes / trailers | `git log --format='%(trailers)'` | 直接生成 | 强 |
| PR 模板化描述 | 看 PR 正文：Summary/Changes/Test plan 三件套、被动语态 | 生成或套模板 | 弱 |
| 提交信息风格突变 | 与该作者历史风格断裂（口语→结构化） | 辅助 | 弱 |

**纪律**：声明层只覆盖"显式披露"部分，是占比的**下界**，不是估计值。

```bash
# 一次性统计已声明提交占比
total=$(git rev-list --count HEAD)
declared=$(git log --format='%H %B' | grep -ciE 'co-authored-by: (copilot|claude|cursor|codex)|generated with')
echo "$declared / $total"
```

## 二、时序与形态层（中等）

| 信号 | 取证 | AI 倾向 | 人工倾向 |
|---|---|---|---|
| 单次提交行数分布 | `git log --numstat --format='%H'` 聚合 | 双峰（极小 / 极大） | 中间集中 |
| 新建文件完整度 | `git log --diff-filter=A --numstat` | 创建即含实现+测试+文档 | 先骨架后补 |
| 提交间隔 | `git log --format='%at'` 差分 | 短时连续多个完整提交 | 间隔不均 |
| 修改模式 | 增删行比例 | 大块新增 | 大量小修小补 |
| 返工痕迹 | 查看 diff 中注释掉的行、TODO 密度 | 少，或"生成-报错-重生成"循环 | 中间态多 |
| 同批一致性 | 同目录多文件风格 | 突然完全统一 | 随年份漂移 |
| 测试同步性 | 测试与实现是否同提交诞生 | 是，且覆盖率整齐 | 滞后，有缺口 |
| 时间分布 | `git log --format='%ad' --date=hour` | 深夜/碎片时段产出大块完整代码 | 与工时相关 |

```bash
# 提交规模分布（总行数分桶）
git log --numstat --format='C' | awk '
  /^C/{if(s)print s; s=0; next}
  NF==3{s+=$1+$2}'
# 新建文件的行数 Top 30
git log --diff-filter=A --numstat --format='' | sort -k1 -nr | head -30
```

## 三、文本特征层（弱，仅加权）

### AI 倾向

- 注释密度高且句式统一（"该函数用于……"），或注释/代码比例固定。
- 文档齐全但实现空壳（README 详尽，函数体 `todo!()`）。
- 防御性过量：对内部函数、对不可能为空的值仍判空。
- 错误处理机械统一：每个 catch 都 log+rethrow，无差异化。
- 命名"过于正确"：长而完整、无缩写、不用项目惯用简称。
- 行宽整齐（80/100），空行分组规律一致。
- 注释含"请确保""这样可以避免""注意："等说明性口吻。
- 中文注释混用英文标点，或出现 `—`、`✅`、`⚠️`。
- 过度抽象：单用途却写三层 trait/interface。
- 残留对话痕迹：`// 以下是根据您的要求修改后的版本`。

### 人工倾向（反信号）

- 拼写错误、大小写不一致、同义命名并存（`userId`/`user_id`/`uid`）。
- 情绪化注释（`// 这里很丑但先这样`、`// 别问我为什么`）。
- 带人名的 TODO（`// TODO(wang): 等接口`）。
- 复制粘贴后的局部变异（相似块，改了零星几处）。
- 调试残留：注释掉的 `print`/`console.log`/`debugger`。
- 长期演化层次：新代码沿用旧风格而非全库统一。
- 使用项目自研工具函数而非标准库等价物。
- 提交信息口语化（`试试`、`改一下`、`typo`）。

## 四、必剔除项（污染源）

| 项 | 原因 |
|---|---|
| `*.pb.go`、`*_pb2.py`、`*.g.cs` | 编译器生成，非 LLM |
| `package-lock.json`、`Cargo.lock`、`yarn.lock` | 机器生成 |
| 迁移脚本、ORM 生成文件 | 框架生成 |
| 脚手架模板 | 工具生成 |
| 纯格式化提交（`--ignore-all-space` 后为空） | 噪声 |
| 第三方 vendored 代码 | 非本方产出 |

## 五、误判对照

| 误判 | 纠正 |
|---|---|
| 整洁 = AI | 资深工程师同样整洁；需配时序证据 |
| 注释多 = AI | 团队可能强制注释覆盖 |
| 一次 2000 行 = AI | 可能是导入历史仓库或批量格式化 |
| 风格统一 = AI | 可能是同一人或统一格式化工具 |
| 有 `.cursorrules` = 代码是 AI 写的 | 只证明装了工具 |
| 结构化提交 = AI | 团队可能强制 Conventional Commits |
