---
name: skill-router
description: '技能选择与串联：六步判定定主技能，按产物判而不按主题判，一条任务只给一个主技能；跨阶段时给顺序与交接物。含索引漂移与“该有分界却没写”的自动检查，全库只维护这一张表。'
---

## 何时加载

- 任务同时像两个以上技能（“评审并修掉”“给这份周报润色”“这个报错顺便看看设计”）。
- 任务跨阶段，需要交接物（复现记录 → 补丁 → 评审 → 回归用例）。
- 用户直接问“这事该用哪个技能”，或问“这两个有什么区别”。

## 边界

- 用户已经点名技能：直接用，router 退场，不做二次确认。
- 只有一个技能明显对得上：直接进它。调用 router 本身是开销，能省就省。
- router 不干活：不读代码、不改文件、不写文档、不替代任何技能的正文。它只输出主技能、顺序、交接物。

## 值钱的知识

判定六步，每步都可能早停。停在第一步就够的情况占多数。

第 0 步，看有没有点名。点了就用，不评估“是不是更该用别的”。

第 1 步，问产物是什么。产物决定技能，主题只决定语气。“Kotlin 项目启动慢”的产物是缺陷定位，不是语言教程；“给 Rust 项目写周报”的产物是报告，不是 Rust 建议。

第 2 步，问证据在哪一步。没有可复现命令，就不许走 code-fixing 的“修”，只能走 code-review 的“评”；没有 diff，code-review 无从下手；没有 git 历史，ai-code-ratio-analysis 不成立。判据是证据，不是意愿。

第 3 步，问读者是谁。同一份事实：给同行看 → tech-writing；给上级看 → work-report-writing；只改语感且读者是普通读者 → prose-polishing；要做成一本书 → handbook-writing。

第 4 步，问是不是只换语体。只换语体就停在表达层技能，别升级成结构重写；反过来，结构塌了却只做润色，等于给危房刷漆。

第 5 步，问是否跨阶段。跨就选流水线，不跨就给单一技能。

第 6 步，问能否并行。写不同文件、互不读对方产物，才能并行；其余一律串行。

索引表是唯一的登记处。

| 技能 | 产物 | 进入信号 | 排除信号 |
|---|---|---|---|
| skill-router | 主技能 + 顺序 + 交接物 | 两技能都像、跨阶段、问该用哪个 | 已点名技能 |
| rust-programming | 改对 Rust 代码 | 借用报错、async 不 Send、crate 拆分 | 只是要评 diff；只问生态新闻 |
| low-level-programming | 机器层定位 | 崩溃转储、UB、结构体布局、FFI、伪共享 | 上层业务逻辑问题 |
| code-review | 三档结论与逐条意见 | 有 diff/PR，要“能不能合” | 要动手改；只想吐槽 |
| code-fixing | 复现命令 + 最小补丁 + 回归证据 | 有报错/失败用例，要修 | 无复现条件；只想评估质量 |
| functional-testing | 可机检的用例表与缺陷单 | 新功能验收、回归范围、缺陷单 | 压测、渗透、单测重构 |
| ai-programmer-spec | 阶段门禁与交付清单 | 从零起项、接陌生仓库要流程 | 日常迭代中的单点任务 |
| autonomous-task-execution | plan 状态机与跑完的证明 | “直接做完、别问我”，几十轮工具调用 | 触碰发布/付费/凭据，需逐轮确认 |
| ai-code-ratio-analysis | 区间估计 + 置信度 | 要估 AI 参与比例 | 要判代码质量；要追个人责任 |
| code-roast | 只读快评 | 明确要吐槽、要乐子 | 要整改方案；要打分 |
| gui-design | 界面规格、tokens、五态 | 定布局密度、字号、对比度、控件选型 | 品牌 VI、插画、海报 |
| tech-writing | 事实与结构 | 方案、调研、设计文档、操作指南 | 周报述职；小说；纯排版转换 |
| work-report-writing | 可核对的产出与风险 | 日报周报、复盘、述职、进度通报 | 技术方案；对外文案 |
| handbook-writing | 多章一致性与编号 | 多章手册、教程、整本书 | 单篇文档；小说 |
| web-novel-writing | 规划与章节正文 | 小说设定、章节、连载节奏 | 已有稿只润色；非虚构 |
| prose-polishing | 语感打磨 | 有稿要“读着顺”，不改情节 | 从零写；要改结构 |
| legal-reading | 结构化 JSON 与义务表 | 法规、条例、合同条款要拆 | 要法律意见；纯文字润色 |

歧义对：每行只说“凭什么分开”和“选错会怎样”。高频误判就这几对。

| 歧义对 | 分界 | 选错的代价 |
|---|---|---|
| code-review × code-fixing | 出意见 / 出补丁 | 评了不改问题留着；或改了没人把关 |
| code-review × code-roast | 要可执行意见 / 要情绪 | 把段子当工单，或把工单写成段子 |
| code-fixing × functional-testing | 修这一个 / 建一套用例体系 | 用一次性脚本冒充回归集 |
| rust-programming × low-level-programming | 借用与类型设计 / unsafe 与布局 | 在借用层反复改，真凶在 ABI |
| rust-programming × code-review | 给改法 / 给结论 | 评审里塞整段重写 |
| tech-writing × work-report-writing | 事实与论证 / 进展与求助 | 周报写成方案，方案写成流水账 |
| tech-writing × prose-polishing | 结构与命题 / 语感 | 结构塌了却只润色 |
| prose-polishing × web-novel-writing | 改表达 / 改情节 | 润色时动了人物关系 |
| prose-polishing × work-report-writing | 给读者读 / 给上级看 | 周报被润出文学腔 |
| tech-writing × web-novel-writing | 无叙事 / 有叙事 | 报告里出现场景描写 |
| handbook-writing × web-novel-writing | 知识结构 / 叙事结构 | 手册按章节悬念排 |
| ai-code-ratio-analysis × code-review | 估来源构成 / 判好坏 | 用“像 AI 写的”代替缺陷证据 |
| ai-programmer-spec × autonomous-task-execution | 全流程门禁 / 单任务跑完 | 单点修 bug 也走六阶段 |
| ai-programmer-spec × code-review | 项目级节奏 / 单次合并 | 每个 PR 都要求阶段确认 |
| autonomous-task-execution × code-fixing | 多步无人值守 / 单点修复 | 为一行改动写状态机 |
| legal-reading × tech-writing | 外部强约束结构 / 自建论证 | 把法条改写成散文，丢了但书 |
| gui-design × ai-programmer-spec | 界面规格 / 工程流程 | 用流程替代对比度实测 |

五种流水线。router 唯一不可替代的就是这里——顺序与交接物。

1 缺陷链：code-fixing（复现 → 补丁）→ code-review（只评这个补丁）→ functional-testing（补回归）。交接物：`repro.md`（命令、输入、环境、稳定性）、diff、回归用例 CSV。
2 文档链：tech-writing（事实与结构）→ prose-polishing（仅当是给人读的长文）→ 回 tech-writing 的脚本复检。交接物：md 稿。
3 界面链：gui-design（tokens 与五态）→ 实现 → 同一份 `design-tokens.json` 喂回检查脚本。交接物：tokens.json、五态清单。
4 结构链：外部约束走 legal-reading，自建体系走 handbook-writing，验证用 functional-testing。三者都产“结构”，但依据不同：法条不能改，手册要自洽，用例要可执行。
5 起项链：ai-programmer-spec 当主，产出阶段门禁与交付清单；进入日常迭代后它让位给上面的具体技能。

并行与串行的三条规则：同一文件不同时改；后一步要读前一步产物的必须串行；素材采集、独立模块的只读分析可以并行。

回退四种，不许硬撑：

- 缺一个关键信息 → 只问一个问题。问顺序固定：产物、读者、平台。问三个以上说明还没想清。
- 主技能缺前置证据（要评没 diff、要修没复现）→ 降级到能产出证据的那一步，别假装能评。
- 产物不可验证（“优化一下”）→ 退回上一阶段把验收判据写出来。
- 范围超出 → 切分。一条任务塞四个技能，四个都做不深。

输出格式固定。单技能三行，多阶段加一张表，末尾一行“为什么不选 X”。

    主技能：code-fixing
    顺序：code-fixing → code-review → functional-testing
    交接物：repro.md、diff、tests\regression.csv
    不选 code-review 为主：现在还没有能通过的用例，评不出结论

五种反模式，出现即判错：

- 按关键词指派。“出现 Rust 就上 rust-programming”，而任务是写周报。
- 一条任务给多个主技能。并列五个等于没判。
- 跨阶段预判。第一步还没产物就规划第四步的验收。
- 用 router 代替读技能正文。判完还是要读那个技能的 `SKILL.md`。
- 判不出来硬指派。缺信息就说缺什么，别猜。

八种常见说法，直接给答案。真实输入大多长这样，先在这张表里找，找不到才走六步。

| 用户原话 | 判定 | 为什么不选另一个 |
|---|---|---|
| 这个 PR 能不能合 | code-review | 不是 code-fixing：没有失败现象，没有东西可修 |
| 合完之后线上 OOM 了 | code-fixing 主，low-level 辅 | 不是 code-review：已经有现象，缺的是复现 |
| 评审顺便把 bug 修了 | code-review → code-fixing 串行 | 不并列：先有意见才有修改目标 |
| 把这份 API 文档写成人能看的 | tech-writing | 不是 prose-polishing：问题在结构与命题，不在语感 |
| 这份周报别那么像 AI 写的 | work-report-writing 主，prose-polishing 辅 | 主技能管数字与风险，辅技能只管套话 |
| 给新功能设计界面并实现 | gui-design → 实现 → 回检 tokens | 不是直接写界面：先有 tokens 与五态 |
| 这些文件里哪些是 AI 写的 | ai-code-ratio-analysis | 不是 code-review：问的是来源构成，不是质量 |
| 把这个仓库的 17 个技能整理一遍 | 不进 router | 元任务，没有对应技能，直接做 |

混合产物怎么办：一条任务同时要方案和代码时，拆成两次交付，先方案后实现，不合并成一份“方案+代码”。理由是验收标准不同——方案看判断，代码看能不能跑。

交接物规范，四类，字段固定。少了字段，下一步就会猜。

| 交接物 | 必含字段 |
|---|---|
| `repro.md` | 命令、输入、环境（版本/时区/并发）、稳定性（N 次中失败几次）、首条失败输出 |
| diff | base 与 head 的提交号、改动行数、源文件与测试文件数 |
| 用例 CSV | ID、功能点、前置、步骤、预期、优先级、类型 |
| `design-tokens.json` | 色对（fg/bg/用途）、间距数组、字号数组 |

## 可执行检查

在本技能目录下执行，脚本路径相对 SKILL.md 所在目录：

    pwsh -File .\scripts\check.ps1

两项检查。第一项，索引表与磁盘一致：表里每个技能的目录、`SKILL.md`、`scripts\check.ps1`、`## 边界` 四样齐全；磁盘上有但表里没有的技能会被列出。第二项，歧义对覆盖：按各技能 description 的字符二元组算相似度，相似度超阈值的技能对，必须在上面的歧义对表里有一条；缺哪对就列出该对与相似度。任一项不过退出码 1。

第二项防的是两个技能抢同一个活：描述高度重合时，人看不出来，相似度算得出来。

## 参考文件

无模板。路由表只有这一张，不另发文件。

## 硬约束

- 全库只许存在这一张路由表。别处再写第二张，等于制造下一次不一致。
- 一条任务只给一个主技能，附属不超过两个，且必须写明分工。
- 不给“建议都看看”这类并列结论；判不出来时，说清缺哪个信息才能判。
