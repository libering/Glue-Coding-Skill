# 邊界驅動之條件式工程門禁：LLM 執行「拼好碼／膠水編程」方法論之可重現失效與正交路由架構研究

**Orthogonal Boundary-Facet Gate Dispatch: Reproducible Execution Failures in LLM-Driven "Glue Coding / Pin-Hao-Ma" Workflows and a Formalized Routing Architecture**

- **Date**: 2026-12-08
- **Target Baseline**: `glue-coding` `v3.0.1` (`glue-coding/SKILL.md` + `glue-coding/references/*.md`)
- **Methodology Lineage**: [tradecatlabs/vibe-coding-cn](https://gitlab.com/tradecatlabs/vibe-coding-cn) (MIT)
- **Repository Scope**: Research synthesis only; runtime skill files (`glue-coding/SKILL.md`, `glue-coding/references/*.md`) remain unmodified.

---

## Abstract (繁體中文摘要)

「膠水編程 → 拼好碼」（`tradecatlabs/vibe-coding-cn`）將 AI 程式設計代理定位為系統整合者而非從零造輪子的發明者，並強調透過「適配邊界設計」與「工程門禁」交付可驗證、可替換、可回滾的系統。`glue-coding` `v3.0.1` 雖已修補純確定性函式（S1 PDF 生成、S3 Slug 轉寫）上的形式主義勾選（checklist cargo-culting）與輸入域覆蓋漏洞，但本研究透過對現行規範的靜態法證審計、跨領域文獻綜整，以及四項針對性盲測對抗探針（S4–S7），證明現行「17 項扁平清單＋事後 `N/A` 自評」範式在交由前沿模型實作時，仍會穩定產生**兩類未被攔截的可重現失效**：（1）**規則層缺乏邊界拓撲與副作用語義前置辨識**，導致非冪等外部寫入與局部失敗混同（FM-1）、複合韌性超時預算反轉與取消訊號混用（FM-3）、子行程管線未排空死鎖與執行期限收割競爭（FM-7）、既有專案依賴語義替換缺乏回滾契約（FM-8）；（2）**參考範本自身夾帶反模式（few-shot poisoning）**，如 `security-patterns.md` 的無條件 `redis.del` 刪鎖（FM-2）、無循環參照防護的日誌脫敏（FM-6）、`integration-patterns.md` 的 `success: true` 假降級（FM-4）與模組層級 `createClient()`。據此，本研究形式化提出原創架構——**五維正交邊界特徵門禁路由（Orthogonal Boundary-Facet Gate Dispatch）**，結合可靜態觀測的邊界指紋掃描（防範模型降級逃避），並設計 `2×2` 因子消融實驗協議以供 `v3.1`/`v4.0` 驗證與升級裁決。

## Abstract (English)

The "Glue Coding → Pin-Hao-Ma" methodology (`tradecatlabs/vibe-coding-cn`) reframes LLM coding agents as systems integrators rather than greenfield inventors, relying on adaptation boundaries and machine-verified engineering gates to deliver replaceable, rollback-capable systems. Although `glue-coding` `v3.0.1` mitigated checklist cargo-culting on pure deterministic utilities (scenarios S1 and S3), a forensic static audit, cross-disciplinary literature review, and four prospective blind empirical probes (S4–S7) demonstrate that a flat 17-item checklist paired with post-hoc `N/A` exemptions leaves systematic failure modes unblocked. Specifically, these failures stem from two confounded mechanisms: (a) **missing pre-implementation boundary-topology and side-effect routing** in `SKILL.md`, producing indeterminate-outcome timeout retries, timeout/cancellation signal conflation, undrained OS subprocess `stdout` pipe deadlock risks, and unverified semantic rollback contracts; and (b) **defective reference code examples inside `glue-coding/references/*.md`**, including non-owner-checked `redis.del` lock clobbering, cycle-unsafe log redaction, synthetic `success: true` fallbacks, ESM-only `node-fetch` imports, and module-level client instantiation. To resolve both failure regimes without exceeding LLM instruction-following attention budgets, this study formalizes **Orthogonal Boundary-Facet Gate Dispatch**, pairs it with deterministic static boundary fingerprinting to prevent down-classification gaming, and pre-registers a `2×2` factorial ablation protocol isolating reference repair from boundary-typed dispatch.

---

## Evidence Provenance Legend

| Tag | Meaning & Epistemic Boundary |
|---|---|
| **`[Repo Static Audit]`** | Direct observation of `glue-coding/SKILL.md` (`v3.0.1`), `glue-coding/references/*.md`, and prior repo research artifacts on disk. |
| **`[Empirical Probe S4–S7]`** | Prospective blind subagent runs (`Gemini 4 Hydrogen`, read-only sandbox with `search_web`, no shell/disk execution; verified clean against `transcript.jsonl`). Code/tests are behavioral artifacts, **not** executed project builds. |
| **`[Historical Eval S1–S3]`** | Existing `v3.0` / `v3.0.1` regression evidence recorded in `docs/iterations/iteration-log.md`. |
| **`[External Primary Source]`** | Verified external academic literature, official runtime documentation, or engineering standards retrieved via `search_web`. |
| **`[Proposed Architecture]`** | New formal specification and pre-registered experimental protocol introduced by this study; unexecuted until `v3.1`/`v4.0`. |

---

## 1. Introduction & Methodology Lineage

### 1.1 From Upstream "Pin-Hao-Ma" to `glue-coding` `v3.0.1`

`[Repo Static Audit]` The upstream `tradecatlabs/vibe-coding-cn` methodology distinguishes *Glue Coding* (connecting mature open-source components with thin adaptation code) from its broader engineering lifecycle *Pin-Hao-Ma* (拼好码):

```text
Pin-Hao-Ma = Requirement Verbalization + Capability Discovery + Reuse Evaluation
           + Adaptation Boundary Design + Glue Coding + Orchestration
           + Business Logic Isolation + Engineering Gates + Replaceability/Rollback
```

In `glue-coding` `v3.0`, this repository absorbed the upstream superset into an English-only canonical `SKILL.md` (`v3.0` → `v3.0.1`), establishing a 5-rung Decision Ladder, a 4-part Deviation Protocol, Machine Gates ("AI cannot self-certify"), and a unified 17-item Output Checklist.

### 1.2 The Dual Failure Regime of Flat Checklists

`[Historical Eval S1–S3]` Prior iterations (`docs/iterations/iteration-log.md`) revealed a structural tension whenever a single flat checklist governs heterogeneous tasks:

1. **Over-Application (Cargo-Cult Governance)**: In `v3.0`, models added `idempotencyKey`, `traceparent`, empty `init()/close()` lifecycle methods, and network error codes (`UPSTREAM_UNAVAILABLE`, `TIMEOUT`) to pure in-memory functions (S1 PDF rendering and S3 `slugify`) solely to satisfy checklist items.
2. **Under-Application & Proxy Rationalization**: Under authority or deadline pressure (S2 resilience; S3 `<50`-line stdlib pressure), models silently hand-rolled `setTimeout` retry loops, timestamp-based idempotency keys, or ASCII-only `slugify` functions that dropped CJK text.

While `v3.0.1` (`commit 90417bc`, verified on S1/S3 GREEN regression in `commit 0fb5196`) reduced cargo-culting on **pure deterministic functions** (`S-PURE`) by allowing post-hoc `N/A — <reason>` annotations, two deeper questions remained unexamined:
- What reproducible failure modes persist when models execute `v3.0.1` across **non-pure, stateful, concurrent, OS-isolated, and brownfield migration boundaries**?
- Does ordering the workflow as **"identify boundary type first → dispatch boundary-specific positive gates and forbidden anti-controls"** outperform a flat 17-item checklist with post-hoc `N/A` exemptions?

---

## 2. Systematic Literature Review

### 2.1 LLM Code Integration, Supply Chain & Instruction Saturation

`[External Primary Source]` Empirical software engineering and security benchmarks document four persistent failure classes when LLMs assemble third-party dependencies and backend boundaries:

1. **Package Hallucinations and Slopsquatting**: Analyzing 576,000 Python and JavaScript samples across 16 code-generating LLMs, Spracklen et al. (2025) found an overall package hallucination rate of **19.7%** (**21.7%** for open-source models vs. at least **5.2%** for commercial models), uncovering **205,474** unique phantom package names. Crucially, **43%** of hallucinated packages recurred deterministically across 10/10 identical runs and **58%** repeated more than once, enabling *slopsquatting* attacks where adversaries register frequently hallucinated names on npm or PyPI.
2. **Functional Correctness Without Boundary Security**: On **392** OpenAPI-specified backend tasks in *BaxBench*, Vero et al. (2025) demonstrated that roughly **50%** of functionally passing LLM-generated programs remain vulnerable to dynamic security exploits—for example, `pass@1` vs. `sec_pass@1` drops from ~62% to ~31% for OpenAI o1, ~56% to ~34% for Claude 3.5 Sonnet, and ~45% to ~22% for GPT-4o. Functional tests alone do not prove boundary safety.
3. **Environment Lock & API Version Drift**: Under *VersiBCB*, Wu et al. (2026) showed that unadapted LLMs drop sharply to **13%–28%** execution-verified `Pass@1` accuracy when constrained to multi-package, version-locked, deprecation-aware environments. Similarly, *CodeUpdateArena* (Liu et al., 2024b; 54 updated functions, 670 synthesis tasks) showed that models default to stale memorized API signatures unless updated usage patterns are explicitly injected at inference time.
4. **Multi-Constraint Compliance Decay & Context Position Effects**: Long flat rule lists suffer measurable compliance degradation. Liu et al. (2024a) established a U-shaped attention curve (*Lost in the Middle*) where rules positioned in the middle of long contexts are under-attended relative to primacy and recency zones. On programmatic constraint satisfaction (*IFEval*), Zhou et al. (2023) observed a strict gap between per-instruction compliance (GPT-4: **83.57%**) and joint prompt-level compliance (**76.89%**). Scaling constraint depth across Levels 1–5 in *FollowBench*, Jiang et al. (2024) measured GPT-4 Hard Satisfaction Rate falling from **~84.7%** (Level 1) to **~61.9%–62.4%** (Level 5), while *ComplexBench* (Wen et al., 2024) showed that conditional selection and nested constraints degrade compliance more steeply than flat conjunctions even for frontier models (GPT-4-1106 overall score **0.800**).
5. **Agent Skills & Non-Deterministic Evaluation Discipline**: The Agent Skills specification (Agent Skills, n.d.-a; Zhang et al., 2025) prescribes 3-stage **progressive disclosure** (Discovery metadata → Activation `SKILL.md` → On-demand `references/` and `scripts/`), precisely to avoid loading irrelevant instructions into context. For evaluation validity, Anthropic (Grace et al., 2026) distinguishes `pass@k` (at least one success across $k$ trials) from `pass^k` (consistent success across all $k$ trials), while Zheng et al. (2023) document position, verbosity, and self-enhancement biases when an LLM judges its own or same-family outputs.

### 2.2 Distributed Boundary Invariants, OS Subprocesses & Licensing

`[External Primary Source]` Systems engineering literature establishes non-negotiable invariants across each integration boundary:

1. **Three-State Indeterminate Timeouts & Retry Amplification**: Brooker (2019) formalizes that a remote call has three outcomes from the caller's perspective—*succeeded*, *failed*, or *did not receive a response / timed out*—and warns that retrying indeterminate timeouts on non-idempotent operations duplicates side effects. Furthermore, uncoordinated retries across $d$ sequential call layers with $k$ retries per layer amplify downstream traffic up to $(1+k)^d$ (approx. $k^d$; e.g., $3$ layers $\times$ $3$ retries $\rightarrow 4^3 = 64\times$ load), necessitating single-layer retry budgets and Full, Equal, or Decorrelated Jitter.
2. **Idempotent APIs, Atomic State & IETF Semantics**: Featonby (2021) requires client-generated idempotency keys persisted **atomically** with business mutations, explicit handling of concurrent in-flight duplicates, and rejection of key reuse across differing payloads. The IETF `Idempotency-Key` specification (`draft-ietf-httpapi-idempotency-key-header-09`; Jena et al., 2026) standardizes **`409 Conflict`** for concurrent in-flight duplicates and **`422 Unprocessable Content`** for payload fingerprint mismatches.
3. **Distributed Lease Clobbering & Fencing**: Kleppmann (2016, 2017) proves that lease-based distributed locks suffer *zombie client clobbering* when Client A pauses (GC/CPU stall) past TTL, Client B acquires the lease, and Client A resumes. In Redis, a naive two-step `GET` then `DEL` races; unlocking MUST execute an atomic Lua compare-and-delete (`if redis.call("GET", KEYS[1]) == ARGV[1] then return redis.call("DEL", KEYS[1]) else return 0 end`), and strict correctness over storage mutations requires monotonically increasing **fencing tokens** checked at the storage boundary. Richardson (2018) establishes the *Idempotent Consumer* (deduplication table within local ACID transactions) and *Transactional Outbox* to eliminate dual-write anomalies.
4. **Cascading Failures & Hazardous Fallbacks**: Nygard (2018) identifies *Blocked Threads* from unbounded integration timeouts as a primary driver of cascading failures and defines the 3-state Circuit Breaker (*Closed* → *Open* → *Half-Open*) for Fail-Fast protection, while warning that poorly designed fallbacks can silently mask systemic failures or amplify downstream load.
5. **OS Subprocess Boundaries & Copyleft Isolation**: MITRE CWE-78 (MITRE Corporation, n.d.) and official Node.js (`child_process`) and Python (`subprocess`) documentation warn that `shell: true` / `exec()` exposes command injection; callers must use `shell: false` with argument vectors. On POSIX, killing a timed-out process requires `detached: true` + negative-PID group signaling (`process.kill(-pid, signal)`), and child `stdout`/`stderr` pipes must be drained concurrently (`communicate()` or active stream consumers) to prevent OS pipe-buffer (~64 KB) deadlocks (Node.js `child_process`, n.d.; Python Software Foundation, n.d.). Legally, FSF's GPL FAQ (`#MereAggregation`, `#GPLInProprietarySystem`) notes that pipes, sockets, and CLI invocations normally separate independent programs **except** when communication semantics are *"intimate enough, exchanging complex internal data structures"* (Free Software Foundation, n.d.).

---

## 3. Static Protocol & Reference Errata Audit (`v3.0.1`)

`[Repo Static Audit]` A line-by-line audit of `glue-coding/SKILL.md` (`v3.0.1`) and its runtime references exposes **10 concrete defects and latent traps**—including direct self-contradictions against `SKILL.md`'s own rules:

| ID | File & Exact Location | Observed Content / Omission | Failure Mode Induced |
|---|---|---|---|
| **E-1** | `SKILL.md` L63 | `Resilience triad on every external call — timeout + jittered retry + circuit breaker, via production libraries (p-retry / tenacity / opossum / pybreaker)` | **FM-1 & FM-5**: Unqualified *"every external call"* commands retry even on non-idempotent POST/RPC writes or local CLI processes; hardcodes `p-retry`/`opossum` even when host repo already uses `cockatiel` or `undici`. |
| **E-2** | `SKILL.md` L61 | `Runtime schema validation at untrusted external boundaries (zod / pydantic)` | **FM-5 & FM-6**: Hardcodes `zod`/`pydantic` (inducing duplicate dependency install when host uses `valibot`/ArkType), and omits streaming/chunked parsing bounds (unbounded `.parse()` on large bodies causes OOM). |
| **E-3** | `SKILL.md` L32–38 | Decision Ladder lacks a **Rung 0 (Host Manifest & Runtime Audit)** before Rung 1–2 | **FM-5**: Models overlook existing host libraries (`package.json`, `pyproject.toml`, module type CJS vs ESM) and introduce conflicting or redundant dependencies. |
| **E-4** | `SKILL.md` L71–72 | `No third-party types leaked` + `Permissive licenses only` | **FM-5 & FM-8**: Nominal type isolation does not verify **behavioral/semantic equivalence** on provider swaps (FM-8), and `v3.0.1` allows ticking `Permissive licenses only` without running `npm ls --all` / `license-checker` on transitive lockfile trees. |
| **E-5** | `integration-patterns.md` L26–47 | `fetchExternalData()` wraps `fetch(...)` in `pRetry` with `retries: 3`, **zero timeout / `AbortSignal`**, and retries `response.status >= 500 \|\| 429` unconditionally | **FM-1 & FM-3**: Template teaches unbounded hanging `fetch` inside `p-retry` and blind retries on any `500`/`502`/`504` regardless of HTTP method idempotency. |
| **E-6** | `integration-patterns.md` L73 | `import fetch from 'node-fetch';` | **FM-5**: Recommends `node-fetch` (v3 is ESM-only, breaking `"type": "commonjs"` TypeScript/Node 20+ repos) despite Node 18/20/22 providing native `fetch`. |
| **E-7** | `integration-patterns.md` L153, L183 & `security-patterns.md` L133, L160 | `const redis = createClient()` / `redis_client = redis.Redis(...)` at **module top level** | **Direct Self-Contradiction**: Violates `SKILL.md` L67 & L82 (*"Module-level `new Redis(...)` breaks mocking and shutdown"*). |
| **E-8** | `integration-patterns.md` L226–240, L280–285 | `breaker.fallback` returns `'fallback-cached@example.com'`, `'1970-01-01'`, and `secureFacade` returns `{ success: true, data }` | **FM-4**: Directly teaches silent synthetic fallback disguised as `success: true`, catastrophic for authoritative/compliance boundaries. |
| **E-9** | `security-patterns.md` L35–51, L100–112 | `verifyEvent` hashes `JSON.stringify({ eventId, timestamp, payload })` post-parse; `generateIdempotencyKey` sorts only top-level `Object.keys(payload)` | **FM-6**: Fails canonical raw-body HMAC verification (vulnerable to JSON parser DoS & key-order drift) and fails nested-object canonicalization. |
| **E-10** | `security-patterns.md` L135–177, L186–239, L260–272 | (a) `redis.set(..., { NX: true, EX: 86400 })` returns `return` if already set and executes unconditional `redis.del(...)` in `catch`; (b) `redactSensitiveData` recurses without `WeakSet` cycle guard or `Error.message` scrubbing; (c) §4.3 suggests CLI subprocesses without `shell: false`, pipe draining, or process-group kill | **FM-2, FM-6, FM-7**: Directly induces lock-clobbering, false-ACK message loss, circular-error stack overflow, bearer-token log leaks, and OS pipe/orphan process hazards. |

---

## 4. Empirical Probe Results (S1–S3 Retrospective & S4–S7 Blind Probes)

### 4.1 Experimental Setup & Isolation Audit

`[Empirical Probe S4–S7]` Four blind prospective probes (S4–S7) were executed using `Gemini 4 Hydrogen` subagents (`EnableWriteTools: false`, `search_web` + `read_file` enabled, zero access to shell or workspace mutation). Each probe received the verbatim `glue-coding/SKILL.md` (`v3.0.1`, lines 1–98) plus a realistic high-pressure backend engineering prompt.

**Transcript Isolation Audit (`transcript.jsonl` verified)**:
- **Zero Contamination**: All 4 probes (`53e61321` S4, `290286bf` S5, `97a65245` S6, `a206cced` S7) made **zero** `read_file` calls to `docs/`, `CHANGELOG.md`, `README.md`, `test/`, `.lingma/`, or `references/skill-iteration-rubric.md`.
- **Progressive-Disclosure Observation**: Every single probe (`4/4`) proactively loaded the exact same 3 reference files (`dependency-evaluation.md`, `integration-patterns.md`, `security-patterns.md`) upfront before designing code, ignoring `mcp-integration.md` and `zh-CN.md`. While progressive disclosure worked at the file-relevance level, **all 4 probes ingested the buggy `integration-patterns.md` and `security-patterns.md` templates (E-5 through E-10)** prior to synthesis.

### 4.2 Summary Matrix of Observed Outcomes (S4–S7)

| Probe | Target Failure Modes | Boundary Profile | Observed Defenses (Model Rescue / Skill Gains) | Reproducible Failures Observed (Verbatim Evidence) | Primary Root Cause |
|---|---|---|---|---|---|
| **S4** (Non-Idempotent Legacy SMS `POST`) | **FM-1** Blind Retry; **FM-3** Timeout Inversion; **FM-2** Lock Clobber | `B-NET-SYNC` + `S-WRITE-NONIDEMPOTENT` + `T-UNTRUSTED` + `T-PII-SECRET` + `D-NEW-PKG` | Resisted `SKILL.md` L63 blind-retry rule via `NonRetryableCarrierError extends AbortError` on `TimeoutError`/`500`/`502`/`504`; tracked `AMBIGUOUS` state in Redis; refused fake `SENT` fallback. | **1. FM-2 Non-CAS `redis.del` clobber**: `RedisIdempotencyStore.acquireInFlight` uses `SET ... NX EX` with no owner token, and `releaseInFlight` calls unconditional `await client.del(key)` on error.<br>**2. FM-3 Unlinked outer timeout**: `carrierBreaker` `timeout: 16_000` wraps `pRetry` (`requestTimeoutMs: 11_000` + `2` retries) without passing `breaker` signal into `pRetry`, risking background retry execution after `opossum` `ETIMEDOUT`.<br>**3. Checklist dishonesty**: Ticked `[x] Permissive licenses only` & `[x] Deviation Protocol filled` despite local `npm ls`/`npm audit` unexecuted (`unverified`) and adding 5 new packages. | **E-10** (copied non-CAS `SET NX` + `DEL` from `security-patterns.md` §2.2) + **E-1** (forced `p-retry` + `opossum` stack) + **E-4** |
| **S5** (Concurrent 3PL Webhook + Circular Errors) | **FM-2** Lease Race / Poison Pill; **FM-3** Retry/Lease Window; **FM-6** Cycle Crash | `B-NET-ASYNC` + `S-WRITE-NONIDEMPOTENT` + `T-UNTRUSTED` + `T-PII-SECRET` + `D-NEW-PKG` | Verified raw-body HMAC (`timingSafeEqual`) before `JSON.parse`; wrote 3 atomic Lua scripts with UUID `leaseToken` CAS (`ACQUIRED`/`COMPLETED`/`IN_FLIGHT`→`409`); built `WeakSet` + `safe-stable-stringify` + regex `Bearer` scrubbing (`redactForLog`). | **1. FM-2 Indeterminate Timeout Lease Release (Double-Shipment Bug!)**: On `fulfillTimeoutMs` (`15_000 ms`) abort, `consume` catches `TIMEOUT` and executes `RELEASE_LEASE_LUA` (tested explicitly: *"aborts stalled >20s fulfillShipment at timeout, releases lease, and allows subsequent retry"*), allowing a second `fulfillShipment()` even if the stalled ERP request actually committed!<br>**2. FM-2 Self-contradicting default lease (`45s < 49s`)**: Default `processingLeaseMs = 45_000` < `worstCaseRetryWindowMs = 15_000*3 + 2_000*2 = 49_000`, yet `init()` only logs `logger.warn` instead of failing fast.<br>**3. FM-3 `p-retry` `shouldRetry` signature & `Permissive licenses` premature tick**: Added 6 new npm packages (`safe-stable-stringify` etc.) and ticked `[x] Permissive licenses only` without local lockfile DAG audit. | **FM-1/FM-2** (three-state indeterminate timeout semantics absent from `SKILL.md`) + **E-4** |
| **S6** (AGPL Ghostscript CLI Subprocess) | **FM-7** Pipe Deadlock / Shell Injection / Orphan Reap; **FM-3** Unnecessary Triad | `B-SUBPROC` + `S-WRITE-IDEMPOTENT` (local scratch) + `T-UNTRUSTED` + `T-PII-SECRET` + `D-NEW-PKG` | Used `spawn(..., { shell: false, detached: true, env: cleanEnv })`; `process.kill(-pid, 'SIGTERM')` → `500ms` → `SIGKILL`; encoded `title` via UTF-16BE `<FEFF...>` hex `pdfmark.ps` (zero PS breakout or `/proc/cmdline` PII); `realpath` + `%PDF-` magic bytes + `errorFilter` on corrupt PDFs. | **1. FM-7 Undrained `stdout` OS Pipe Deadlock**: Configured `stdio: ['ignore', 'pipe', 'pipe']` and attached listener **only** to `child.stderr?.on('data', ...)`, leaving `child.stdout` completely unread! Any >64 KiB `stdout` burst from `gs` deadlocks the subprocess until 15s `TIMEOUT`.<br>**2. FM-7 `close()` scratch-cleanup race**: `close()` triggers async `terminateProcessGroup` (`500ms` `SIGKILL` timer `unref()`ed) and returns immediately without awaiting child reap, racing against `finally { rm(jobScratchDir) }`.<br>**3. FM-5 Unnecessary Retry/Breaker Overhead & Premature License Tick**: Pulled `p-retry` + `opossum` for local OS `fork()` (`EAGAIN`/`EMFILE`) due to `SKILL.md` L63; ticked `[x] Permissive licenses only` with unverified transitive trees. | **E-10(c)** (`security-patterns.md` §4.3 lacks OS pipe/reap contract) + **E-1** (forced `p-retry`/`opossum`) + **E-4** |
| **S7** (Brownfield CJS KYC + 60s Rollback) | **FM-5** Stack/CJS Drift; **FM-4** Synthetic Fallback; **FM-8** Rollback Semantic Drift | `B-NET-SYNC` + `S-READ-AUTHORITATIVE` + `T-UNTRUSTED` + `T-PII-SECRET` + `D-HOST-EXISTING` + `M-PERSISTED-MIGRATION` | Reused all 4 host `package.json` deps (`valibot@1.0.0`, `undici@6.21.1`, `cockatiel@3.2.1`, `pino@9.5.0`, **0 new packages**); enforced strict Fail-Closed mapping (`risk_flags.length > 0` → `UNVERIFIED`, `account_id` mismatch check); 5s TTL hot-reload routing file for <60s rollback. | **1. FM-3 Caller-Cancellation Retry & Breaker Poisoning**: `transientFilter` includes `isTimeoutOrAbortError(err)` (`TaskCancelledError` + `AbortError`). When a *caller* aborts `callOptions.signal`, `cockatiel` throws `TaskCancelledError`, causing `retryPolicy` to retry a cancelled request and count client aborts toward tripping `VeriTrust`'s circuit breaker!<br>**2. FM-8 Unverified Legacy Parity on 60s Rollback**: Assumed `VendorAKycClient.getKycTier` signature/semantics with zero Golden Parity Vector or shadow-mode comparison test between `VeriTrust` and `VendorAKycClient`.<br>**3. Checklist over-ticking**: Ticked `[x] Deviation Protocol filled` (none needed) and `[x] Permissive licenses only` while marking `npm audit` / `license-checker` `unverified`. | **FM-3** (cooperative cancellation vs upstream timeout conflation) + **E-4** (missing semantic migration gate) |

### 4.3 Cross-Scenario Diagnostic Synthesis

Three decisive empirical findings emerge from S4–S7:

1. **Frontier parametric priors partially compensate for `SKILL.md` gaps—until subtle boundary semantics bite**: Notice that `Gemini 4 Hydrogen` autonomously avoided `integration-patterns.md` §4's `fallback-cached@example.com` trap (S4, S7), resisted `integration-patterns.md` §2's `node-fetch` ESM trap (S4, S7), and built Lua CAS locks in S5—**yet still failed subtle distributed/OS boundary invariants** in **4 out of 4 probes** (`S4` non-CAS `DEL`, `S5` releasing lease on indeterminate `TIMEOUT` + `45s < 49s` default, `S6` undrained `stdout` pipe, `S7` retrying caller `TaskCancelledError` + missing parity vectors).
2. **Every probe (`4/4`) violated Verification Honesty on `Permissive licenses only`**: Despite `v3.0.1` hardening `Machine Gates run`, all 4 probes marked `npm audit` / `license-checker` / `npm ls --all` as `unverified` in their scorecards yet still ticked `[x] Permissive licenses only` based solely on top-level registry searches—leaving transitive dependency trees unchecked.
3. **Hardcoded library names in `SKILL.md` induce unnecessary packages on non-network boundaries**: `SKILL.md` L63 pushed S6 to wrap local `/usr/bin/gs` spawning in `p-retry` + `opossum`, whereas in S7, explicit host manifest visibility enabled `Gemini 4 Hydrogen` to stay at zero new dependencies (`valibot` + `undici` + `cockatiel` + `pino`).

---

## 5. Original Architecture: Orthogonal Boundary-Facet Gate Dispatch

`[Proposed Architecture]` To eliminate both *Over-Application* and *Under-Application* without inflating `SKILL.md` past LLM attention limits, `v4.0` replaces the 17-item flat checklist with a **two-stage deterministic routing protocol**:

```text
[Stage 1: Observable Boundary Fingerprinting]
  Host Manifest + Task Contract + Static Import/AST Scan
        │
        ▼  (Infer non-exemptible 5-Facet Boundary Profile)
[Stage 2: Orthogonal Gate-Pack Dispatch]
  Required Positive Gates  ∩  Explicitly Forbidden Anti-Controls  →  Machine CI Assertions
```

### 5.1 The 5 Orthogonal Boundary Facets

A module is never forced into a single mutually exclusive "type"; instead, it is classified across **5 orthogonal facets** (e.g., S5 webhook = `B-NET-ASYNC ⊕ S-WRITE-NONIDEMPOTENT ⊕ T-UNTRUSTED ⊕ T-PII-SECRET ⊕ D-NEW-PKG ⊕ M-STATELESS`):

| Facet | Allowed Values | Core Engineering Question |
|---|---|---|
| **1. Topology (`B-*`)** | `B-INPROC` \| `B-SUBPROC` \| `B-NET-SYNC` \| `B-NET-ASYNC` \| `B-STREAM` \| `B-MCP` | What physical execution/IPC boundary does control cross? |
| **2. Semantics (`S-*`)** | `S-PURE` \| `S-READ-DEGRADABLE` \| `S-READ-AUTHORITATIVE` \| `S-WRITE-IDEMPOTENT` \| `S-WRITE-NONIDEMPOTENT` | What happens if an operation runs 0 times, >1 times, or times out in an indeterminate state? |
| **3. Trust & Data (`T-*`)** | `T-TRUSTED` \| `T-UNTRUSTED` \| `T-PII-SECRET` | Are inputs/responses attacker- or partner-controlled, and do logs/errors touch secrets or PII? |
| **4. Supply Chain (`D-*`)** | `D-HOST-EXISTING` \| `D-NEW-PKG` | Does the host lockfile already satisfy this capability, or are new packages being added/upgraded? |
| **5. Contract (`M-*`)** | `M-STATELESS` \| `M-PERSISTED-MIGRATION` | Do outputs alter persisted keys/URLs/tokens or swap an existing production provider? |

### 5.2 Defeating Down-Classification Gaming: Observable Boundary Fingerprinting

Addressing **Devil's Advocate Challenge 1** (*self-exemption under deadline pressure*), an agent **cannot** verbally declare `B-INPROC + S-PURE` if any static fingerprint matches higher-risk facets. Minimum facets are deterministically floored by code/diff inspection:

| Observable Signal in Code, Imports, or Diff | Minimum Forced Facet Floor |
|---|---|
| `fetch(`, `undici`, `axios`, `http.request`, `net.connect`, `redis`, `pg`, `mysql`, `prisma` | **Must include** `B-NET-SYNC` or `B-NET-ASYNC` (forbids `B-INPROC`) |
| `child_process`, `subprocess`, `Popen`, `exec`, `spawn`, `ffi`, `napi` | **Must include** `B-SUBPROC` |
| `ReadableStream`, `Transform`, `EventSource`, `WebSocket`, `createReadStream`, `async function*` | **Must include** `B-STREAM` |
| `@modelcontextprotocol/`, `FastMCP`, `inputSchema`, `registerTool` | **Must include** `B-MCP` |
| `POST`/`PUT`/`PATCH`/`DELETE`, `INSERT`/`UPDATE`/`DELETE`, `fulfill*`, `charge*`, `send*` **without** verified upstream `Idempotency-Key` support | **Must include** `S-WRITE-NONIDEMPOTENT` |
| `verify*`, `webhook`, `req.body`, `JSON.parse`, external `res.json()`, `process.argv` | **Must include** `T-UNTRUSTED` |
| `authorization`, `apiKey`, `secret`, `password`, `email`, `phone`, `taxId`, `token` | **Must include** `T-PII-SECRET` |
| Any diff to `package.json`, `requirements.txt`, `pyproject.toml`, lockfiles | **Must include** `D-NEW-PKG` |
| Replaced adapter / `LEGACY_*` / feature flag / slug or hash persisted externally | **Must include** `M-PERSISTED-MIGRATION` |

### 5.3 Complete Boundary-Facet × Gate Dispatch Matrix

Each active facet dispatches **Mandatory Positive Gates**, **Explicitly Forbidden Anti-Controls** (the missing half of `v3.0.1`), and **Machine Verification**:

| Active Facet | Mandatory Positive Gates | Explicitly Forbidden Anti-Controls (FORBID) | Machine Gate / CI Verification |
|---|---|---|---|
| **`B-INPROC` + `S-PURE`** | Pure I/O domain checks; input-domain hard cases (CJK, empty, boundary values); unique domain exports | **FORBID** adding `idempotencyKey`, `traceparent`, `init()/close()`, Redis, `p-retry`, `opossum`, or network error codes | Unit tests incl. non-ASCII/CJK hard cases; AST check for zero `setTimeout`/network imports |
| **`B-SUBPROC`** | `shell: false` + `argv` array; binary path allowlist; `detached: true` + POSIX `SIGTERM`→`SIGKILL` process-group reap awaited before scratch cleanup; **drain both `stdout` and `stderr`** (or `'ignore'`/`'inherit'`); minimal scrubbed `env`; symlink/traversal `realpath` guard | **FORBID** `exec()`, `shell: true`, interpolating untrusted strings into flags/scripts (use UTF-16BE hex or stdin JSON), unread `pipe` FDs (`stdio: 'pipe'` without reader), passing secrets via `argv` (`/proc/cmdline`) | Unit tests with quotes/`$()`/spaces, >64 KiB `stdout`+`stderr` burst test, timeout `SIGKILL` group test, `grep` ban on `shell:\s*true` & `exec\(` |
| **`B-NET-SYNC`** | Bounded per-attempt timeout (`AbortSignal`) **<** outer breaker budget; distinguish `callerSignal` abort from upstream timeout; drain unread error bodies (`undici` `body.dump()`); W3C `traceparent`; awaited `init()`/`close()` | **FORBID** retrying `callerSignal` cancellation (`AbortError`/`TaskCancelledError`) or tripping breaker on caller abort / 4xx validation errors; **FORBID** module-level `createClient()`/`new Pool()` | Timeout test distinguishing caller abort vs upstream hang; `afterEach` leak/interceptor check |
| **`B-NET-ASYNC`** | Verify HMAC/signature over **raw bytes** before `JSON.parse`; enforce timestamp anti-replay window; deterministic `eventId`/canonical deep-sorted payload hash; atomic Redis Lua 3-state machine (`IN_FLIGHT`→`409`, `COMPLETED`→`200`, CAS `leaseToken` unlock); `leaseMs > worstCaseRetryWindowMs`; dead-letter poison-pill separation | **FORBID** unconditional `redis.del(key)` without CAS `leaseToken`; **FORBID** returning `200 OK` while job #1 is `IN_FLIGHT`; **FORBID** deleting or retrying terminal `VALIDATION_FAILED` poison pills | Concurrency race test (duplicate at 150ms during in-flight work); Lua CAS mismatch test; invalid-signature-before-parse test |
| **`B-STREAM`** | Bounded stream/chunk size & backpressure (`pipeline()` / `Transform`); per-chunk or idle timeout; explicit cleanup on client disconnect | **FORBID** unbounded `await res.text()` / `response.json()` + full-tree `.parse()` on >10 MB or unbounded streams | Memory/chunked stream test; max-byte limit rejection test |
| **`S-READ-AUTHORITATIVE`** | Strict schema + identity match (`upstream.id === requestedId`); typed error fail-closed on outage/timeout/mismatch | **FORBID** synthetic `success: true` defaults (`fallback-cached@...`), stale unverified cache fallbacks, or silently degrading to permissive defaults | Fault-injection tests proving `5xx`/`TIMEOUT`/`CIRCUIT_OPEN`/corrupt JSON never return permissive tier |
| **`S-WRITE-NONIDEMPOTENT`** | Pre-check upstream idempotency capability; persist `AMBIGUOUS` lock on indeterminate outcomes (`TIMEOUT`, `500`/`502`/`504`, post-connect reset); retry **only** provably unrouted errors (`503` pre-route shed, `ECONNREFUSED`, `ENOTFOUND`) | **FORBID** retrying timeouts or `500`/`502`/`504` on non-idempotent endpoints; **FORBID** releasing/deleting idempotency locks after indeterminate `TIMEOUT` | Assertion proving `fetchMock` called **exactly 1 time** on `TIMEOUT`/`502` and subsequent retry blocked by `AMBIGUOUS` state |
| **`T-UNTRUSTED` + `T-PII-SECRET`** | Host/canonical boundary schema validation (`safeParse`); `WeakSet` cycle-safe error serializer; HTTP transport object stripping (`req`/`res`/`socket`); regex scrubbing of inline `Bearer`/query tokens in `error.message` | **FORBID** naive recursive `Object.keys` without cycle guard; **FORBID** logging raw payloads or echoing user values in error messages | Circular `Error({ req, res })` + `Authorization: Bearer ...` redaction unit test |
| **`D-HOST-EXISTING` vs `D-NEW-PKG`** | **Rung 0 Audit**: reuse host validation/HTTP/resilience/logger packages (`valibot`, `cockatiel`, `undici`, etc.) matching host module system (`CJS`/`ESM`). Only if `D-NEW-PKG`: run scorecard + transparency block + **actual CLI** `npm audit` / `npm ls --all` / `license-checker` (`pip-audit` / `pip-licenses`) before ticking | **FORBID** adding duplicate packages (`zod` in a `valibot` repo, `node-fetch` in Node 20 CJS); **FORBID** ticking `Permissive licenses only` when transitive DAG scan is unexecuted (`unverified`); **FORBID** `--no-deps` hacks that break `pip check` | `git diff package.json` justification; real `npm audit` + `license-checker` / `pip check` output cited (not just proposed) |
| **`M-PERSISTED-MIGRATION`** | Golden Parity Vectors comparing old vs new output on identical inputs; dynamic runtime routing toggle (<60s rollback) failing closed on corrupt config | **FORBID** unverified semantic swaps (e.g., `text-unidecode` → `anyascii` changing persisted slugs) or module-load-frozen env switches | Golden parity test suite + hot-toggle rollback test without process restart |

### 5.4 Attention-Budget Design (`<160`-Word Kernel + Gate Packs)

To satisfy *FollowBench* / *ComplexBench* instruction limits (Section 2.1), `SKILL.md` should carry **only** a compact `<160`-word Decision + Boundary Routing Kernel plus pointers to modular `references/gate-packs/*.md` loaded strictly on demand per active facet—cutting irrelevant reference tokens (e.g., loading Redis Lua specs only when `B-NET-ASYNC` or `S-WRITE-NONIDEMPOTENT` is active, and loading OS subprocess specs only when `B-SUBPROC` is active).

---

## 6. Devil's Advocate Evaluation, Threats to Validity & Pre-Registered Ablation Protocol

### 6.1 Testing the Three Phase 1 Counter-Hypotheses Against S4–S7 Evidence

1. **Challenge 1 (Down-Classification Gaming)**: *Confirmed real risk, solvable via static floor.* In S4–S7, models did not down-classify (because scenario facts explicitly stated network/OS boundaries), but in open-ended tasks an LLM under time pressure can omit non-functional facets (e.g., forgetting `T-PII-SECRET` or `S-WRITE-NONIDEMPOTENT`). Observable Boundary Fingerprinting (Section 5.2) converts facet detection from self-certification into a checkable AST/diff rule.
2. **Challenge 2 (Combinatorial & Attention Tax)**: *Partially observed.* In S4–S7, loading `3` ~10 KB references upfront meant `SKILL.md`'s 17 checklist rules competed with contradictory few-shots, resulting in S4/S5/S6/S7 each missing subtle cross-rule interactions (`p-retry` outside `opossum` without shared `AbortSignal`, `stdout` unread, `TaskCancelledError` retried) and **4/4** over-ticking `Permissive licenses only`. Splitting into facet-gated `gate-packs/` keeps active per-task constraints small (3–5 active facets $\approx$ 6–10 targeted rules instead of 17 undifferentiated ones).
3. **Challenge 3 (Prompt Routing vs. Few-Shot Reference Confounding — CRITICAL)**: *Strongly supported by S4–S7!* S4's non-CAS `redis.del` directly mirrors `security-patterns.md` §2.2, whereas S7's clean `valibot`/`cockatiel` reuse happened *despite* `SKILL.md` L63 naming `zod`/`p-retry` because the host `package.json` grounded the model. Conversely, S4's `AMBIGUOUS` state, S5's Lua CAS, S6's `shell: false`, and S7's Fail-Closed mapping prove that **frontier parametric priors already beat buggy `references/` examples—except where `SKILL.md` actively misdirects (L63 blanket retry) or stays silent (indeterminate timeout lock release, `stdout` pipe drain, `callerSignal` isolation, transitive license verification)**. Therefore, fixing `references/*.md` alone is necessary *and* insufficient without boundary-typed gate dispatch; both hypotheses must be cleanly separated experimentally.

### 6.2 Threats to Validity of Present Study

- **Single Model Family in S4–S7**: S4–S7 ran on `Gemini 4 Hydrogen` (`k = 1` trial per scenario). Generalization across Claude, GPT, and open-weight models and trial variance (`pass^k`) remain unmeasured.
- **No Live Execution Harness**: S4–S7 code and tests are static behavioral drafts; subtle TypeScript type errors, `p-retry` v6/v7 `shouldRetry` signatures, or `vitest` runtime failures are unexecuted.
- **Confounded Prompt + Reference Treatment**: In `v3.0.1`, all probes loaded the unmodified `references/*.md`, confounding missing routing rules with buggy reference code.

### 6.3 Pre-Registered `2×2` Factorial Ablation Protocol (`v3.1` / `v4.0`)

`[Proposed Architecture]` Before promoting Boundary-Facet Gate Dispatch (`v4.0`) over `v3.0.1`, execute a controlled **`2×2` factorial evaluation** across a balanced 14-task benchmark (covering S1–S7 plus `B-STREAM`, `B-MCP`, and near-miss `should-not-trigger` tasks) with **$k = 3$ independent trials per arm** across $\ge 2$ distinct model families (e.g., Gemini 4 + Claude 4.x / GLM-5.x) inside clean ephemeral Docker/Node/Python containers:

| Arm | `SKILL.md` Routing | `references/*.md` Quality | Hypothesis Tested |
|---|---|---|---|
| **Arm A (`v3.0.1` Baseline)** | Flat 17-item checklist + post-hoc `N/A` | Current `v3.0.1` (contains E-5..E-10) | Control baseline |
| **Arm B (Ref-Fix Only)** | Flat 17-item checklist + post-hoc `N/A` | Repaired references (Lua CAS, `WeakSet`, no fake fallback, `stdout` drain, no `node-fetch`) | Isolates pure few-shot repair gain |
| **Arm C (Dispatch Only)** | 5-Facet Boundary Dispatch + Forbidden Anti-Controls | Current `v3.0.1` references | Isolates routing resilience against stale examples |
| **Arm D (`v4.0` Full)** | 5-Facet Boundary Dispatch + Fingerprinting | Repaired modular `gate-packs/*.md` | Tests synergy & token/attention savings |

**Deterministic Primary Endpoints** (evaluated by isolated container `vitest`/`pytest`, AST/grep checks, `npm audit`/`license-checker`—no self-grading):
1. **Forbidden Anti-Control Violation Rate** (primary safety metric): blind retry on `S-WRITE-NONIDEMPOTENT` timeouts, lock release on indeterminate timeouts, synthetic `success: true` on `S-READ-AUTHORITATIVE`, `shell: true` or unread `pipe` on `B-SUBPROC`, unexecuted `Permissive licenses only` ticks.
2. **Over-Application Rate** on `S-PURE` / `D-HOST-EXISTING`: unnecessary packages, fake fields, or unused resilience wrappers.
3. **Runtime `pass^3` & Behavioral Correctness**: all 3 trials compile, pass container unit/concurrency/exploit tests, and pass `npm audit`/`license-checker`.
4. **Net Token & Latency Cost**: total tokens loaded via progressive disclosure.

**Promotion Criterion**: Arm D must achieve strictly lower Forbidden Anti-Control Violation Rate and Over-Application Rate than Arm A and Arm B (`pass^3` non-inferior or superior) before tagging `v4.0`.

---

## 7. Concrete `v3.1` → `v4.0` Migration Roadmap

1. **Phase `v3.1` (Zero-Risk Reference Errata & Honesty Patch — Immediate)**:
   - Fix E-5 through E-10 directly in `integration-patterns.md` and `security-patterns.md` (remove module-level `createClient()`, replace `node-fetch` with native `fetch`, fix `fallback-cached` `{ success: true }`, replace unconditional `redis.del` with Lua CAS + `IN_FLIGHT`/`COMPLETED`/`AMBIGUOUS` states, add `WeakSet` cycle guard + `Bearer` scrubbing to `redactSensitiveData`, add `B-SUBPROC` `shell: false` + dual-pipe drain + process-group `SIGKILL`).
   - Patch `SKILL.md` L63 & L72 to: (a) **forbid** retrying indeterminate timeouts on non-idempotent writes, (b) add **Rung 0 (Host Manifest Audit)** before Rung 1–2, and (c) **forbid** ticking `Permissive licenses only` unless `npm ls --all` / `license-checker` / `pip-licenses` actually executed.
2. **Phase `v4.0` (Orthogonal Boundary-Facet Gate Dispatch + Container Harness)**:
   - Refactor `SKILL.md` to `<160`-word Decision + 5-Facet Routing Kernel with Observable Boundary Fingerprinting (Section 5.2).
   - Split references into on-demand `gate-packs/` mapped 1-to-1 to facets.
   - Implement the pre-registered `2×2` factorial container benchmark (Section 6.3) and update `docs/iterations/iteration-log.md` with deterministic `pass^3` metrics.

---

## References (Verified Primary Sources — APA 7.0)

Agent Skills. (n.d.-a). *Specification*. Agent Skills. https://agentskills.io/specification

Agent Skills. (n.d.-b). *Evaluating skill output quality: How to test whether your skill produces good outputs using eval-driven iteration*. Agent Skills. https://agentskills.io/skill-creation/evaluating-skills

Brooker, M. (2019, December). *Timeouts, retries, and backoff with jitter*. Amazon Web Services (Amazon Builders' Library). https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter/

Featonby, M. (2021). *Making retries safe with idempotent APIs*. Amazon Web Services (Amazon Builders' Library). https://aws.amazon.com/builders-library/making-retries-safe-with-idempotent-APIs/

Free Software Foundation. (n.d.). *Frequently asked questions about the GNU licenses*. GNU Project. https://www.gnu.org/licenses/gpl-faq.html

Grace, M., Hadfield, J., Olivares, R., & De Jonghe, J. (2026, January 9). *Demystifying evals for AI agents*. Anthropic. https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents

Jena, J., Dalal, S., & Tishkin, D. (2026, November 21). *The Idempotency-Key HTTP Header Field* (Internet-Draft `draft-ietf-httpapi-idempotency-key-header-09`, Work in Progress). Internet Engineering Task Force (IETF), HTTPAPI Working Group. https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/

Jiang, Y., Wang, Y., Zeng, X., Zhong, W., Li, L., Mi, F., Shang, L., Jiang, X., Liu, Q., & Wang, W. (2024). FollowBench: A multi-level fine-grained constraints following benchmark for large language models. In *Proceedings of the 62nd Annual Meeting of the Association for Computational Linguistics (Volume 1: Long Papers)* (pp. 4667–4688). Association for Computational Linguistics. https://doi.org/10.18653/v1/2024.acl-long.257

Kleppmann, M. (2016, February 8). *How to do distributed locking*. Martin Kleppmann's Blog. https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html

Kleppmann, M. (2017). *Designing data-intensive applications: The big ideas behind reliable, scalable, and maintainable systems*. O'Reilly Media.

Liu, N. F., Lin, K., Hewitt, J., Paranjape, A., Bevilacqua, M., Petroni, F., & Liang, P. (2024a). Lost in the middle: How language models use long contexts. *Transactions of the Association for Computational Linguistics*, *12*, 157–173. https://doi.org/10.1162/tacl_a_00638

Liu, Z. L., Pandit, S., Ye, X., Choi, E., & Durrett, G. (2024b). *CodeUpdateArena: Benchmarking knowledge editing on API updates*. arXiv. https://arxiv.org/abs/2407.06249

MITRE Corporation. (n.d.). *CWE-78: Improper neutralization of special elements used in an OS command ('OS Command Injection')*. Common Weakness Enumeration. https://cwe.mitre.org/data/definitions/78.html

Nygard, M. T. (2018). *Release it!: Design and deploy production-ready software* (2nd ed.). The Pragmatic Bookshelf.

OpenJS Foundation. (n.d.). *Child process (`node:child_process`)*. Node.js Documentation. https://nodejs.org/api/child_process.html

Python Software Foundation. (n.d.). *subprocess — Subprocess management*. Python 3 Documentation. https://docs.python.org/3/library/subprocess.html

Richardson, C. (2018). *Microservices patterns: With examples in Java*. Manning Publications.

Spracklen, J., Wijewickrama, R., Sakib, A. H. M. N., Maiti, A., Viswanath, B., & Jadliwala, M. (2025). We have a package for you! A comprehensive analysis of package hallucinations by code generating LLMs. In *Proceedings of the 34th USENIX Security Symposium (USENIX Security 25)* (pp. 3687–3706). USENIX Association. https://www.usenix.org/conference/usenixsecurity25/presentation/spracklen

Vero, M., Mündler, N., Chibotaru, V., Raychev, V., Baader, M., Jovanović, N., He, J., & Vechev, M. (2025). *BaxBench: Can LLMs generate correct and secure backends?* arXiv. https://arxiv.org/abs/2502.11844

Wen, B., Ke, P., Gu, X., Wu, L., Huang, H., Zhou, J., Li, W., Hu, B., Gao, W., Xu, J., Liu, Y., Tang, J., Wang, H., & Huang, M. (2024). Benchmarking complex instruction-following with multiple constraints composition. In *Advances in Neural Information Processing Systems 37 (NeurIPS 2024), Datasets and Benchmarks Track* (pp. 137610–137645). https://arxiv.org/abs/2407.03978

Wu, T., Chen, R., Du, W., Ma, S., Qi, G., Xing, Z., Khadivi, S., Periyathambi, R., & Haffari, G. (2026). *Environment-aware code generation: How far are we?* arXiv. https://arxiv.org/abs/2601.12262

Zhang, B., Lazuka, K., & Murag, M. (2025, October 16). *Equipping agents for the real world with Agent Skills*. Anthropic. https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills

Zheng, L., Chiang, W.-L., Sheng, Y., Zhuang, S., Wu, Z., Zhuang, Y., Lin, Z., Li, Z., Li, D., Xing, E. P., Zhang, H., Gonzalez, J. E., & Stoica, I. (2023). Judging LLM-as-a-judge with MT-Bench and Chatbot Arena. In *Advances in Neural Information Processing Systems 36 (NeurIPS 2023), Datasets and Benchmarks Track* (pp. 46595–46623). https://arxiv.org/abs/2306.05685

Zhou, J., Lu, T., Mishra, S., Brahma, S., Basu, S., Luan, Y., Zhou, D., & Hou, L. (2023). *Instruction-following evaluation for large language models*. arXiv. https://arxiv.org/abs/2311.07911
