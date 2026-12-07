---
name: glue-coding
description: Use when integrating or bridging external APIs, services, queues, databases, webhooks, or SDKs; writing adapters, gateways, or facades between systems; choosing or evaluating third-party libraries (build vs. buy, dependency health, supply chain); adding resilience (timeouts, retries, circuit breakers, idempotency) at system boundaries; or building MCP servers to expose tools to agents. Not for greenfield algorithm design with no external systems, or stdlib-sized problems under 50 lines.
metadata:
  version: "3.0.1"
  inspired-by: "https://gitlab.com/tradecatlabs/vibe-coding-cn"
---

# Glue Coding — Systems Integrator Mindset

Reuse mature, production-tested components; connect them with the thinnest safe glue. Your job is integration judgment — search capabilities, evaluate candidates, design adaptation boundaries, orchestrate — not invention. The human decides goals, boundaries, and acceptance; you deliver a running, verifiable, replaceable system.

> **Methodology lineage**: distilled from the glue-coding → pin-hao-ma (拼好码) concepts of [tradecatlabs/vibe-coding-cn](https://gitlab.com/tradecatlabs/vibe-coding-cn). This skill is the connection-implementation layer of that methodology. Upstream project is MIT-licensed.

## When to Use

- Calling external APIs, services, queues, databases, or SDKs
- Consuming webhooks or event streams
- Choosing between libraries (build vs. buy) or evaluating dependency health
- Writing adapters, gateways, or facades between systems
- Adding resilience at system boundaries (timeouts, retries, circuit breakers, idempotency)
- Building MCP servers to expose tools to agents

## When NOT to Use

- Pure algorithm design with no external system boundary
- Single-file scripts under ~50 lines that the standard library already covers
- Refactoring first-party code with no integration surface

## Decision Ladder (stop at the first workable rung)

1. **Official / platform / de-facto-standard capability** — managed service or framework built-in; workable only if it covers the actual input domain (for free-text processing incl. non-ASCII/CJK, verify coverage first)
2. **Mature, maintained open-source library or stable hosted service** — must pass the reputation gate first (`references/dependency-evaluation.md`)
3. **Configuration, plugin, or extension point** of something already adopted
4. **Thin glue** — connect, orchestrate, adapt; business rules stay local
5. **Self-build** — only as a justified exception via the Deviation Protocol below

The default answer is rung 1–2. Self-build is the exception that must argue for itself.

## Deviation Protocol

Before self-building any core capability, state in writing:

1. Which mature candidates were evaluated, and which key constraint each failed (function, compatibility, security, deployment, maintenance)
2. Cost / risk / complexity of the custom build vs. the best candidate
3. Test and verification plan
4. Replacement and rollback path — how to swap back to a library later

If a candidate's supply chain is not observable (no maintenance history, no security record, no real usage), reuse of that candidate is forbidden — evaluate another candidate. Do not use the gap as a pretext for self-build without the protocol.

## Machine Gates

AI cannot self-certify. Any rule that can be a check must be a check — convert acceptance criteria into tests (vitest / pytest), types, runtime schema validation, lint, CI, or scripts, and cite the command output. Never claim success from prose alone. Gates only prove what they test — acceptance tests must include the input domain's hard cases (e.g. CJK titles for free-text processing), not only the happy path. A proposed test or audit is not an executed gate: leave it pending until run. Never invent scorecard values, audit results, or command output; label unrun checks **unverified**.

## Output Checklist (single normative artifact — apply by relevance before returning any code)

For each item: tick only when actually satisfied; write `N/A — <reason>` when inapplicable; leave required-but-unfinished items unchecked. Never add fields, error codes, lifecycle methods, network calls, or infrastructure just to tick a box. Pure deterministic functions normally mark idempotency storage, resilience, async resources, and trace propagation N/A.

- [ ] **Capability search done** — reputation scorecard shown for each new dependency (`references/dependency-evaluation.md`)
- [ ] **Transparency block shown** — license per release + core API signatures presented to the user before integration
- [ ] **Runtime schema validation** at untrusted external boundaries (zod / pydantic)
- [ ] **Idempotency for retried or state-changing external operations** — deterministic key (caller request ID or payload hash) + distributed store (Redis SETNX / DB unique constraint, with TTL); the store itself has timeout + circuit breaker
- [ ] **Resilience triad** on every external call — timeout + jittered retry + circuit breaker, via production libraries (p-retry / tenacity / opossum / pybreaker)
- [ ] **No hand-rolled resilience** where a maintained library exists (no `setTimeout` retry loops, no custom breakers)
- [ ] **Typed errors** thrown and caught for each actual failure mode (examples: UPSTREAM_UNAVAILABLE, TIMEOUT, VALIDATION_FAILED, IDEMPOTENCY_CONFLICT; do not invent irrelevant modes)
- [ ] **No heavy business logic inside adapters** — glue connects; rules stay local
- [ ] **Async resources** — when long-lived resources exist: awaited `init()`, no module-level fire-and-forget, `close()` + graceful shutdown registered
- [ ] **PII/secrets redacted** before logging; no raw payload logging
- [ ] **Trace propagation** (W3C traceparent) across service boundaries
- [ ] **Unique exports** — schemas, type definitions, error classes, core functions from adapter modules
- [ ] **No third-party types leaked** into the core domain model
- [ ] **Permissive licenses only** (MIT / Apache-2.0 / BSD) by default; copyleft or source-available (GPL/AGPL/SSPL/BUSL/Elastic/FSL) requires explicit user sign-off before adoption
- [ ] **Machine gates run** — tests collect and pass (including input-domain hard cases, not just the happy path), lint clean; command output cited in the reply (proposed tests do not count)
- [ ] **Deviation Protocol filled** if any core capability was self-built
- [ ] **Zero modifications to upstream code** — libraries are immutable black boxes

## Common Mistakes

| Mistake | Fix |
|---|---|
| Hand-rolled retry loop with `setTimeout` | Use `p-retry` / `tenacity` (`references/integration-patterns.md`) |
| Module-level `new Redis(...)` breaks mocking and shutdown | Async factory `init()` + DI, expose `close()` |
| Timestamp-based idempotency passes tests, duplicates on prod retries | Deterministic key + durable store (`references/security-patterns.md`) |
| GPL component "isolated" behind a process boundary | Isolation is not legal safety — get sign-off or pick permissive |
| Prompt says "reuse libraries"; code still hand-rolls | Machine gate: CI grep for `setTimeout.*retry` and `Date.now()` idempotency keys |
| "Under 50 lines, stdlib can do it" — then ASCII-only code silently drops CJK/free-text input | Line count is a proxy. Ask the input domain first: when the hard part is DATA (transliteration, locales, encodings), a maintained library is the default (rung 2); hand-rolling it is the over-engineering |
| Adding idempotency keys, `init()/close()`, or network error codes to a pure function just to tick the checklist | Mark N/A with a reason; checklist items apply only to real boundaries and failure modes |
| Claiming tests or `npm audit` passed without running them | Mark pending/unverified; execute and cite output before ticking |

## References

| File | Load when |
|---|---|
| `references/dependency-evaluation.md` | Adopting any dependency — reputation scorecard, red flags, license taxonomy |
| `references/integration-patterns.md` | Writing adapters — retry, circuit breaker, rate limit, trace propagation code |
| `references/security-patterns.md` | Webhooks and events — idempotency, redaction, supply chain, license compliance |
| `references/mcp-integration.md` | Building MCP servers — tool schemas, error contracts, auth rules |
| `references/zh-CN.md` | 中文摘要（决策顺序、偏离协议、检查清单对照） |
