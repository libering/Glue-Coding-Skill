# Skill Iteration Rubric / 技能迭代评分手册

Score every iteration of *any* skill in this repo (currently `glue-coding-skill`; future skills follow the same process) against this rubric. The `review` skill (`.lingma/skills/skills/review/SKILL.md`) loads this file as the authoritative **Standards** source whenever the diff touches a `SKILL.md` or any `references/*.md`.
本仓库内任一 skill（当前为 `glue-coding-skill`，未来新增 skill 同理）每次迭代，都须按此手册打分。`review` skill 在 diff 涉及 `SKILL.md` 或 `references/*.md` 时，会将本文件视为权威**Standards**来源。

> 配套方法论：`.lingma/skills/skills/writing-skills/SKILL.md`（TDD 红绿重构 + SDO + 結構模板 + Iron Law）。本手册的「TDD 紀律」轴直接引用其裁决标准。
> 配套流程：見 `README.md` 的 *Iteration Workflow* 小节；分数與 TDD 證據記錄于 `docs/iterations/iteration-log.md` 的 *Iteration Score* 区块，版本變更記于 `CHANGELOG.md`。

---

## 1. Per-Axis Scorecard / 评 分卡

| Axis / 轴 | Minimum (≥ to be READY) | Ideal (5) | Check Method / 检查方法 |
|---|---|---|---|
| **A1. Frontmatter & SDO** | 4 | 5 | Read frontmatter; grep description for "Use when"; verify against [agentskills.io spec](https://agentskills.io/specification) |
| **A2. 结构完整性** | 4 | 5 | Section-by-section presence check (see §3 checklist) |
| **A3. 可执行性** | 4 | 5 | Run / cite every code example; `Test-Path` every referenced file |
| **A4. TDD 纪律** | 3 | 5 | Inspect `docs/iterations/iteration-log.md` for RED baseline + GREEN evidence + REFACTOR loopholes |
| **A5. 迭代卫生** | 5 (hard gate) | 5 | Diff `glue-coding/SKILL.md`/`README.md`/`CHANGELOG.md` version strings; verify changelog entry exists |
| **A6. Token 效率** | 3 | 5 | `wc -w` on `SKILL.md` + each reference; check redundancy across references |
| **A7. Spec 合规** | 4 | 5 | Trace every MUST/MUST NOT to an issue/PRD line; flag uncovered additions |

> 0–5 scale per axis: **0** absent / **1** broken / **2** weak / **3** adequate / **4** solid / **5** exemplary.

---

## 2. Per-Axis Grading Detail / 各轴分级细则

### A1. Frontmatter & SDO
| Score | Meaning |
|---|---|
| 5 | `name` 仅用 letters/numbers/hyphens；`description` ≤500 chars 以 "Use when..." 开头，含具体 triggers/symptoms/contexts，未描述工作流；frontmatter 总长 ≤1024 chars；全文覆盖关键词（错误消息、症状、工具名） |
| 4 | 满足 5 的所有硬性约束，但关键词覆盖或 trigger 具体性稍弱 |
| 3 | description 描述了 *what the skill does*（违反 SDO），或 frontmatter 总长略超 1024 |
| 2 | `name` 含禁用字符，或 description 缺 "Use when"，或无关键词 |
| 1 | frontmatter 字段缺失/格式错误 |
| 0 | 无 frontmatter |

### A2. 结构完整性
| Score | Meaning |
|---|---|
| 5 | 含：Overview / When to Use（含 When NOT to use）/ Core Pattern or Quick Reference（表格或 bullets）/ Implementation 或 inline code / Common Mistakes / 输出核对清单（checkboxes） |
| 4 | 缺 1 个非关键 section（如 Common Mistakes） |
| 3 | 缺 2 个 section，或某 section 内容空泛 |
| 2 | 只有 Overview + 散乱 prose |
| 1 | 仅一段叙事，无法被 agent 索引 |
| 0 | 无结构 |

### A3. 可执行性
| Score | Meaning |
|---|---|
| 5 | 每个 code example 可独立跑通；引用的所有 `references/*.md`、脚本、外部 docs 路径在 repo 内存在；checklist 每项都是可勾选的观测动作 |
| 4 | 例子可跑但缺 1 处 import / setup 声明；或 1 个 reference 路径拼写需推断 |
| 3 | 例子需手动补全才能跑；checklist 含主观项（"适当时..."）|
| 2 | 多个例子不可跑；或引用的 reference 文件不存在 |
| 1 | 例子是伪代码占位；checklist 全为主观 |
| 0 | 无代码、无 checklist |

### A4. TDD 纪律（依 `writing-skills` Iron Law）
| Score | Meaning |
|---|---|
| 5 | `docs/iterations/iteration-log.md` 该版本 section 含：RED 基线 scenario 文档（verbatim 失败行为）+ GREEN 同 scenario 加 skill 后通过证据 + REFACTOR 新 rationalization 与反制 |
| 4 | 上述三项齐全但其中一项描述含糊 |
| 3 | 仅 RED + GREEN，无 REFACTOR 记录 |
| 2 | 仅有「写过测试」声明，无 scenario 内容 |
| 1 | 仅声明已完成 TDD 但无任何证据 |
| 0 | 跳过 TDD；或属纯 reference 类 skill 且未声明豁免 |

> **Reference 类 skill**（纯 API/语法官）可声明豁免 A4，记 5 并在 `docs/iterations/iteration-log.md` 标注 N/A-baseline-exempt。

### A5. 迭代卫生（**硬门禁**）
| Score | Meaning |
|---|---|
| 5 | `glue-coding/SKILL.md` frontmatter `version`、`README.md` 标题版本、`CHANGELOG.md` 最新条目三处一致；`docs/iterations/iteration-log.md` 含評分卡；breaking change 显式标注；引用的 reference 路径未失效 |
| 4 | 三处版本一致但 changelog 条目过于简略 |
| 3 | 三处中两处一致、第三处遗漏（任一不一致直接降级，不得 ≥4） |
| 2 | 版本号两处不一致 **或** 无 changelog 条目 |
| 1 | 版本号三处均不一致 |
| 0 | 无版本号字段 |

> A5 ≤3 触发 Red Flag R1（见 §4），强制 BLOCKED。

### A6. Token 效率
| Score | Meaning |
|---|---|
| 5 | `SKILL.md` 正文 word count 在 budget（getting-started <150；frequent-load <200；其余 <500）；`references/*.md` 之间无重复段落；长 API/语法挪到独立 reference 文件 |
| 4 | 在 budget 内，但有 1 处跨 reference 重复 |
| 3 | 略超 budget（≤10%）或 2-3 处重复 |
| 2 | 显著超 budget 或大量重复 |
| 1 | 极度冗长；redundancy 严重 |
| 0 | 无结构化压缩，全 prose |

### A7. Spec 合规
| Score | Meaning |
|---|---|
| 5 | 每条 MUST / MUST NOT 可追溯到 originating issue / PRD / spec 行号或引用；diff 中无未解释的 scope creep；anti-pattern 与 spec 对齐 |
| 4 | 可追溯但有 1 处 scope creep 已显式标注「experimental, out-of-spec」 |
| 3 | 多处 scope creep 未标注；或部分 rule 无明确来源 |
| 2 | rule 多为「凭直觉新增」，缺来源 |
| 1 | diff 与 spec 严重不符 |
| 0 | 无 spec / 无可追溯性，且未在 `docs/iterations/iteration-log.md` 声明 no-spec |

---

## 3. Self-Evaluation Checklist / 自评核对表

迭代提交前，对照勾选。任一未勾选须在 `docs/iterations/iteration-log.md` 该版本 section 解释原因。

### A1. Frontmatter & SDO
- [ ] `name` 仅含 letters / numbers / hyphens
- [ ] `description` 以 "Use when..." 开头
- [ ] `description` 描述触发条件而非工作流（未做 process summary）
- [ ] frontmatter 总长 ≤1024 chars
- [ ] 全文散布可被搜索的关键词（错误消息 / 症状 / 工具名）

### A2. 结构完整性
- [ ] Overview（1-2 句核心原则）
- [ ] When to Use（含 When NOT to use）
- [ ] Quick Reference（表格或 bullets）
- [ ] Implementation（inline code 或 link 到单独文件）
- [ ] Common Mistakes
- [ ] 输出规范 Checklist（checkboxes）

### A3. 可执行性
- [ ] 每个 code example 已独立跑通
- [ ] 引用的 `references/*.md` 路径存在（`Test-Path` 通过）
- [ ] checklist 每项为可观测动作，无「适当时」模糊表述

### A4. TDD 纪律
- [ ] RED：未加 skill 的 baseline scenario 文档 verbatim 存于 `docs/iterations/iteration-log.md`
- [ ] GREEN：加 skill 后同 scenario 通过证据存档
- [ ] REFACTOR：列出测试中新出现的 rationalization 及对应反制
- [ ]（若 Reference 类 skill）已声明 N/A-baseline-exempt

### A5. 迭代卫生
- [ ] `glue-coding/SKILL.md` / `README.md` / `CHANGELOG.md` 三处版本号字面一致
- [ ] `CHANGELOG.md` 含該版本 changelog 条目，`docs/iterations/iteration-log.md` 含評分記錄
- [ ] breaking change 显式标注（若有）
- [ ] 引用的 reference 路径未失效

### A6. Token 效率
- [ ] `SKILL.md` 正文 word count 在 budget 内
- [ ] 跨 `references/*.md` 无重复段落
- [ ] 长 API / 语法已挪至独立 reference 文件

### A7. Spec 合规
- [ ] 每条 MUST / MUST NOT 可追溯至 issue / PRD / spec 行号
- [ ] diff 中的新增条目已标注来源（experimental 显式标注）
- [ ] 无未解释的 scope creep

---

## 4. Red Flags — Immediate Rejection / 即 时拒绝标准

If ANY of the following is true, **BLOCKED** regardless of axis scores:
若以下任一为真，**无论各轴分数如何均判定 BLOCKED**：

- 🚫 **R1. 版本号不一致**：`glue-coding/SKILL.md` frontmatter `version`、`README.md` 标题版本、`CHANGELOG.md` 最新条目三处任一不一致（A5 ≤3）。
- 🚫 **R2. frontmatter 损坏**：缺 `name` 或 `description`，或 frontmatter 非 valid YAML，或总长 >1024 chars。
- 🚫 **R3. 引用悬空**：`glue-coding/SKILL.md` 或任一 `references/*.md` 引用的路径在 repo 内 `Test-Path` 失败且未标注为外部 URL。
- 🚫 **R4. Iron Law 违反**：迭代改动了 `SKILL.md` 但 `docs/iterations/iteration-log.md` 无该版本的 RED 基线证据（Reference 类 skill 须显式声明 N/A-baseline-exempt）。
- 🚫 **R5. 反模式回归**：diff 重新引入已被前一版本显式列为 MUST NOT 的反模式（如重新启用 `Date.now()` 作幂等键）。
- 🚫 **R6. 授权违规**：新引入的参考材料 / 依赖 license 不满足 `references/security-patterns.md` §4.3 的 Permissive-only 约束（GPL/AGPL/SSPL 等）。
- 🚫 **R7. 安全回归**：diff 删除或弱化 PII redaction / idempotency / circuit breaker / schema validation 任一硬性规则而无替代方案。

---

## 5. Scoring Scale & Gates / 评分尺度与闸门

### Aggregate
对 7 轴分别打分（0–5），记录于 `docs/iterations/iteration-log.md` 该版本 section 的 *Iteration Score* 块：

```markdown
### Iteration Score / 迭代评分 — vX.Y
| Axis | Score | Evidence / 证据 |
|---|---|---|
| A1 Frontmatter & SDO | 5 | frontmatter verified ≤1024 chars; description starts "Use when..." |
| A2 结构完整性         | 5 | all sections present (Overview, When to Use, Quick Ref, Implementation, Common Mistakes, Checklist) |
| A3 可执行性           | 4 | 1 example needs manual import補全 |
| A4 TDD 纪律           | 4 | RED+GREEN+REFACTOR recorded, REFACTOR description vague |
| A5 迭代卫生           | 5 | v2.4 consistent across SKILL.md/README/CHANGELOG; changelog entry present |
| A6 Token 效率         | 4 | in budget, 1 cross-reference redundancy |
| A7 Spec 合规          | 5 | all MUST/MUST NOT trace to issue #N |
| **Worst issue**       | — | A3: example 在 imports 完整前不可跑 |
| **Gate**              | **READY** | all ≥4, no Red Flag |
```

### Gates
| Gate | Condition | Action |
|---|---|---|
| ✅ **READY** | all axes ≥4 AND no Red Flag触发 | 可发布；`CHANGELOG.md` 标记本版本为 released |
| 🟡 **NEEDS WORK** | 任一轴 ∈ [2,3] AND no Red Flag | 不可发布；列出 worst issue 并指定修订人/時间；返回 REFACTOR |
| 🚫 **BLOCKED** | 任一轴 ≤1 OR 任一 Red Flag 触发 | 拒绝合并；必须修正后重跑 review；不得记为 released |

### Worst Issue
每份评分块必填一行 **Worst issue**，指出本迭代最值得优先修复的单一问题（即便 READY 也填），便于下一迭代聚焦。

---

## 6. Workflow Integration / 流程整合

1. 编辑 `SKILL.md` 或 `references/*.md`。
2. 跑 `.lingma/skills/skills/review/SKILL.md` 以 `<fixed-point>...HEAD` 比较（fixed-point 通常为上一版本 tag，如 `v2.3`）。
3. Review 的 **Standards** sub-agent 会读本 rubric；**Spec** sub-agent 会读 originating issue / PRD。
4. 把双轴报告与 7 轴分数填入 `docs/iterations/iteration-log.md` 頂部，並同步更新 `CHANGELOG.md`。
5. 按 Gate 结果决定 / 修订 / 重新评分，直到 READY 才能 push tag。
