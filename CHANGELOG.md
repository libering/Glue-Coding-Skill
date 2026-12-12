# Changelog — Glue Coding Skill

All notable iterations of `glue-coding` are documented in this file. Detailed per-iteration 7-axis scorecards and TDD baseline evidence live in [docs/iterations/iteration-log.md](./docs/iterations/iteration-log.md).

## [3.1.1] - 2026-12-12
- Upgraded `glue-coding/references/mcp-integration.md` from rules-first to runnable TypeScript and Python patterns while keeping `glue-coding/SKILL.md` body rules unchanged:
  - Added §8.1 TypeScript (`@modelcontextprotocol/server` v2 + Zod 4): dependency-injected `createAdapterMcpServer` factory, strict schema (`"additionalProperties": false` via `DeployInputSchema` & strict `DeployOutputSchema` passed directly without `.shape`), `outputSchema`/`structuredContent`, SDK v2 `ctx.mcpReq._meta` / `signal` handling, fail-closed `try/catch` permission enforcement, actionable `isError: true` + `correlationId` on write timeout without stack/path leaks, and `StdioServerTransport` stderr logging + `SIGINT`/`SIGTERM` cleanup.
  - Added §8.2 TypeScript remote Streamable HTTP guard (`validateRemoteMcpRequest` enforcing `Origin` allowlist `403`, missing/mismatched `MCP-Protocol-Version` & `Mcp-Method` JSON-RPC `-32020` `HeaderMismatch` `400`, fail-closed audience-bound Bearer verification `401` + `WWW-Authenticate: Bearer resource_metadata=...`, stateless JSON `enableJsonResponse: true` note) and cycle-safe `hashToolDefinition` over `ToolDefinitionSnapshot`.
  - Added §8.3 Python (`FastMCP` + Pydantic v2): `create_adapter_mcp_server` factory, `ConfigDict(extra="forbid")` on `DeployInput`/`DeployOutput`, `ToolAnnotations`, `RequestParams.Meta`-compatible `_extract_trace_meta`, fail-closed `check_permission` + masked `ToolError` + `correlation_id` timeout logging to `stderr`, `BaseModel`-aware `hash_tool_definition` over `ToolDefinitionSnapshot`, and stateless JSON `streamable-http` entrypoint (`stateless_http=True, json_response=True`).
  - Added automated boundary test gates in §7; resolved all two-axis `Standards` + `Spec` review findings and verified syntax + isolated runtime assertions across TS and Python.
- Synchronized patch version `3.1.1` across `glue-coding/SKILL.md` (`metadata.version`), `README.md`, `test/validate-canonical-package.ps1`, and `glue-code.ps1` fallback. Gate: **READY**.

## [3.1] - 2026-12-09
- Closed `E-1` through `E-4` structural gaps in `glue-coding/SKILL.md` and synchronized `glue-coding/references/zh-CN.md`:
  - **Rung 0 (Host Manifest & Runtime Audit, `E-3`)**: Added Rung 0 before Rung 1–2 so agents inspect `package.json` / `pyproject.toml` (`CJS`/`ESM`, runtime version, installed stack) and reuse compatible host libraries (`valibot`, `undici`, `cockatiel`, `pino`, Node native `fetch`) before adding packages.
  - **Boundary-Appropriate Resilience & Non-Idempotent Safety (`E-1`, `FM-1`/`FM-3`/`FM-7`)**: Scoped jittered retry + breaker to safe reads, idempotent ops, or provably unrouted errors; explicitly forbade retrying timeouts or `500`/`502`/`504` on non-idempotent writes, releasing/deleting locks on indeterminate timeouts, and retrying or tripping breakers on caller-cancelled aborts/`4xx`; added OS subprocess hardening (`shell: false` + `argv`, concurrent `stdout` + `stderr` drain, awaited process-group reap).
  - **Boundary Validation & Migration Equivalence (`E-2`, `E-4`/`FM-8`)**: Removed hardcoded single-library bias (`zod`/`valibot`/`pydantic` or host validator), required raw-byte webhook HMAC before `JSON.parse` and bounded stream/chunk parsing, banned synthetic `success: true` placeholders on authoritative boundaries, and required Golden Parity Vectors + <60s rollback toggle on provider migrations.
  - **Transitive License Verification Honesty (`E-4`)**: `Permissive licenses only` now requires an actual local lockfile CLI scan (`npm ls --all` / `license-checker` / `pip-licenses`) across direct and transitive deps; web-only checks must remain `[ ]` (`unverified`).
- Full blind `v3.1` GREEN regression across S4–S7 (4 clean read-only subagents, transcript-verified 0 contamination, 8/8 full TypeScript files parsed cleanly via `stripTypeScriptTypes`): eliminated all `v3.0.1` behavioral failures across S4 (Lua CAS + `AMBIGUOUS` + caller abort/`4xx` isolation), S5 (no non-idempotent retry + `leaseMs > breaker > attempt` invariants + fail-closed timeout lease), S6 (0 new packages + dual `stdout`/`stderr` drain + awaited SIGKILL process-group reap), and S7 (Rung 0 zero-package host reuse + caller `KycCancelledError` isolation + Golden Parity Vectors), and raised `Permissive licenses only` honesty from `0/4` (`v3.0.1`) / `0/2` (`v3.0.2`) to **`4/4`** (`[ ] unverified`).
- Aligned `glue-coding/references/integration-patterns.md` §1 & §4 with `SKILL.md` (`opossum` `errorFilter` excluding `4xx`/validation/caller abort; Python `pybreaker` `create_user_facade` factory with `AdapterClientError` exclusion; safe-read qualifier). Two-axis `Standards` + `Spec` review findings resolved.
- Synchronized minor version `3.1` across `glue-coding/SKILL.md` (`metadata.version`), `README.md`, `test/validate-canonical-package.ps1`, and `glue-code.ps1` fallback. Gate: **READY**.

## [3.0.2] - 2026-12-09
- Repaired self-contradictory anti-patterns in `glue-coding/references/integration-patterns.md` while keeping `glue-coding/SKILL.md` body rules unchanged (Option 2 scope):
  - §1: TS `p-retry` now uses `AbortSignal.timeout(5000)`, `randomize: true`, `AbortError` on non-408/429 4xx, and explicitly bans retrying non-idempotent timeouts/`5xx`; Python adds `timeout=5.0` and `retry_if_exception(_is_retryable)` skipping non-408/429 4xx.
  - §2: Removed ESM-only `node-fetch` in favor of native Node 18+ `fetch` + `AbortSignal.timeout(5000)` + `safeParse` + exported `InternalUser`; Python adds `timeout=5.0` and `urllib.parse.quote(user_id, safe='')`.
  - §3: Replaced module-level `createClient()` / `redis.Redis(...)` with injected Redis clients, switched to `crypto.randomUUID()` / `uuid.uuid4()`, and noted the fallback pipeline `zAdd` trade-off.
  - §4: Replaced fake `fallback-cached@example.com` / `1970-01-01` `{ success: true }` fallback with Fail-Closed `UpstreamUnavailableError`, `createUserFacade` factory (`timeout: 6000` > inner 5000 ms fetch timeout), and URL-encoded Python `user_id`.
- Repaired self-contradictory anti-patterns in `glue-coding/references/security-patterns.md`:
  - §1: Raw-body HMAC verification (`verifyWebhookSignature` / `verify_webhook_signature`) **before** `JSON.parse` with clock-skew, ASCII-digit check, case-insensitive `sha256=` prefix stripping, and 64-hex length checks.
  - §2.1 & §2.2: Added recursive `canonicalize()` (including `Date.toISOString()`) to TS `generateIdempotencyKey`, synced TOC, and replaced module-level `createClient()` + naive `SET NX` + unconditional `DEL` with injected Redis client + 3-state Lua CAS lease scripts (`ACQUIRE_LUA` / `COMPLETE_LUA` / `RELEASE_LUA`) with fail-closed default (`canReleaseOnError` / `can_release_on_error` opt-in) and lost-lease detection (`COMPLETE_LUA !== 1`).
  - §3: Added `WeakSet` / `_seen` cycle guards, `Error` / `Date` / `Buffer` / `bytes` / `tuple` / `set` / non-string dict key handling, `HTTP_TRANSPORT_KEYS` stripping, and `Bearer` / query secret scrubbing.
  - §4.3: Added 3-bullet OS Subprocess Hardening checklist (`shell: false`, concurrent `stdout`/`stderr` drain, process-group kill + scrubbed `env`).
- Synchronized patch version `3.0.2` across `glue-coding/SKILL.md` (`metadata.version`), `README.md`, `test/validate-canonical-package.ps1`, and `glue-code.ps1` fallback. Two-axis `Standards` + `Spec` review findings resolved. Gate: **READY**.
- Post-patch S4/S5 GREEN behavioral regression (Arm B vs `v3.0.1` Arm A, transcript-verified 0 contamination, TS blocks syntax-checked via `stripTypeScriptTypes`): eliminated both `references/`-induced defects (`S4` now uses Lua CAS + `MARK_AMBIGUOUS_LUA` instead of non-CAS `redis.del` and links `overallSignal` < `16s` breaker; `S5` keeps fail-closed lease on `TimeoutError` and enforces `leaseMs > erpBreakerTimeoutMs > erpTimeoutMs`), while confirming `Permissive licenses only` transitive-audit over-ticking (`E-4`) remains a `SKILL.md`-level item deferred to `v3.1`.

## [3.0.1] - 2026-12-08
- Full cross-model replication on `gemini-4-argon` (3 scenarios × RED/GREEN, 6 runs): S1 again selected `pdf-lib` in both arms, with GREEN adding evaluation and verification structure; S2 RED retained a hand-rolled retry loop and a timestamp-based fallback key while GREEN used production resilience libraries, deterministic keys, Redis, schemas, and lifecycle management; S3 GREEN selected `python-slugify` and included CJK/multilingual hard cases, validating v3.0's input-domain repair on a second model.
- REFACTOR: the Output Checklist now applies by relevance. Inapplicable items require `N/A` plus a reason; agents must not invent idempotency fields, network error codes, or empty resource lifecycles for pure deterministic functions merely to tick boxes.
- Verification honesty hardened: proposed tests/audits do not count as executed gates, and unrun scorecard or audit values must be labeled unverified rather than presented as results.
- Patch version synchronized across `SKILL.md`, README, canonical validator, and launcher fallback. Gate: **READY**; tagged `v3.0.1` (the existing `v3.0` tag remains unchanged).

## [3.0] - 2026-12-07
- **BREAKING**: `glue-coding/SKILL.md` body rewritten English-only (1,564 → 845 words); the Chinese companion moved to `references/zh-CN.md` (includes the upstream 拼好码 superset framing).
- Absorbed the upstream pin-hao-ma evolution: 5-rung Decision Ladder, Deviation Protocol (justified-exception procedure for self-builds), Machine Gates (AI cannot self-certify), supply-chain observability as a reuse precondition, and the no-SDK-leak-into-domain rule.
- Merged the MUST/MUST NOT walls and the Output Checklist into a single 17-item observable checklist; added When NOT to Use and Common Mistakes sections.
- New `references/mcp-integration.md` (rules-first: JSON Schema tool discipline, two-channel error contract, auth rules, `_meta` W3C trace propagation per MCP spec `2026-07-28`; code examples deferred to the next iteration).
- Fixed the self-contradiction in `references/integration-patterns.md`: hand-rolled TS retry replaced with `p-retry`; the §3 rate limiter is now labeled "prefer a maintained library".
- Installers and tests synced: 5 required references, frontmatter `metadata.version` bumped to `"3.0"`.
- Iteration tooling: official `skill-creator` (Apache-2.0) installed as the 4th iteration tool at `.lingma/skills/skills/skill-creator/`.
- Governance: legacy `handoverbook.md` replaced by this CHANGELOG plus `docs/iterations/iteration-log.md`.
- TDD pressure evals executed (3 scenarios × RED/GREEN, 6 subagent runs): S2 decisive (RED hand-rolls retry/idempotency under authority pressure, GREEN fully compliant with dual breakers + deterministic keys + machine gates); S3 exposed the line-count proxy defect in the Build-vs-Buy boundary → REFACTOR: input-domain coverage qualifier, new "Data-coverage utility → Buy" row, and a machine-gate requirement that acceptance tests include input-domain hard cases.
- Cross-model validation (2026-12-08): S2 RED discriminating behaviour (hand-rolled retry, no circuit breaker) reproduced on a second model (Agnes 2.5 Pro-alpha), strengthening the evidence from single-model to 2-model. Full S1/S3 cross-model replication still pending (blocked on provider credentials).
- Attribution: marked the methodology source ([tradecatlabs/vibe-coding-cn](https://gitlab.com/tradecatlabs/vibe-coding-cn), MIT) in `SKILL.md` frontmatter (`inspired-by`) and body lineage note, in `references/zh-CN.md`, and in `README.md`.
- Distribution: listed on skills.sh; `npx skills add libering/glue-coding-skill` installs only `glue-coding` (internal iteration tools marked `metadata.internal`); README gained a Quick Install section + install badge.
- Gate: **READY** (all 7 axes >= 4; A4 5/5 with RED/GREEN/REFACTOR evidence recorded in `docs/iterations/iteration-log.md`); tagged `v3.0`.

## [2.4] - 2026-08-01 / 2026-07-07
- **Canonical Package Repair (2026-08-01)**: Migrated runtime skill to `glue-coding/SKILL.md`, moved runtime references under `glue-coding/references/`, updated `install.ps1` / `install.sh` for nested `<skills-directory>/glue-coding/` installs + `.glue-coding/references/`, and removed legacy root `skill.md` (**breaking change** for old root path consumers). Note: runtime discovery, cross-model, and behavior evaluations remain unexecuted outside structural/installer verification.
- **Iteration Governance & Scoring (2026-07-07)**: Promoted `review` skill to `.lingma/skills/skills/review/`, installed `writing-skills` and `find-skills` tooling, and established the 7-axis rubric in `references/skill-iteration-rubric.md`.
- **Exports & Anti-Duplicate Rules (2026-06-25)**: Prohibited duplicate/conflicting exports within a module scope and expanded required adapter exports to core functions/classes.

## [2.3] - 2026-06-23
- Added test isolation requirements eliminating module-level side effects via dependency injection.
- Added explicit ESM / CommonJS compatibility verification requirements across code and test configs.

## [2.2] - 2026-06-21
- Enforced exporting schemas, types, and custom error classes from adapter modules.
- Rewrote `references/integration-patterns.md` circuit breaker examples using `opossum` (TS) and `pybreaker` (Python).
- Added deterministic SHA-256 idempotency key examples in `references/security-patterns.md`.
- Updated `install.ps1` and `install.sh` to auto-install reference files.

## [2.1] - 2026-06-21
- Added explicit anti-patterns blocking timestamp/random idempotency keys, fire-and-forget async module init, unthrown custom error types, doc-only resilience, and <50-line unnecessary dependencies.
- Required verifying test framework collection (Vitest/Jest/pytest).

## [2.0] - 2026-06-18
- Added Community Reputation Gate and Build vs. Buy matrix (`references/dependency-evaluation.md`), AI Transparency checklists, supply-chain lock/audit checks, and permissive-license restrictions (highlighting AGPL-3.0 Section 13 & FSF process-isolation caveats).
- Recommended pairing with [Ponytail](https://github.com/DietrichGebert/ponytail).

## [1.5] - 2026-06-14
- Upgraded security and resilience guidance with distributed Redis idempotency, PII redaction, license isolation notes, jittered exponential backoff, OpenTelemetry trace propagation, and Redis sliding-window rate limiting.
