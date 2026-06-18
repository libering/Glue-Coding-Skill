# 🔗 Glue Coding Skill v2.0

> **"Almost entirely reuse mature open-source components, and combine them into a complete system with a minimal amount of glue code."**
> **"尽可能复用成熟的开源组件，通过极少量的胶水代码将它们组合成完整的系统。"**

A skill for AI agents to act as **systems integrators**, emphasizing "connecting" over "creating" when building software. It fully supports Cursor's modern `.mdc` format, `.clinerules`, and `.windsurfrules`.

---

## 🆕 What's New in v2.0

- 🛡️ **Supply Chain Security Gate**: Prevents dependency poisoning, typosquatting, and transitive vulnerability exposure via lock files, vulnerability scanning, and community reputation checks.
- 📊 **Community Reputation Metrics**: AI must verify maintenance activity, security track record, community adoption, and organizational backing before recommending any library.
- 🔍 **AI Transparency Rule**: AI must show the library's license type, core API signatures, and key code snippets to the user before integration — no more black-box dependencies.
- 📐 **Build vs. Buy Boundary**: Explicit rules preventing unnecessary dependency adoption for trivial functionality (< 50 lines of stdlib-equivalent logic).
- ⚖️ **AGPL/GPL Legal Limitation Warning**: Updated license compliance section with FSF legal dispute context — process/network isolation is NOT a guaranteed legal shield.
- 🤝 **Ponytail Companion Recommendation**: [Ponytail](https://github.com/DietrichGebert/ponytail) is recommended as a companion skill to keep the glue layer minimal and avoid over-engineering.

---

## ⚡ Quick Install

The installation script automatically detects if you are in a project directory. 
**If run in a project root**, it will install the skill locally (`.cursor/rules/glue-coding.mdc`, `.clinerules`, `.windsurfrules`). 
**If run elsewhere**, it falls back to global installation.

### Linux / macOS (Bash)
```bash
curl -sSL https://raw.githubusercontent.com/libering/glue-coding-skill/main/install.sh | bash
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/libering/glue-coding-skill/main/install.ps1 | iex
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
- ✅ **License Compliance**: Enforce Permissive-only licenses (MIT, Apache 2.0, BSD) with legal-aware copyleft isolation guidance.

### 🤝 Recommended Companion Skill

**[Ponytail](https://github.com/DietrichGebert/ponytail)** — After Glue Coding selects the right external libraries, Ponytail ensures the glue code itself stays minimal and avoids over-engineering. Together they form a dual-filter pipeline:

```
User Intent → [Glue Coding: find the right wheels] → [Ponytail: keep the pipes thin] → Production-safe Code
```

---

## 📖 Usage

### Project-Level Installation (Recommended)
By running the install script in your project root, the AI will automatically load the rules when editing integration-related files (via Glob matching). 
No manual activation is required for:
- Cursor (`.cursor/rules/*.mdc`)
- Cline / Roo Code (`.clinerules`)
- Windsurf (`.windsurfrules`)

### Global Installation
If you installed the skill globally, activate it in your AI tool by:
1. **Mentioning keywords**: "use glue coding approach", "apply glue coding pattern"
2. **Linking the skill file**: `@glue-coding` or `@skill.md`
3. **Direct reference**: "follow the glue coding skill guidelines"

---

## 📂 File Structure

```
glue-coding-skill/
├── skill.md                           # Core skill instructions (v2.0)
├── references/
│   ├── security-patterns.md           # Security: signatures, idempotency, PII, license, supply chain
│   ├── integration-patterns.md        # Resilience: retry, adapter, rate-limit, circuit breaker
│   └── dependency-evaluation.md       # NEW: Reputation scorecard, Build vs. Buy matrix, transparency checklist
├── install.sh                         # Bash installer
├── install.ps1                        # PowerShell installer
└── README.md                          # This file
```

---

## 📜 License

MIT
