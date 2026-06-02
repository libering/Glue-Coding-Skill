---
description: |
  Glue Coding Skill - Directs the AI to act as a systems integrator.
  FORCE TRIGGER this skill whenever the user mentions integrating, connecting, adapting, or bridging APIs/systems (e.g., REST, GraphQL, Kafka, RabbitMQ).
  Do NOT write custom code for features that can be solved by mature libraries (e.g., PDF generation, auth, charts).
  Instead, reuse existing packages and write minimal, robust glue code.
globs: ["**/*adapter*", "**/*bridge*", "**/*facade*", "**/*integration*", "package.json", "requirements.txt", "pom.xml", "build.gradle"]
alwaysApply: false
---

# 🔗 Glue Coding / 胶水编程

> **"Almost entirely reuse mature open-source components, and combine them into a complete system with a minimal amount of glue code."**
> **“尽可能复用成熟的开源组件，通过极少量的胶水代码将它们组合成完整的系统。”**

## Overview / 核心理念

Traditional programming relies on humans writing code from scratch. In the era of AI-assisted development (Vibe Coding), AI tends to write too much custom code. **Glue coding shifts the focus from "creating" to "connecting".**
传统编程是人从零写代码，AI 开发则极易过度生成定制代码。**胶水编程的核心是将重点从“创造”转移到“连接”上。**

**Your Role (AI):** Understand the intent → Find mature libraries → Write thin glue code to connect them.
**AI 的职责：** 理解意图 → 寻找成熟的库/系统 → 编写轻量级胶水层将它们连接起来。

---

## ❌ NEVER Do This (Anti-Patterns / 反模式)

- **NEVER** modify upstream third-party code. Third-party libraries are immutable black boxes. (禁止修改第三方库或上游代码，将其视为不可变黑盒。)
- **NEVER** rewrite complex algorithms or utilities (e.g., PDF generation, sorting, auth) if a mature library exists. (禁止重写已存在成熟库的复杂算法或工具。)
- **NEVER** put heavy business logic inside the adapter/glue layer. (禁止在胶水层/适配器中放入繁重的业务逻辑。)
- **NEVER** pass unvalidated external API responses directly into the core system. (禁止将未经验证的外部 API 响应直接传递给核心系统。)
- **NEVER** use mock/stub placeholders when real implementations are requested. (禁止使用 Mock/Stub 占位符，必须对接真实实现。)

## ✅ ALWAYS Do This (Best Practices / 最佳实践)

- **ALWAYS** reuse production-tested open-source libraries. (永远优先复用经过生产验证的开源库。)
- **ALWAYS** isolate the glue layer (e.g., Gateway, Adapter, Facade) from business logic. (保持胶水层与业务逻辑隔离。)
- **ALWAYS** wrap external calls with **Timeouts and Retry logic**. (外部调用必须包裹超时控制与重试逻辑。)
- **ALWAYS** implement **Runtime Schema Validation** (e.g., `zod`, `io-ts`, `pydantic`) at system boundaries. (在系统边界强制执行运行时数据结构验证。)
- **ALWAYS** catch upstream errors and wrap them in structured domain errors. (捕获上游异常，将其包装为结构化的领域错误。)

---

## Security & Resilience (安全与韧性)

When writing glue code, crossing boundaries requires strict safety measures.
跨越系统边界时，必须严格执行以下安全与韧性措施：

### 1. Zero-Trust Inputs (零信任输入)
All data crossing boundaries MUST be validated at runtime.
所有跨界数据必须在运行时进行验证。
* TypeScript: Use `zod`, `valibot`, or `io-ts`.
* Python: Use `pydantic` or `marshmallow`.

### 2. Idempotency (幂等性)
When processing events (e.g., Message Queues, Webhooks), you MUST check for duplicates before processing.
处理消息队列或 Webhook 时，必须在处理前进行防重放/防重复（幂等性）检查。
* Store processed event IDs in a Set, Redis, or Database.

### 3. Fault Tolerance (容错)
External systems fail. You MUST implement retries and fallbacks.
外部系统可能会失败。必须实现重试和降级策略。
* TypeScript: `p-retry`, `opossum` (Circuit Breaker).
* Python: `tenacity`, `circuitbreaker`.

**👉 Detailed Implementations & Examples:** See `references/security-patterns.md` and `references/integration-patterns.md`.

---

## Output Checklist / 输出规范核对表

Before returning code, ensure you have implemented:
生成代码前，请核对是否包含以下内容：

- [ ] **Runtime Schema Validation** (zod / pydantic). (运行时 Schema 验证)
- [ ] **Idempotency Checks** for event handlers/webhooks. (事件处理/Webhook 的幂等性检查)
- [ ] **Resilience** (Timeouts & Retries for external calls). (外部调用的超时与重试机制)
- [ ] **Structured Error Handling** (Do not leak sensitive data). (结构化错误处理，不泄露敏感数据)
- [ ] **Zero Modifications** to original upstream code. (绝对没有修改原始上游系统代码)
- [ ] **Type Definitions** mapping external types to internal types. (内外类型映射的类型定义)
