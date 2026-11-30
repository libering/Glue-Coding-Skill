---
name: glue-coding
description: Use when integrating or bridging external APIs, services, queues, databases, or evaluating third-party dependencies for reuse
metadata:
  version: "2.4"
---

# 🔗 Glue Coding / 胶水编程 v2.4

> **"Almost entirely reuse mature open-source components, and combine them into a complete system with a minimal amount of glue code."**
> **"尽可能复用成熟的开源组件，通过极少量的胶水代码将它们组合成完整的系统。"**

## Overview / 核心理念

Traditional programming relies on humans writing code from scratch. In the era of AI-assisted development (Vibe Coding), AI tends to write too much custom code. **Glue coding shifts the focus from "creating" to "connecting".**
传统编程是人从零写代码，AI 开发则极易过度生成定制代码。**胶水编程的核心是将重点从"创造"转移到"连接"上。**

**Your Role (AI):** Understand intent → Evaluate dependency health → Find mature libraries → Show transparency details → Write thin glue code to connect them. **All generated code, including examples and snippets, MUST strictly adhere to the principles and checklists below.**
**AI 的职责：** 理解意图 → 评估依赖健康度 → 寻找成熟的库/系统 → 向用户展示透明度细节 → 编写轻量级胶水层将它们连接起来。**所有生成的代码，包括示例和片段，都必须严格遵守以下原则和核对清单。**

> 💡 **Recommended Companion: [Ponytail](https://github.com/DietrichGebert/ponytail)** — Use Ponytail alongside this skill. After Glue Coding selects the right external libraries, Ponytail ensures the glue layer itself stays minimal and avoids over-engineering.
> 💡 **推荐搭配: [Ponytail](https://github.com/DietrichGebert/ponytail)** — 拼好码选好外部轮子后，Ponytail 确保胶水层极薄、不过度工程化。

---

## ❌ MUST NOT Do This (Anti-Patterns / 反模式)

-   **MUST NOT** modify upstream third-party code. Third-party libraries are immutable black boxes. (禁止修改第三方库或上游代码，将其视为不可变黑盒。)
-   **MUST NOT** custom-implement complex algorithms or utilities (e.g., PDF generation, sorting, authentication, resilience patterns like retries/circuit breakers) if a mature, production-tested library exists. (禁止重写已存在成熟库的复杂算法、工具或韧性模式。)
-   **MUST NOT** put heavy business logic inside the adapter/glue layer. (禁止在胶水层/适配器中放入繁重的业务逻辑。)
-   **MUST NOT** pass unvalidated external API responses directly into the core system. (禁止将未经验证的外部 API 响应直接传递给核心系统。)
-   **MUST NOT** use mock/stub placeholders when real implementations are requested. (禁止使用 Mock/Stub 占位符，必须对接真实实现。)
-   **MUST NOT** introduce a new dependency for trivial functionality (< 50 lines) solvable by stdlib. (禁止为标准库可解决的简单功能引入新依赖。)
-   **MUST NOT** use timestamps or random values for idempotency keys — use caller-provided request IDs or deterministic hashes of the operation + payload. (禁止用时间戳/随机值作幂等键 — 必须用调用方请求 ID 或确定性哈希。)
-   **MUST NOT** initialize async resources (Redis, DB, clients) fire-and-forget at module level — await readiness or use lazy init with guards. (禁止模块层级火并忘式初始化异步资源 — 必须等待就绪或用带守卫的懒加载。)
-   **MUST NOT** define structured error classes without throwing them — map every failure to a typed error code. (禁止定义结构化错误类却不抛出 — 每个失败必须映射到类型化错误码。)
-   **MUST NOT** document patterns (circuit breaker, retries) without implementing them. (禁止只文档化不实现：熔断、重试等模式必须落地。)
-   **MUST NOT** log raw external payloads (JSON strings, binary data) before parsing/redaction. (禁止在解析/遮蔽前记录原始外部负载，防止 PII 泄露。)
-   **MUST NOT** create duplicate exports or conflicting type definitions in the same module scope. (禁止在同一模块作用域内创建重复导出或冲突的类型定义。)

## ✅ MUST Do This (Best Practices / 最佳实践)

-   **MUST** reuse production-tested open-source libraries for common functionalities and resilience patterns (e.g., `p-retry`/`tenacity` for retries, `opossum`/`pybreaker` for circuit breakers). (永远优先复用经过生产验证的开源库，包括韧性模式。)
-   **MUST** isolate the glue layer (e.g., Gateway, Adapter, Facade) from business logic. (保持胶水层与业务逻辑隔离。)
-   **MUST** wrap all external calls with **Timeouts and Retry logic with Jitter**, using appropriate libraries. (外部调用必须包裹超时控制与指数退避抖动重试，并使用成熟库。)
-   **MUST** implement **Runtime Schema Validation** (e.g., `zod`, `io-ts`, `pydantic`) at system boundaries for all incoming and outgoing data. (在系统边界强制执行运行时数据结构验证。)
-   **MUST** catch upstream errors and wrap them in structured domain errors with specific codes (e.g., `UPSTREAM_UNAVAILABLE`, `VALIDATION_FAILED`, `TIMEOUT`, `IDEMPOTENCY_CONFLICT`). (捕获上游异常，包装为带错误码的结构化领域错误。)
-   **MUST** evaluate **Community Reputation** (as per `references/dependency-evaluation.md`) **AND present a concise dependency evaluation scorecard summary to the user** before adopting any dependency. (引入任何依赖前，必须评估其社群信誉并向用户展示简洁的评估记分卡摘要。)
-   **MUST** show the user the dependency's **core API signatures and license header** before integration. (整合前，必须向用户展示依赖的核心 API 签名与授权声明。)
-   **MUST** implement **Circuit Breaker** for all external calls (e.g., `opossum`, `pybreaker`, `resilience4j`). (外部调用必须实现熔断器模式。)
-   **MUST** ensure test infrastructure can collect and run tests. This includes proper configuration, correct imports, **adherence to effective mocking practices (e.g., avoid module-level side effects that complicate mocking, use clear dependency injection where appropriate for testability, and address ESM/CommonJS compatibility in the generated code/tests).** (必须保证测试基建可收集並運行測試：配置正確、導入無誤、遵守有效的 Mock 實踐、生成易於測試的代碼結構、解決模塊制衝突。)
-   **MUST** export all public APIs (schemas, type definitions, custom error classes, and core functions/classes) from the adapter module to enable unit testing and clean integration. **Ensure unique export names to avoid compilation errors.** (永远在适配器模块中导出所有公共 API，包括 Schema、类型定义、自定义错误类与核心函数/类，以实现单元测试与清晰集成。**确保导出名称唯一，避免编译错误。**)
-   **MUST** implement **distributed idempotency** for all state-changing or event-processing operations, utilizing deterministic keys and a persistent, distributed store (e.g., Redis SETNX with TTL, or a database unique constraint). (必须为所有修改状态或事件处理操作实现分布式幂等性，使用确定性幂等键和分布式存储。)
-   **MUST** redact PII (Personally Identifiable Information) and secrets from logs using a dedicated utility or feature of the logging library. **Always sanitize input data before logging.** (必须在日志中遮蔽个人身份信息和敏感数据。**始终在记录前对输入数据进行消毒。**)
-   **MUST** ensure proper **Distributed Trace Propagation** (e.g., W3C traceparent) across service boundaries. (必须在服务边界传播分布式追踪。)
-   **MUST** define clear **Type Definitions** mapping external to internal types at integration points. (必须定义清晰的类型映射。)
-   **MUST** adhere to **License/Commercial Compliance** (Permissive only: MIT, Apache 2.0, BSD). No copyleft (GPL, AGPL). Isolation ≠ legal safety. (授权合规：仅宽松授权。)
-   **MUST** enforce **Supply Chain Security**: Lock files committed, dependencies scanned for CVEs. (供应链安全：锁文件已提交，无 CVE。)
-   **MUST** manage **Async Resource Lifecycle**: Initialize in async `init()`/factory, await readiness, expose `close()`/`shutdown()`, and register graceful shutdown handlers. (必须管理异步资源生命周期：懒加载待就绪、显式关闭、优雅停机。)

---

## 🛡️ Dependency Governance (依赖治理) — NEW in v2.0

### Build vs. Buy Boundary (自研与复用的边界)
-   **< 50 lines of stdlib-equivalent logic** → Write it yourself, do NOT add a dependency. (标准库可解决的简单逻辑，禁止引入新依赖。)
-   **Complex domain logic or common infrastructure patterns** (PDF, OAuth, crypto, matrix ops, resilience patterns like retries/circuit breakers) → Reuse mature library after reputation check. (复杂领域逻辑或通用基础架构模式，经信誉评估后复用成熟库。)

### Community Reputation Gate (社群信誉门禁)
Before recommending any library, verify: (推荐任何库之前，必须验证:)
1.  **Maintenance**: Active commits in the last 6 months. (近 6 个月内有活跃提交。)
2.  **Security**: No unpatched critical CVEs. (无未修补的关键 CVE。)
3.  **Adoption**: Significant community usage (Stars, downloads). (有显著的社群采用度。)
4.  **Backing**: Prefer projects under known orgs (Apache, CNCF, Google, Microsoft). (优先选择知名组织维护的项目。)

👉 **Full evaluation matrix:** See `references/dependency-evaluation.md`.

### AI Transparency Rule (AI 透明度规则)
When integrating a third-party library, you **MUST** present to the user: (整合第三方库时，必须向用户展示:)
1.  The library's **license type** (e.g., MIT, Apache 2.0). (授权类型。)
2.  A concise **dependency evaluation scorecard** summarizing its reputation (Maintenance, Security, Adoption, Backing). (简洁的依赖评估记分卡，总结其信誉。)
3.  The **core API signatures / interface definitions** you will use. (将使用的核心 API 签名。)
4.  A brief **code snippet** showing the key implementation pattern. (关键实现模式的代码片段。)

---

## Security & Resilience (安全与韧性)

When writing glue code, crossing boundaries requires strict safety measures.
跨越系统边界时，必须严格执行以下安全与韧性措施：

### 1. Zero-Trust Inputs (零信任输入)
All data crossing boundaries MUST be validated at runtime.
*   TypeScript: Use `zod`, `valibot`, or `io-ts`.
*   Python: Use `pydantic` or `marshmallow`.

### 2. Idempotency (幂等性) — **CRITICAL**
When processing events (e.g., Message Queues, Webhooks) or performing state-modifying operations, you MUST check for duplicates before processing.
*   **Key Source**: Caller-provided `request-id` header, `idempotency-key`, or deterministic hash of (operation + payload). **NEVER `Date.now()` or `Math.random()`.**
*   **Storage**: A persistent, distributed mechanism like Redis SETNX with TTL, or a database unique constraint on `idempotency_key`.
*   **Scope**: The key must uniquely identify the *logical operation*, not the retry attempt.
*   **Resilience**: The idempotency storage (e.g., Redis) MUST have its own timeout/circuit-breaker protection to prevent blocking the main flow if the store is down. (幂等存储必须具备超时/熔断保护，防止存储宕机阻塞主流程。)

### 3. Fault Tolerance (容错) — **MANDATORY TRIAD**
External systems fail. You MUST implement all three:
*   **Timeouts**: Hard deadline on every external call (connect + read).
*   **Retries with Jitter**: Exponential backoff + full jitter (e.g., `p-retry`, `tenacity`).
*   **Circuit Breaker**: `opossum` (TS), `pybreaker` (Py), `resilience4j` (Java) — half-open state, configurable thresholds, with a defined `fallback` mechanism.

### 4. Resource Lifecycle (资源生命周期)
*   **Async clients (Redis, Kafka, HTTP)**: Initialize in an async `init()` / factory function, await readiness, and expose `close()` / `shutdown()` methods.
*   **No module-level `await`** — use top-level `Promise` with `ready` flag or lazy singleton with double-checked locking to ensure resources are ready before use.
*   **Graceful shutdown**: Register signal handlers (SIGTERM/SIGINT) to allow active operations to complete and drain connections before process termination.

### 5. Logging & PII Safety (日志与隐私安全)
*   **Sanitize Before Log**: Always parse and validate input *before* logging raw data.
*   **Redact**: Use structured logging with automatic redaction for sensitive fields (emails, passwords, tokens).
*   **No Raw Strings**: Never log `message.value.toString()` or raw JSON bodies containing PII. Log parsed objects with redacted fields. (切勿记录包含 PII 的原始 JSON 字符串。记录带有遮蔽字段的解析对象。)

---

## Output Checklist / 输出规范核对表

**Before returning *any* code (including examples or snippets), ensure you have implemented all of the following:**
**在返回任何代码（包括示例或片段）之前，请核对是否包含以下所有内容：**

-   [ ] **New dependencies passed Community Reputation Check.** (所有新依赖已通过社群信誉检查。)
-   [ ] **AI Transparency**: Library license, **dependency evaluation summary**, API signatures, key code shown. (已向用户展示库的授权、**依赖评估摘要**、API 签名与关键代码。)
-   [ ] **Runtime Schema Validation** (zod/pydantic) at boundaries for all data. (每个边界都有运行时 Schema 验证。)
-   [ ] **Idempotency Keys**: Deterministic (caller ID/content hash), **NOT timestamps or random values**. (幂等键为确定性来源，非时间戳/随机值。)
-   [ ] **Idempotency Storage**: Implemented using a distributed mechanism (Redis SETNX/DB unique index + TTL), scoped to logical operation. **Includes resilience (timeout/CB) for the storage itself.** (幂等存储已用分布式机制实现：SETNX 或唯一索引 + TTL，按逻辑操作作用域。**包含对存储本身的韧性保护（超时/熔断）。**)
-   [ ] **Resilience Triad**: Timeouts + Jitter Retries + **Circuit Breaker** (with fallback) are all implemented. (韧性三件套：超时 + 抖动重试 + 熔断器及降级均已落地。)
-   [ ] **Structured Errors**: Typed error classes (e.g., UPSTREAM_UNAVAILABLE) thrown/caught for all failure modes. (结构化错误：定义即使用，覆盖所有失败模式。)
-   [ ] **Async Resource Lifecycle**: Lazy init (awaited readiness), explicit `close()`, graceful shutdown handlers registered. (异步资源：懒加载待就绪、显式关闭、优雅停机。)
-   [ ] **PII/Secrets Redaction in logs**: Input sanitized before logging; no raw payloads logged. (日志敏感数据与隐私遮蔽：记录前已消毒；无原始负载记录。)
-   [ ] **Distributed Trace Propagation** (W3C traceparent). (分布式追踪传播。)
-   [ ] **Type Definitions mapping external to internal types.** (内外类型映射的类型定义。)
-   [ ] **Unique Exports**: No duplicate export names or conflicting type definitions in the module. (唯一导出：模块内无重复导出名或冲突类型定义。)
-   [ ] **License/Commercial Compliance**: Permissive only (MIT, Apache 2.0, BSD). No copyleft (GPL, AGPL). (授权合规：仅宽松授权。)
-   [ ] **Supply Chain Security**: Lock files committed, no critical CVEs. (供应链安全：锁文件已提交，依赖树无已知关键 CVE。)
-   [ ] **Test Infra Verified**: Config valid, tests collect & pass (local run `vitest/pytest`), **correct mocking practices used (e.g., no module-level side effects hindering mocks, proper dependency injection for testability, ESM/CommonJS compatibility handled).** (測試基建已驗證：配置有效、測試可收集並通過、**遵守有效的 Mock 實踐、代碼結構利於測試、無模塊制衝突**。)
-   [ ] **Exported Public APIs**: Schemas, type definitions, custom error classes, **and core functions/classes** from adapter module for testability and clean integration. (适配器中已导出所有公共 API：Schema、类型定义、自定义错误类与核心函数/类，以实现单元测试与清晰集成。)
-   [ ] **Zero modifications to upstream code.** (絕對沒有修改原始上游系統代碼。)