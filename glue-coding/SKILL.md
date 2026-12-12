---
name: glue-coding
description: Use when integrating or bridging external APIs, services, queues, databases, webhooks, or SDKs; writing adapters, gateways, or facades between systems; choosing or evaluating third-party libraries (build vs. buy, dependency health, supply chain); adding resilience (timeouts, retries, circuit breakers, idempotency) at system boundaries; or building MCP servers to expose tools to agents. Not for greenfield algorithm design with no external systems, or stdlib-sized problems under 50 lines.
metadata:
  version: "3.1.1"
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

0. **Host manifest & runtime audit** — inspect `package.json` / `pyproject.toml` (`CJS`/`ESM`, runtime version, installed stack). Reuse compatible host libraries (e.g. `valibot`, `undici`, `cockatiel`, `pino`, Node native `fetch`) before adding packages
1. **Official / platform / de-facto-standard capability** — managed service or framework built-in; workable only if it covers the actual input domain (for free-text processing incl. non-ASCII/CJK, verify coverage first)
2. **Mature, maintained open-source library or stable hosted service** — must pass the reputation gate first (`references/dependency-evaluation.md`)
3. **Configuration, plugin, or extension point** of something already adopted
4. **Thin glue** — connect, orchestrate, adapt; business rules stay local
5. **Self-build** — only as a justified exception via the Deviation Protocol below

The default answer is rung 0–2 (host stack or mature library). Self-build is the exception that must argue for itself.

## Deviation Protocol

Before self-building any core capability, state in writing:

1. Which mature candidates were evaluated, and which key constraint each failed (function, compatibility, security, deployment, maintenance)
2. Cost / risk / complexity of the custom build vs. the best candidate
3. Test and verification plan
4. Replacement and rollback path — how to swap back to a library later

If a candidate's supply chain is not observable (no maintenance history, no security record, no real usage), reuse of that candidate is forbidden — evaluate another candidate. Do not use the gap as a pretext for self-build without the protocol.

## Machine Gates

AI cannot self-certify. Any rule that can be a check must be a check — convert acceptance criteria into tests (vitest / pytest), types, runtime schema validation, lint, CI, or scripts, and cite the command output. Never claim success from prose alone. Gates only prove what they test — acceptance tests must include the input domain's hard cases (e.g. CJK titles for free-text processing), not only the happy path. A proposed test or audit is not an executed gate: leave it pending until run. Never invent scorecard values, audit results, or command output; label unrun checks **unverified**.

## Output Checklist (single normative artifact — apply by boundary before returning code)

Identify the boundary first (pure in-proc, OS subprocess, sync/async network, stream, or provider migration). For each item: tick only when satisfied and locally verified; write `N/A — <reason>` when inapplicable; keep unfinished or unexecuted checks `[ ]`. Never add fields, error codes, or infra just to tick a box. Pure deterministic functions normally mark idempotency storage, resilience, async resources, and trace propagation `N/A`.

- [ ] **Capability search done** — host manifest audited (`Rung 0`); reputation scorecard shown for any newly added dependency (`references/dependency-evaluation.md`)
- [ ] **Transparency block shown** — license per release + core API signatures presented before integration (mark `N/A` if reusing existing host packages only)
- [ ] **Runtime schema validation** at untrusted boundaries (host validator or `zod` / `valibot` / `pydantic`); verify raw-byte webhook HMAC before `JSON.parse`, and bound stream/chunk sizes (no unbounded full-body `.parse()`)
- [ ] **Idempotency for retried or state-changing operations** — deterministic key + atomic distributed lease (`IN_FLIGHT` vs `COMPLETED` + CAS owner token TTL; store has timeout + breaker); **never** `DEL` or release locks on indeterminate timeouts (`references/security-patterns.md`)
- [ ] **Boundary-appropriate resilience** — bound every external call/subprocess with timeouts (`attempt < outer breaker`, shared `AbortSignal`; never retry or trip breakers on caller-cancelled aborts/`4xx`); use jittered retry + breaker (via `p-retry`/`tenacity`/`opossum`/`pybreaker` or host `cockatiel`) **only** on safe reads, idempotent ops, or provably unrouted errors (**forbid** retrying timeouts/`500`/`502`/`504` on non-idempotent writes); OS subprocesses use `shell: false` + `argv`, drain **both** `stdout` and `stderr`, and await process-group reap (`references/security-patterns.md` §4.3)
- [ ] **No hand-rolled resilience** where a maintained library exists (no `setTimeout` retry loops, no custom breakers)
- [ ] **Typed errors** thrown and caught for each actual failure mode (`UPSTREAM_UNAVAILABLE`, `TIMEOUT`, `VALIDATION_FAILED`, `IDEMPOTENCY_CONFLICT`); authoritative reads/mutations fail closed (forbid synthetic `success: true` placeholders)
- [ ] **No heavy business logic inside adapters** — glue connects; rules stay local
- [ ] **Async resources** — when long-lived resources exist: awaited `init()`, no module-level fire-and-forget/`createClient()`, `close()` + graceful shutdown registered
- [ ] **PII/secrets redacted** before logging (cycle-safe `WeakSet`, HTTP transport stripping, `Bearer`/query scrubbing); no raw payload logging
- [ ] **Trace propagation** (W3C traceparent) across service boundaries
- [ ] **Unique exports** — schemas, type definitions, error classes, core functions from adapter modules
- [ ] **No third-party types leaked** into core domain models; provider migrations verify behavioral equivalence (Golden Parity Vectors) and a <60s rollback toggle
- [ ] **Permissive licenses only (transitive tree verified)** — MIT / Apache-2.0 / BSD across **direct and transitive** deps verified via actual lockfile CLI scan (`npm ls --all` / `license-checker` / `pip-licenses`); if only web metadata was checked without running local scan, keep `[ ]` (`unverified`). Copyleft/source-available (GPL/AGPL/SSPL/BUSL/Elastic/FSL) requires explicit user sign-off
- [ ] **Machine gates run** — tests collect and pass (incl. input-domain hard cases, timeout/concurrency/pipe-drain fault cases, not just happy path), lint & supply-chain audits run, command output cited (proposed checks stay `[ ]`)
- [ ] **Deviation Protocol filled** if any core capability was self-built
- [ ] **Zero modifications to upstream code** — libraries are immutable black boxes

## Common Mistakes

| Mistake | Fix |
|---|---|
| Hand-rolled retry loop with `setTimeout` | Use `p-retry` / `tenacity` or host equivalent (`references/integration-patterns.md`) |
| Module-level `new Redis(...)` / `createClient()` breaks mocking and shutdown | Async factory `init()` + DI, expose `close()` |
| Retrying timeouts/`5xx` on non-idempotent `POST`, or `DEL`eting lock on timeout | Retry only provably unrouted errors; keep fail-closed `AMBIGUOUS`/lease TTL (`security-patterns.md` §2.2) |
| Conflating caller abort with upstream timeout, or leaving subprocess `stdout` unread | Never retry/trip breaker on caller `AbortError`; use `shell: false`, drain `stdout`+`stderr` concurrently |
| Timestamp-based idempotency passes tests, duplicates on prod retries | Deterministic key + atomic Lua CAS store (`references/security-patterns.md`) |
| GPL component "isolated" behind a process boundary | Isolation is not legal safety — get sign-off or pick permissive |
| Prompt says "reuse libraries"; code still hand-rolls | Machine gate: CI grep for `setTimeout.*retry` and `Date.now()` idempotency keys |
| "Under 50 lines, stdlib can do it" — ASCII-only code silently drops CJK input | Ask input domain first: when DATA (transliteration, locales) is hard, buy Rung 2 |
| Adding idempotency keys, `init()/close()`, or network errors to a pure function | Mark `N/A` with a reason; rules apply only to real boundaries |
| Adding duplicate `zod`/`node-fetch` or ticking licenses from web summary alone | Run Rung 0 manifest audit first; leave `Permissive licenses` `[ ]` until lockfile scan runs |
| Claiming tests or `npm audit` passed without running them | Mark pending/`unverified`; execute and cite output before ticking |

## References

| File | Load when |
|---|---|
| `references/dependency-evaluation.md` | Adopting any dependency — reputation scorecard, red flags, license taxonomy |
| `references/integration-patterns.md` | Writing adapters — retry, circuit breaker, rate limit, trace propagation code |
| `references/security-patterns.md` | Webhooks and events — idempotency, redaction, supply chain, license compliance |
| `references/mcp-integration.md` | Building MCP servers — tool schemas, error contracts, auth rules |
| `references/zh-CN.md` | 中文摘要（决策顺序、偏离协议、检查清单对照） |
