# 🔗 Glue Coding Skill v3.1.1

> **"Almost entirely reuse mature open-source components, and combine them into a complete system with a minimal amount of glue code."**
> **"尽可能复用成熟的开源组件，通过极少量的胶水代码将它们组合成完整的系统。"**

A skill for AI agents to act as **systems integrators**, emphasizing "connecting" over "creating" when building software.

> 🙏 **Methodology source**: inspired by the glue-coding → pin-hao-ma (拼好码) methodology of [tradecatlabs/vibe-coding-cn](https://gitlab.com/tradecatlabs/vibe-coding-cn) (MIT).

---

## 🚀 Quick Install

```bash
npx skills add libering/glue-coding-skill
```

One command installs `glue-coding` (SKILL.md + 5 references) into your agent's skills directory — works with Claude Code, Cursor, Codex, Copilot, Windsurf, Cline, OpenCode, and 15+ more agents. Listed on [skills.sh](https://skills.sh/libering/glue-coding-skill).

[![skills.sh](https://skills.sh/b/libering/glue-coding-skill)](https://skills.sh/libering/glue-coding-skill)

> Maintainer note: this repo also carries internal iteration tooling (`review`, `writing-skills`, `find-skills`, `skill-creator`), marked `metadata.internal` — it is **not** installed by the command above. Opt in with `INSTALL_INTERNAL_SKILLS=1 npx skills add libering/glue-coding-skill`.

---

## 📦 Canonical Package

`glue-coding/SKILL.md` is the **only** manually maintained runtime skill source. All installer outputs derive from this canonical package. The deprecated root `skill.md` has been removed — this is a **breaking change** for consumers referencing the old path.

```text
glue-coding/
├── SKILL.md                            # Canonical skill source (v3.1.1)
└── references/
    ├── dependency-evaluation.md        # Reputation scorecard, Build vs. Buy matrix
    ├── integration-patterns.md         # Resilience: retry, adapter, circuit breaker
    ├── security-patterns.md            # Signatures, idempotency, PII, license
    ├── mcp-integration.md              # MCP schemas, error contracts, auth, TS/Py patterns
    └── zh-CN.md                        # NEW in 3.0: Chinese companion summary
```

### Runtime References vs. Governance

| Category | Path | Installed with skill? |
|---|---|---|
| Runtime reference | `glue-coding/references/*.md` | Yes — shipped to all destinations |
| Governance | `references/skill-iteration-rubric.md` | No — repository-only iteration tooling |

---

## ⚡ Installation Destinations

### Global — Nested Package

Installers copy the complete canonical package into each supported Agent Skills directory:

```text
<skills-directory>/glue-coding/
├── SKILL.md
└── references/
    ├── dependency-evaluation.md
    ├── integration-patterns.md
    └── security-patterns.md
```

### Project — Legacy Adapters

When run inside a project root, installers generate runtime-specific adapters:

| Runtime | Destination | Notes |
|---|---|---|
| Cursor | `.cursor/rules/glue-coding.mdc` | Cursor-specific frontmatter (`globs`, `alwaysApply`) |
| Cline / Roo Code | `.clinerules` | Managed block (preserves surrounding content) |
| Windsurf | `.windsurfrules` | Managed block (preserves surrounding content) |
| References | `.glue-coding/references/` | Project-local runtime references |

Managed blocks use stable markers:
```text
# >>> glue-coding managed >>>
...
# <<< glue-coding managed <<<
```

### Quick Install Commands

**Linux / macOS (Bash)**
```bash
curl -sSL https://raw.githubusercontent.com/libering/glue-coding-skill/main/install.sh | bash
```

**Windows (PowerShell)**
```powershell
irm https://raw.githubusercontent.com/libering/glue-coding-skill/main/install.ps1 | iex
```

---

## 🤝 Ponytail Companion

**[Ponytail](https://github.com/DietrichGebert/ponytail)** — After Glue Coding selects the right external libraries, Ponytail ensures the glue code itself stays minimal and avoids over-engineering.

```
User Intent → [Glue Coding: find the right wheels] → [Ponytail: keep the pipes thin] → Production-safe Code
```

---

## 🛠 Features

This skill guides AI agents to:

- ✅ **Stop Reinventing the Wheel**: Reuse mature open-source components instead of writing from scratch.
- ✅ **Resilience**: Wrap API calls with Timeouts, Retries (Exponential Backoff), and Circuit Breakers.
- ✅ **Security**: Validate cross-boundary data with runtime schema validation (`zod`, `pydantic`).
- ✅ **Idempotency**: Enforce idempotency checks for message queue consumers and webhooks.
- ✅ **Immutability**: Never modify upstream third-party code.
- ✅ **Supply Chain Safety**: Evaluate dependency health via Community Reputation Scorecard before adoption.
- ✅ **Transparency**: Show library license, API signatures, and code details to user before integration.
- ✅ **License Compliance**: Enforce Permissive-only licenses (MIT, Apache 2.0, BSD).

---

## 🔄 Iteration Workflow

Every change to `glue-coding/SKILL.md` or `glue-coding/references/*.md` is an *iteration* and must be scored before release.

1. **Pin the fixed point** — pick the last release tag (e.g. `v2.4`) as the comparison base.
2. **Run the `review` skill** at `.lingma/skills/skills/review/SKILL.md` — dispatches Standards + Spec sub-agents.
3. **Fill the rubric** — assign 0–5 to each of the 7 axes (A1–A7) using `references/skill-iteration-rubric.md`.
4. **Determine the gate**: READY (all ≥4, no Red Flag) / NEEDS WORK (any 2–3) / BLOCKED (any ≤1 or Red Flag).
5. **Log the score** — append the scorecard & TDD evidence to `docs/iterations/iteration-log.md` and release notes to `CHANGELOG.md`.
6. **Bump version consistently** — `glue-coding/SKILL.md` frontmatter, `README.md` title, and `CHANGELOG.md` entry must match.

---

## ✅ Validation Status

| Check | Status | Notes |
|---|---|---|
| Canonical package structure | ✅ | `test/validate-canonical-package.ps1` |
| Local installer (PowerShell) | ✅ | `test/installer-smoke.ps1` |
| Discovery (runtime detection) | ❌ | Not executed — requires live Agent Skills runtime |
| Behavior (cross-model quality) | ❌ | Not executed — requires evaluation harness |
| Remote install (network fetch) | ❌ | Not executed — requires network access |

---

## 📂 File Structure

```text
glue-coding-skill/
├── glue-coding/
│   ├── SKILL.md                        # Canonical skill source (v3.1.1)
│   └── references/
│       ├── dependency-evaluation.md
│       ├── integration-patterns.md
│       ├── security-patterns.md
│       ├── mcp-integration.md           # NEW in 3.0
│       └── zh-CN.md                     # NEW in 3.0
├── references/
│   └── skill-iteration-rubric.md       # Governance only (not installed)
├── test/
│   ├── validate-canonical-package.ps1  # Structural conformance validator
│   └── installer-smoke.ps1            # Isolated installer behavior smoke test
├── install.ps1                         # PowerShell installer
├── install.sh                          # Bash installer
├── README.md                           # This file
├── CHANGELOG.md                          # Version release history
├── docs/
│   └── iterations/iteration-log.md       # Evidence and iteration score log
└── .lingma/skills/skills/              # Iteration tool skills
    ├── review/SKILL.md
    ├── writing-skills/
    └── find-skills/
```

---

## 📜 License

MIT
