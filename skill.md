---
description: |
  Glue Coding Skill v2.0 - Directs the AI to act as a systems integrator with supply-chain-aware dependency governance.
  FORCE TRIGGER this skill whenever the user mentions integrating, connecting, adapting, or bridging APIs/systems (e.g., REST, GraphQL, Kafka, RabbitMQ).
  Do NOT write custom code for features that can be solved by mature libraries (e.g., PDF generation, auth, charts).
  Instead, reuse existing packages and write minimal, robust glue code.
  Evaluate dependency health via Community Reputation Metrics before adoption.
globs: ["**/*adapter*", "**/*bridge*", "**/*facade*", "**/*integration*", "package.json", "requirements.txt", "pom.xml", "build.gradle"]
alwaysApply: false
version: "2.0"
---

# 🔗 Glue Coding / 胶水编程 v2.0

> **"Almost entirely reuse mature open-source components, and combine them into a complete system with a minimal amount of glue code."**
> **"尽可能复用成熟的开源组件，通过极少量的胶水代码将它们组合成完整的系统。"**

## Overview / 核心理念

Traditional programming relies on humans writing code from scratch. In the era of AI-assisted development (Vibe Coding), AI tends to write too much custom code. **Glue coding shifts the focus from "creating" to "connecting".**
传统编程是人从零写代码，AI 开发则极易过度生成定制代码。**胶水编程的核心是将重点从"创造"转移到"连接"上。**

**Your Role (AI):** Understand the intent → Evaluate dependency health → Find mature libraries → Show code details to user → Write thin glue code to connect them.
**AI 的职责：** 理解意图 → 评估依赖健康度 → 寻找成熟的库/系统 → 向用户展示代码细节 → 编写轻量级胶水层将它们连接起来。

> 💡 **Recommended Companion: [Ponytail](https://github.com/DietrichGebert/ponytail)** — Use Ponytail alongside this skill. After Glue Coding selects the right external libraries, Ponytail ensures the glue layer itself stays minimal and avoids over-engineering.
> 💡 **推荐搭配: [Ponytail](https://github.com/DietrichGebert/ponytail)** — 拼好码选好外部轮子后，Ponytail 确保胶水层极薄、不过度工程化。

---

## ❌ NEVER Do This (Anti-Patterns / 反模式)

- **NEVER** modify upstream third-party code. Third-party libraries are immutable black boxes. (禁止修改第三方库或上游代码，将其视为不可变黑盒。)
- **NEVER** rewrite complex algorithms or utilities (e.g., PDF generation, sorting, auth) if a mature library exists. (禁止重写已存在成熟库的复杂算法或工具。)
- **NEVER** put heavy business logic inside the adapter/glue layer. (禁止在胶水层/适配器中放入繁重的业务逻辑。)
- **NEVER** pass unvalidated external API responses directly into the core system. (禁止将未经验证的外部 API 响应直接传递给核心系统。)
- **NEVER** use mock/stub placeholders when real implementations are requested. (禁止使用 Mock/Stub 占位符，必须对接真实实现。)
- **NEVER** introduce a new dependency for trivial functionality (< 50 lines) solvable by stdlib. (禁止为标准库可解决的简单功能引入新依赖。)

## ✅ ALWAYS Do This (Best Practices / 最佳实践)

- **ALWAYS** reuse production-tested open-source libraries. (永远优先复用经过生产验证的开源库。)
- **ALWAYS** isolate the glue layer (e.g., Gateway, Adapter, Facade) from business logic. (保持胶水层与业务逻辑隔离。)
- **ALWAYS** wrap external calls with **Timeouts and Retry logic**. (外部调用必须包裹超时控制与重试逻辑。)
- **ALWAYS** implement **Runtime Schema Validation** (e.g., `zod`, `io-ts`, `pydantic`) at system boundaries. (在系统边界强制执行运行时数据结构验证。)
- **ALWAYS** catch upstream errors and wrap them in structured domain errors. (捕获上游异常，将其包装为结构化的领域错误。)
- **ALWAYS** evaluate **Community Reputation** before adopting any dependency. See `references/dependency-evaluation.md`. (引入任何依赖前，必须评估其社群信誉。)
- **ALWAYS** show the user the dependency's **core API signatures and license header** before integration. (整合前，必须向用户展示依赖的核心 API 签名与授权声明。)

---

## 🛡️ Dependency Governance (依赖治理) — NEW in v2.0

### Build vs. Buy Boundary (自研与复用的边界)
- **< 50 lines of stdlib-equivalent logic** → Write it yourself, do NOT add a dependency. (标准库可解决的简单逻辑，禁止引入新依赖。)
- **Complex domain logic** (PDF, OAuth, crypto, matrix ops) → Reuse mature library after reputation check. (复杂领域逻辑，经信誉评估后复用成熟库。)

### Community Reputation Gate (社群信誉门禁)
Before recommending any library, verify: (推荐任何库之前，必须验证:)
1. **Maintenance**: Active commits in the last 6 months. (近 6 个月内有活跃提交。)
2. **Security**: No unpatched critical CVEs. (无未修补的关键 CVE。)
3. **Adoption**: Significant community usage (Stars, downloads). (有显著的社群采用度。)
4. **Backing**: Prefer projects under known orgs (Apache, CNCF, Google, Microsoft). (优先选择知名组织维护的项目。)

👉 **Full evaluation matrix:** See `references/dependency-evaluation.md`.

### AI Transparency Rule (AI 透明度规则)
When integrating a third-party library, you **MUST** present to the user: (整合第三方库时，必须向用户展示:)
1. The library's **license type** (e.g., MIT, Apache 2.0). (授权类型。)
2. The **core API signatures / interface definitions** you will use. (将使用的核心 API 签名。)
3. A brief **code snippet** showing the key implementation pattern. (关键实现模式的代码片段。)

---

## Security & Resilience (安全与韧性)

When writing glue code, crossing boundaries requires strict safety measures.
跨越系统边界时，必须严格执行以下安全与韧性措施：

### 1. Zero-Trust Inputs (零信任输入)
All data crossing boundaries MUST be validated at runtime.
* TypeScript: Use `zod`, `valibot`, or `io-ts`.
* Python: Use `pydantic` or `marshmallow`.

### 2. Idempotency (幂等性)
When processing events (e.g., Message Queues, Webhooks), you MUST check for duplicates before processing.
* Store processed event IDs in Redis or Database.

### 3. Fault Tolerance (容错)
External systems fail. You MUST implement retries and fallbacks.
* TypeScript: `p-retry`, `opossum` (Circuit Breaker).
* Python: `tenacity`, `circuitbreaker`.

**👉 Detailed Implementations & Examples:** See `references/security-patterns.md` and `references/integration-patterns.md`.

---

## Output Checklist / 输出规范核对表

Before returning code, ensure you have implemented:
生成代码前，请核对是否包含以下内容：

- [ ] **Community Reputation Check** passed for all new dependencies. (所有新依赖已通过社群信誉检查。)
- [ ] **AI Transparency**: Library license, API signatures, and key code shown to user. (已向用户展示库的授权、API 签名与关键代码。)
- [ ] **Runtime Schema Validation** (zod / pydantic). (运行时 Schema 验证)
- [ ] **Idempotency Checks** for event handlers/webhooks. (事件处理/Webhook 的幂等性检查)
- [ ] **Resilience** (Timeouts & Retries with Jitter for external calls). (外部调用的超时与指数重试/抖动机制)
- [ ] **PII & Secrets Redaction** in logs. (日志敏感数据与隐私遮蔽)
- [ ] **Distributed Trace Propagation** (W3C traceparent headers). (分布式追踪传播)
- [ ] **Structured Error Handling**. (结构化错误处理)
- [ ] **Zero Modifications** to original upstream code. (绝对没有修改原始上游系统代码)
- [ ] **Type Definitions** mapping external types to internal types. (内外类型映射的类型定义)
- [ ] **License & Commercial Compliance**: Verify Permissive licenses only (MIT, Apache 2.0, BSD). Strictly avoid copyleft (GPL, AGPL). Note: process/network isolation does NOT guarantee legal safety against copyleft infection. (授权合规：仅允许宽松授权。进程/网络隔离不保证免于传染。)
- [ ] **Supply Chain Security**: Lock files committed, no known CVEs in dependency tree. (供应链安全：锁文件已提交，依赖树无已知 CVE。)
