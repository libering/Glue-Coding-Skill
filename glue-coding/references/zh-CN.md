# 胶水编程 / 拼好码 — 中文摘要 (Chinese Companion)

> 本文件是 `SKILL.md` 英文正文的**中文摘要**，供中文使用者快速对照。权威规范以英文正文为准；两者冲突时以英文版为裁决标准。本摘要随主版本同步更新。
> 方法论出处：[tradecatlabs/vibe-coding-cn](https://gitlab.com/tradecatlabs/vibe-coding-cn)（MIT）——胶水编程 → 拼好码概念原产地；本 skill 是其「连接实现层」的工程化产物。

## 定位：胶水编程与拼好码

胶水编程（Glue Coding）是"连接实现层"的方法：复用成熟组件，只写必要的连接、适配、编排与业务胶水代码。拼好码是它的超集——在"连接"前后扩展了完整的工程闭环：

```
拼好码 = 需求语言化 + 成熟能力发现 + 复用方案评估 + 适配边界设计
       + 胶水编程 + 能力编排 + 业务逻辑表达 + 工程门禁 + 可替换/可回滚治理
```

一句话定义：优先复用成熟方案，只写必要的连接、编排、适配、隔离与业务代码，用最低成本交付稳定、可替换、可回滚的业务系统。它不是"少写代码"的偷懒方法，而是把工程资源集中到业务价值上。

## 决策顺序（六级阶梯，走到第一级可行的就停）

0. **宿主清单与运行时盘点**——先读 `package.json` / `pyproject.toml`（`CJS`/`ESM`、运行时版本、现有依赖）；优先复用宿主已有且兼容的方案（如 `valibot`、`undici`、`cockatiel`、`pino`、Node 原生 `fetch`），避免重复装库
1. **官方 / 平台 / 事实标准能力**（托管服务、框架内置）——仅当覆盖实际输入域才算可行（自由文本处理含非 ASCII/CJK 时，先验证覆盖）
2. **成熟且持续维护的开源库或稳定托管服务**——必须先过信誉门禁（`dependency-evaluation.md` 记分卡）
3. **已采用方案的配置、插件、扩展点**
4. **薄胶水**——连接、编排、适配；业务规则留在本地
5. **自研**——仅作为经论证的例外，必须走偏离协议

默认答案是第 0–2 级（宿主现有栈或成熟库）；自研是必须为自己辩护的例外。

## 偏离协议（自研前必填）

1. 评估过哪些成熟候选？各自败在哪条关键约束（功能 / 兼容 / 安全 / 部署 / 维护）？
2. 自研的成本、风险、复杂度对比最优候选如何？
3. 测试与验证计划是什么？
4. 替换与回滚路径——日后如何换回库方案？

供应链不可观测（无维护记录、无安全历史、无真实使用）的候选**禁止复用**——换一个候选评估，而不是拿缺口当自研借口。

## 工程门禁（AI 不能自证正确）

凡是能变成检查的规则就必须变成检查：测试、类型、运行时 schema 验证、lint、CI、脚本。用命令输出作证据，不用口头保证；验收测试必须包含输入域硬案例（如中文标题等自由文本处理），而非仅快乐路径。仅提出测试或 audit 不算已执行门禁：未运行就标 pending；不得捏造记分卡数值、audit 结果或命令输出，未运行标 **unverified**。

## 输出检查清单（中文对照）

先辨识真实边界（纯本地确定性 / OS 子进程 / 同步或异步网络 / 流 / 供应商迁移）。逐项按实际适用性处理：仅在满足且本地验证后勾选；不适用写 `N/A — <理由>`；未运行或未完成保持 `[ ]`。不得为了勾选而新增字段、错误码或基础设施。纯确定性函数通常将幂等存储、韧性、异步资源、追踪传播标为 `N/A`。

- [ ] **宿主盘点与能力搜索已完成** — 已执行第 0 级宿主清单审计；新引入依赖已展示信誉记分卡（复用宿主现有依赖可标 `N/A`）
- [ ] **集成前展示透明声明** — 按 release 检查 license + 核心 API 签名（仅复用宿主现有包可标 `N/A`）
- [ ] **不受信任的外部边界都有运行时 schema 验证**（宿主校验器或 `zod` / `valibot` / `pydantic`）；Webhook 先验原始字节 HMAC 再 `JSON.parse`，流/大载荷限制尺寸，禁止无界全量 `.parse()`
- [ ] **重试或改状态的外部操作具备幂等**：确定性键 + 原子分布式租约（区分 `IN_FLIGHT` 与 `COMPLETED` + CAS owner token TTL，存储有超时与熔断）；**严禁**在超时等不确定结果上 `DEL` 或释放锁（`security-patterns.md`）
- [ ] **按边界配置韧性**：每次外部调用/子进程都必须限时（尝试超时 < 外层熔断超时、共享 `AbortSignal`，**严禁**对调用方主动取消或 `4xx` 校验错进行重试或计入熔断）；带抖动重试与熔断（`p-retry`/`tenacity`/`opossum`/`pybreaker` 或宿主 `cockatiel`）**仅**用于安全读、幂等操作或可证明未路由错（**禁止**对非幂等写超时/`500`/`502`/`504` 重试）；OS 子进程用 `shell: false` + `argv`、同时排空 `stdout` 与 `stderr`、等待进程组回收后再清理临时目录（`security-patterns.md` §4.3）
- [ ] 无手写韧性代码（无 `setTimeout` 重试循环、无自制熔断器）
- [ ] 每种实际失败模式都有类型化错误并实际抛出（`UPSTREAM_UNAVAILABLE` / `TIMEOUT` / `VALIDATION_FAILED` / `IDEMPOTENCY_CONFLICT`）；权威读/写须 fail-closed，严禁伪造 `success: true` 占位降级
- [ ] 适配器内无重业务逻辑
- [ ] 存在长生命周期异步资源时：awaited `init()`、无模块级 fire-and-forget / `createClient()`、注册 `close()` 优雅关停
- [ ] 日志前先脱敏（循环引用安全 `WeakSet`、strip HTTP 传输对象、`Bearer`/query 密钥scrub）；不记录原始载荷
- [ ] 跨服务边界传播 W3C `traceparent`
- [ ] 适配器导出唯一命名：schemas、类型、错误类、核心函数
- [ ] 第三方类型不泄漏进核心领域模型；替换既有供应商/库时须验证语义等价性（Golden Parity Vectors）与 <60s 回滚开关
- [ ] 默认只采宽松许可证（**含传递依赖树已实扫**）：MIT / Apache-2.0 / BSD，必须实际跑过 `npm ls --all` / `license-checker` / `pip-licenses` 验证直接与传递依赖；仅查过网页摘要而未本地扫 lockfile 时必须保持 `[ ]`（`unverified`）。copyleft 或 source-available（GPL/AGPL/SSPL/BUSL/Elastic/FSL）须用户显式签核
- [ ] 机器门禁已运行：测试通过（含输入域硬案例、超时/并发竞争/管道排空故障案例，非仅快乐路径）、lint 与供应链审计已跑并引用输出（仅提出检查保持 `[ ]`）
- [ ] 若自研了核心能力，偏离协议已填写
- [ ] 对上游代码零修改——库是不可变黑盒

## 常见误区速查

| 误区 | 修正 |
|---|---|
| `setTimeout` 手写重试循环 | 用 `p-retry` / `tenacity` 或宿主等价库（`integration-patterns.md`） |
| 模块级 `new Redis(...)` / `createClient()` 破坏 mock 与关停 | 异步工厂 `init()` + 依赖注入 + `close()` |
| 对非幂等 `POST` 超时/`5xx` 重试，或超时后直接 `DEL` 锁 | 仅重试可证明未路由错误；保留 fail-closed `AMBIGUOUS`/租约 TTL（`security-patterns.md` §2.2） |
| 把调用方取消当作上游超时，或子进程未读 `stdout` 造成 64KB 死锁 | 排除调用方 `AbortError`；`shell: false` 并并发排空 `stdout`+`stderr` |
| 时间戳幂等键测试通过、生产重试重复 | 确定性键 + 原子 Lua CAS 存储（`security-patterns.md`） |
| GPL 组件「进程隔离就安全」 | 隔离不是法律安全——签核或改用宽松许可 |
| 提示词写了复用、代码仍在手写 | CI 机器门禁：grep `setTimeout.*retry` 与 `Date.now()` 幂等键 |
| 「不到 50 行、stdlib 能解」→ ASCII-only 代码静默吞掉中文标题 | 先问输入域；难点在数据（转写/编码/locale）时成熟库是默认 |
| 为了勾选清单，给纯函数强加幂等键、`init()/close()` 或网络错误码 | 不适用写 `N/A`＋理由；清单只适用于真实边界 |
| 宿主已有 `valibot`/`fetch` 却硬加 `zod`/`node-fetch`，或仅看网页摘要就勾许可证 | 先跑第 0 级宿主盘点；未实扫 lockfile 前许可证保持 `[ ]` `unverified` |
| 未运行却声称测试或 `npm audit` 已通过 | 标 pending/`unverified`；实际执行并引用输出后才可勾选 |

## 参考文件指引

| 文件 | 何时加载 |
|---|---|
| `dependency-evaluation.md` | 采纳任何依赖前——信誉记分卡、红旗清单、许可证分类 |
| `integration-patterns.md` | 写适配器——重试 / 熔断 / 限流 / 追踪传播代码 |
| `security-patterns.md` | Webhook 与事件——幂等、脱敏、供应链、授权合规 |
| `mcp-integration.md` | 构建 MCP 服务器——工具 schema、错误契约、认证规则 |
