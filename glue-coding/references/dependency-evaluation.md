# Dependency Evaluation Guide / 依赖评估指南

Before adopting any third-party library in a Glue Coding project, evaluate it against this matrix.
在拼好码项目中引入任何第三方库之前，请按照此矩阵进行评估。

---

## 1. Community Reputation Scorecard (社群信誉记分卡)

| Metric | Minimum Threshold | Ideal | Check Method |
|--------|-------------------|-------|-------------|
| **Last Commit** | Within 6 months | Within 1 month | GitHub / npm page |
| **Open Issue Response** | Median < 14 days | < 3 days | GitHub Issues tab |
| **GitHub Stars** | > 500 | > 5,000 | GitHub page |
| **Weekly Downloads** | > 10,000 (npm) / > 5,000 (PyPI) | > 100,000 | npm / PyPI stats |
| **Known CVEs** | 0 unpatched critical/high | 0 total open | `npm audit` / `pip-audit` / Snyk |
| **OpenSSF Scorecard** | ≥ 5 | ≥ 7 | [scorecard.dev](https://scorecard.dev) |
| **Maintainer Count** | ≥ 2 active | ≥ 5 | GitHub contributors |
| **Organizational Backing** | — | Apache, CNCF, Google, Microsoft, etc. | GitHub org page |
| **Transitive Dependencies** | < 20 | < 5 | `npm ls --all` / `pipdeptree` |

> ⚠️ **WARNING**: GitHub Stars and download counts can be manipulated or lag behind security incidents. Always cross-reference with CVE databases and OpenSSF Scorecard.
> ⚠️ **警告**: GitHub Stars 与下载量可能被操控或滞后于安全事件。务必与 CVE 数据库和 OpenSSF Scorecard 交叉验证。

---

## 2. Build vs. Buy Decision Matrix (自研与复用决策矩阵)

Use this matrix to decide whether to write code yourself or adopt an external dependency.
使用此矩阵决定是自研还是引入外部依赖。

| Scenario | Decision | Rationale |
|----------|----------|-----------|
| **Simple utility function** (string formatting, date parsing, array manipulation) — *whose input domain the stdlib fully covers* | ✍️ **Build** — Use stdlib | Line count is a proxy, not the criterion: verify the stdlib handles the actual inputs (incl. non-ASCII/CJK for free text) before choosing Build. (行数只是代理指标：先验证 stdlib 覆盖实际输入域——自由文字含 CJK——再选自研。) |
| **Data-coverage utility** (transliteration, slug generation for free text, locale/collation, encoding edge cases) | 📦 **Buy** — After reputation check | The hard part is the data tables, not the code; hand-rolling them is the over-engineering. (难点在数据表而非代码；手写才是过度工程。) |
| **Well-defined standard protocol** (HTTP client, JWT parsing, UUID generation) | ✍️ **Build** — Use stdlib or platform built-in | Most languages have robust built-in support. (多数语言已有健壮的内建支持。) |
| **Complex domain logic** (PDF rendering, OAuth2 flow, image processing, crypto) | 📦 **Buy** — After reputation check | Reimplementing these correctly is error-prone and a security risk. (重新实现这些逻辑容易出错且有安全风险。) |
| **Industry standard / de-facto standard** (React, Express, FastAPI, Prisma) | 📦 **Buy** — Strong adoption signal | Battle-tested by millions of users; not adopting creates more risk. (经百万用户验证，不采用反而产生更多风险。) |
| **Niche library with < 100 stars, single maintainer** | 🚫 **Reject** — Too risky | Fork risk, abandonment risk, supply chain attack surface. (分叉风险、废弃风险、供应链攻击面。) |
| **Library that pulls > 50 transitive dependencies** | ⚠️ **Caution** — Evaluate alternatives | Excessive dependency depth amplifies supply chain risk. (过深的依赖层级放大供应链风险。) |

---

## 3. AI Transparency Checklist (AI 透明度核对表)

When integrating a dependency, the AI MUST present the following to the user BEFORE writing glue code:
整合依赖时，AI 必须在编写胶水代码之前向用户展示以下内容：

### 3.1 License Declaration (授权声明)
```
📋 License: MIT
📋 Source: https://github.com/org/library
📋 npm/PyPI: https://www.npmjs.com/package/library
```

### 3.2 Core API Signatures (核心 API 签名)
Show the specific functions/classes/interfaces the glue code will interact with:
展示胶水代码将交互的具体函数/类/接口：
```typescript
// Example: showing zod's core API before using it
import { z } from 'zod'

// Key types we will use:
z.object({...})    // Define object schemas
z.string()         // String validator
.parse(data)       // Validate and return typed data (throws on failure)
.safeParse(data)   // Validate without throwing (returns { success, data, error })
```

### 3.3 Integration Pattern Preview (整合模式预览)
Show a minimal working example of HOW the library will be used in the glue layer:
展示库将如何在胶水层中被使用的最小可运行范例：
```typescript
// Example: how we will wrap this library in our adapter
const schema = z.object({ userId: z.string(), email: z.string().email() })
const result = schema.safeParse(upstreamResponse)
if (!result.success) throw new DomainError('VALIDATION_FAILED', result.error)
return mapToInternal(result.data)
```

---

## 4. Red Flags — Immediate Rejection Criteria (即时拒绝标准)

If ANY of the following are true, **do NOT adopt the dependency**:
如果以下任何条件为真，**禁止引入该依赖**：

- 🚫 License is GPL, AGPL, or any copyleft variant (unless explicitly approved by legal).
- 🚫 Last commit was over 12 months ago AND there are unresolved critical issues.
- 🚫 Package name is suspiciously similar to a popular package (typosquatting indicator).
- 🚫 Package was published less than 30 days ago with no organizational backing.
- 🚫 Has known unpatched critical CVEs.
- 🚫 Maintainer account shows signs of compromise (sudden ownership transfer, mass publish).
