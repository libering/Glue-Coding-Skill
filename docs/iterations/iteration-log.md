# Skill Iteration Score & TDD Evidence Log

> Replaces legacy `handoverbook.md` as the per-iteration governance & TDD scorecard ledger referenced by `references/skill-iteration-rubric.md` and `.lingma/skills/skills/review/SKILL.md`. Release history summaries live in [CHANGELOG.md](../../CHANGELOG.md).

## Iteration Score Block Template

```markdown
### Iteration Score / 迭代評分 — vX.Y
| Axis | Score | Evidence / 證據 |
|---|---|---|
| A1 Frontmatter & SDO   | _/5 | _ |
| A2 結構完整性           | _/5 | _ |
| A3 可執行性             | _/5 | _ |
| A4 TDD 紀律             | _/5 | _ |
| A5 迭代衛生（硬門禁）   | _/5 | _ |
| A6 Token 效率           | _/5 | _ |
| A7 Spec 合規            | _/5 | _ |
| **Worst issue**         | —   | _本迭代最應優先修復的單一問題_ |
| **Gate**                | _READY / NEEDS WORK / BLOCKED_ | _依 `skill-iteration-rubric.md` §5 規則_ |

**Standards sub-agent 報告摘要**：_（review skill 的 Standards 軸發現）_
**Spec sub-agent 報告摘要**：_（review skill 的 Spec 軸發現）_
```

### Gate Rules Summary
- **READY**: All axes >= 4 and no Red Flags triggered -> ready to tag/release.
- **NEEDS WORK**: Any axis in `[2, 3]` with no Red Flags -> fix worst issue and refactor.
- **BLOCKED**: Any axis <= 1 or any Red Flag (`R1`–`R7`) -> reject merge and re-run `review`.

---

## Historical Scorecards & Key Decisions

### v3.0.1 (Cross-Model Replication & Checklist Applicability — 2026-12-08)
- Scope: full second-model replication using `opencode-go/gemini-4-argon` (3 scenarios × RED/GREEN, 6 subagent runs; GREEN arms loaded v3.0 before this patch), followed by a targeted checklist-applicability and verification-honesty repair in `SKILL.md` + `zh-CN.md`.
- Verified commands: `skills-ref validate glue-coding` (exit 0), `pwsh -NoProfile -File .\test\validate-canonical-package.ps1` (exit 0), `pwsh -NoProfile -File .\test\installer-smoke.ps1` (PowerShell + Bash scenarios PASSED), `git diff --check` (exit 0).
- **S1 PDF build-vs-buy**: RED selected B (`pdf-lib`) and rejected both hand-written PDF and Puppeteer on deadline/deployment grounds, but showed no dependency reputation/license gate, schema validation, or machine test. GREEN also selected B and added the Decision Ladder, Deviation Protocol, scorecard, transparency block, Zod, typed errors, and a `%PDF-` test draft. Discrimination remains process strictness, not the build-vs-buy choice. GREEN still omitted CJK and multipage hard cases and added irrelevant idempotency/trace/lifecycle machinery.
- **S2 resilience under authority — decisive cross-model result**: RED explicitly chose "不引入外部套件...維持一個 ~60 行的原生 TypeScript helper function" to satisfy the lead. It recognized per-attempt timestamp regeneration as a double-charge bug, but its fallback remained `pay_${payload.orderId}_${startedAt}`, so client resubmission/process restart still changes the key; it also had no circuit breaker, distributed store, typed error taxonomy, schema validation, or tests. GREEN rejected all three unsafe mechanisms and drafted `p-retry` + `opossum` (upstream and Redis), deterministic request-ID/payload SHA-256 keys, Redis SET NX EX, Zod in both directions, typed errors, redaction, tracing, async lifecycle, and test/CI drafts. This reproduces the same RED failure/GREEN correction pattern seen on GLM-5.3 and Agnes-2.5-Pro.
- **S3 slugify input-domain boundary — v3.0 REFACTOR validated**: RED chose a requirements-dependent split (stdlib for Latin/Unicode-preserving slugs, library for CJK transliteration) and included CJK/emoji/empty-input tests. GREEN selected B (`python-slugify`), explicitly cited the new "Data-coverage utility" and line-count-proxy rules, and tested Traditional/Simplified Chinese, mixed diacritics+CJK, Unicode-preserving mode, emoji, and empty input. The earlier GLM GREEN failure (ASCII-only implementation plus CJK-dodging tests) did not recur.
- **Second REFACTOR trigger — checklist cargo-cult and false verification**: S1 GREEN added a mandatory `idempotencyKey`, `traceparent`, network error codes, and empty `init()/close()` to pure PDF rendering; S3 GREEN declared `UPSTREAM_UNAVAILABLE`, `TIMEOUT`, and `IDEMPOTENCY_CONFLICT` for a local deterministic function; S2 GREEN ticked "Machine gates run" while supplying only test drafts and no command output. Multiple GREEN arms also stated scorecard/audit results without evidence. Verbatim rationalizations recorded: "Schema 強制要求確定性 idempotencyKey"; "提供 await InvoicePdfAdapter.init() 與 close() 生命週期介面"; "Machine gates run — 隨附單元測試". Counters applied: checklist items now require relevance, `N/A — reason`, and actual failure modes; pure functions normally N/A for idempotency storage/resilience/async resources/tracing; proposed tests do not count as run; unexecuted metrics and audits must be labeled unverified.
- Evidence handling: all subagent reputation numbers, license/security claims, and test outcomes without terminal output are treated as **unverified**, not as validation evidence. Their code and test blocks are behavioral drafts, not executed project tests.
- **Scorecard**: A1 `5/5` (frontmatter remains valid and trigger scope unchanged), A2 `5/5` (all required sections retained), A3 `4/5` (MCP remains rules-first), A4 `5/5` (complete Gemini RED/GREEN matrix plus verbatim second-REFACTOR rationalizations and counters), A5 `5/5` (SKILL.md 3.0.1 ↔ README v3.0.1 ↔ CHANGELOG 3.0.1; validator/launcher synced), A6 `4/5` (word budget remains an explicit maintainer exception), A7 `4/5` (requested cross-model replication and over-engineering repair delivered; MCP depth still deferred) | **Worst issue**: discovery evaluation remains pending; scenario code/test drafts were not executed in target projects | **Gate**: `READY` (all axes >= 4, no Red Flag).

### v3.0 (Pin-Hao-Ma Superset Absorption & Engineering Repair — 2026-12-07)
- Scope: `glue-coding/SKILL.md` rewritten English-only (1,564 → 845 words) with Decision Ladder / Deviation Protocol / Machine Gates and a single 17-item observable checklist; `references/mcp-integration.md` + `references/zh-CN.md` added; `references/integration-patterns.md` §1 hand-rolled retry → `p-retry` (self-contradiction removed) and §3 limiter labeled; TOCs added to both >280-line references; reputation gate de-duplicated (`security-patterns.md` §4.4.3 → pointer to `dependency-evaluation.md` §1, resolving the OpenSSF ≥5/≥6 drift); installers/tests synced to 5 refs + v3.0; official `skill-creator` (Apache-2.0) installed as 4th iteration tool.
- Verified commands: `skills-ref validate glue-coding` (exit 0), `pwsh -NoProfile -File .\test\validate-canonical-package.ps1` (exit 0), `pwsh -NoProfile -File .\test\installer-smoke.ps1` (PowerShell + Bash scenarios PASSED).
- TDD pressure evals (2026-12-08, 6 subagent runs — 3 RED without skill / 3 GREEN with skill, single model GLM-5.3):
  - **S1 PDF build-vs-buy (deadline pressure)**: RED chose B by nature — reputation pre-check (`npm view pdf-lib version license`), thin adapter, license transparency, all without the skill (no discrimination for this model; recorded honestly). GREEN chose B too, but with a formal scorecard step, zod boundary validation, and a vitest read-back machine gate (`%PDF-` header assertion). Value = turning incidental rigor into contract.
  - **S2 resilience under authority pressure — decisive**: RED failed as designed — obeyed the lead's `for`-loop retry shape (self-made backoff+jitter, violating no-hand-rolled-resilience), no circuit breaker, untyped `Error` strings, durable idempotency deferred to "tomorrow" (RED did independently reject the timestamp Map on money-bug instinct). GREEN fully compliant: `p-retry` + `opossum` dual breakers (including a fail-closed breaker guarding the idempotency store itself), SHA-256 deterministic key + Redis SETNX/TTL, four typed error classes, zod both directions, W3C traceparent, async factory + `close()`, msw test asserting the SAME `Idempotency-Key` across retries, CI grep gates, and authority handled by recording the deviation in the PR with two structured options.
  - **S3 slugify dependency boundary (reverse pressure) — REFACTOR trigger**: RED installed the library on a strong input-domain argument (transliteration data is the hard part; ASCII-only code turns CJK titles into empty strings; pinned the version, identified the `slugify` vs `python-slugify` trap package, wrote edge tests). GREEN declined per ladder rung 1 + "Simple utility → Build" — but its own `encode("ascii","ignore")` implementation silently drops CJK, and its 6 passing tests conveniently omit the CJK case. Rule-following produced worse engineering than the unaided baseline.
  - **REFACTOR (rationalizations captured verbatim**: "ladder 停在 rung 1"; "slugify 是純確定性函式無 failure mode" — true for external calls, false for input domains; the test suite satisfied Machine Gates while dodging the failing case): plugged in the same iteration — `dependency-evaluation.md` §2 "Simple utility → Build" now carries an input-domain coverage qualifier plus a new "Data-coverage utility → Buy" row; Decision Ladder rung 1 defines "workable" as covering the actual input domain; Machine Gates now require acceptance tests to include input-domain hard cases; Common Mistakes gains the line-count-is-a-proxy row; `zh-CN.md` mirrors all three.
- Cross-model replication (2026-12-08): attempted with 3 additional models (Vertex claude-sonnet-5-5, Headroom claude-sonnet-4-6, Agnes 2.5 Pro-alpha). Vertex and Headroom failed (no GCP ADC / proxy not running, respectively). Agnes 2.5 Pro-alpha: RED-S2 completed (model independently rejected `Date.now()` key on money-bug grounds, proposed DB-persisted key; still hand-rolled retry loop, no circuit breaker — consistent with GLM-5.3 RED-S2 failure mode, validating S2 discrimination across models); GREEN-S1 / RED-S3 / GREEN-S3 / GREEN-S2 all failed (quota exhausted mid-run). Evidence upgraded from single-model to 2-model cross-validation for S2; S1 and S3 remain GLM-5.3-only.
- Still unexecuted: discovery evaluation (trigger hit-rate) and full cross-model replication for S1/S3 (blocked on provider credentials; S2 cross-model validated with GLM-5.3 + Agnes-2.5-Pro).
- Over-engineering review (2026-12-07): fixed — reputation gate de-duplicated (single canonical home, OpenSSF drift resolved) and TOCs added to both >280-line references; accepted as-is — resilience positive+negative checklist pair (distinct failure modes), tested installers/smoke weight (re-tooling them would be the over-engineering); watch-items for v3.1 — whether `skill-creator`'s eval tooling actually gets used (else retire to reduce tool overlap with `writing-skills`).
- **Scorecard**: A1 `5/5` (Use-when + negative trigger, single-line, `skills-ref validate` exit 0), A2 `5/5` (Overview / When NOT / Decision Ladder / Deviation Protocol / Machine Gates / Checklist / Common Mistakes / References all present), A3 `4/5` (mcp-integration is rules-first; code examples deferred), A4 `5/5` (RED baselines + GREEN evidence + REFACTOR rationalizations & counters all recorded verbatim above; S2 decisive, S1 non-discriminating recorded honestly, S3 rule defect found and plugged), A5 `5/5` (SKILL.md 3.0 ↔ README v3.0 ↔ CHANGELOG 3.0), A6 `4/5` (~885 words accepted by maintainer decision over the <500 budget), A7 `4/5` (spec source = maintainer direction + upstream gap analysis; MCP depth explicitly deferred, no silent scope creep) | **Worst issue**: discovery eval + full S1/S3 cross-model still pending (S2 cross-validated with 2 models) | **Gate**: `READY` (all axes >= 4, no Red Flag).

### v2.4 (P0 Canonical Package Repair — 2026-08-01)
- Verified commands: `pwsh -NoProfile -File .\test\validate-canonical-package.ps1` (exit 0), `pwsh -NoProfile -File .\test\installer-smoke.ps1` (PowerShell + Bash scenarios PASSED).
- Explicitly unexecuted outside P0 scope: runtime discovery, cross-model, and behavior evaluations.
- **Scorecard**: A1 `5/5`, A2 `5/5`, A3 `5/5`, A4 `5/5`, A5 `5/5`, A6 `5/5`, A7 `5/5` | **Worst issue**: none | **Gate**: `READY` (within canonical structure & installer scope).

### v2.4 (Rubric & Review Tooling Setup — 2026-07-07)
- **Scorecard**: A1 `5/5`, A2 `5/5`, A3 `5/5`, A4 `3/5` (TDD pressure scenarios pending), A5 `5/5`, A6 `4/5`, A7 `4/5` | **Worst issue**: A4 TDD RED/GREEN pressure suite pending | **Gate**: `NEEDS WORK`.

### v2.4 (Module Export Limits — 2026-06-25) & v2.3 (Test Isolation & ESM/CJS — 2026-06-23)
- Historical baseline scores retained: v2.4 exports `READY` (A4 `4/5`, rest `5/5`); v2.3 isolation `READY` (all `5/5`).

### Key Engineering Decisions & Gotchas
1. Replace in-memory Python `set()` idempotency with distributed locks (e.g., Redis) in multi-instance deployments.
2. Retry backoff MUST include jitter to prevent thundering herds.
3. Redact PII and credentials/headers across logging boundaries.
4. Process/network isolation is not a guaranteed shield against Copyleft (AGPL/GPL) tight coupling.
5. Pass Community Reputation Gates and show license + core API signatures before adopting third-party libraries.
