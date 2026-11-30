# Glue Coding P0 Canonical Package Repair Design

**Status:** Approved design, pending written-spec review  
**Date:** 2026-08-01  
**Scope:** Repository package, installers, README, handoverbook, and isolated validation assets

## Goal

Create one Agent Skills-compatible `glue-coding` package and make every installer output derive from it. Preserve the existing v2.4 skill body while repairing package identity, paths, installer safety, and structural verification.

## Non-goals

- Do not rewrite the v2.4 governance rules or conditional resilience behavior.
- Do not modify `glue-coding-skill-workspace/scripts/evolve.py`.
- Do not update Kiro, Antigravity, skills-manager, or other user-level installed copies.
- Do not perform cross-model discovery or behavior evaluation.
- Do not create a Git commit.

## Current State

The repository keeps the runtime skill in root `skill.md`. Its malformed frontmatter lacks an opening delimiter and required `name`. Runtime references share a root directory with the repository-only iteration rubric. Installers treat `skill.md` as their source, write flat global files, and overwrite shared project rule files. The worktree also contains pre-existing uncommitted changes that this repair must preserve.

## Chosen Architecture

### Canonical package

```text
glue-coding-skill/
├── glue-coding/
│   ├── SKILL.md
│   └── references/
│       ├── dependency-evaluation.md
│       ├── integration-patterns.md
│       └── security-patterns.md
├── references/
│   └── skill-iteration-rubric.md
├── test/
│   ├── validate-canonical-package.ps1
│   └── installer-smoke.ps1
├── install.ps1
├── install.sh
├── README.md
└── handoverbook.md
```

`glue-coding/SKILL.md` is the only manually maintained runtime skill. The three runtime references move beside it. `references/skill-iteration-rubric.md` remains repository governance material and must not be installed with the skill.

The old root `skill.md` is removed after its current body is relocated. A compatibility copy is prohibited because it would recreate source drift.

### Canonical frontmatter

```yaml
---
name: glue-coding
description: Use when integrating or bridging external APIs, services, queues, databases, or evaluating third-party dependencies for reuse
metadata:
  version: "2.4"
---
```

Only the malformed metadata block changes. The existing v2.4 Markdown body remains unchanged except for reference paths needed by the new package location.

## Installer Design

### Source resolution

Both installers resolve these required assets from either the local script directory or the configured raw repository URL:

```text
glue-coding/SKILL.md
glue-coding/references/dependency-evaluation.md
glue-coding/references/integration-patterns.md
glue-coding/references/security-patterns.md
```

Local assets take precedence. Remote fetches must fail on non-success HTTP responses. Missing or blank required assets abort installation with a non-zero exit status.

### Global Agent Skills destinations

For every supported global skills directory, installers copy the complete package to:

```text
<skills-directory>/glue-coding/SKILL.md
<skills-directory>/glue-coding/references/*.md
```

They no longer create `<skills-directory>/glue-coding.md` or place references directly in the shared skills directory.

### Project legacy adapters

Project-root detection continues to support the existing Cursor, Cline/Roo, and Windsurf outputs.

| Runtime | Generated output | Safety rule |
|---|---|---|
| Cursor | `.cursor/rules/glue-coding.mdc` | Dedicated file may be replaced atomically |
| Cline/Roo | Managed block in `.clinerules` | Preserve all content outside the managed block |
| Windsurf | Managed block in `.windsurfrules` | Preserve all content outside the managed block |

Legacy adapters are generated from the canonical `SKILL.md`; they are never maintained by hand. Cursor receives runtime-specific `globs` and `alwaysApply` frontmatter. Cline/Roo and Windsurf receive the skill body without Agent Skills YAML.

Managed blocks use stable markers:

```text
# >>> glue-coding managed >>>
<generated body>
# <<< glue-coding managed <<<
```

If a rule file has no managed block, the installer appends one. If it has one valid block, the installer replaces only that block. Multiple, incomplete, or reversed markers are treated as an error rather than silently rewriting the file.

Project legacy resources are installed under `.glue-coding/references/`. Generated adapter references are rewritten to that project-relative location. This avoids mixing runtime assets with a project's own `references/` directory.

### Idempotency and failure handling

- Installer writes use a temporary sibling file followed by replacement where the shell supports it.
- Re-running an installer produces one managed block, not duplicates.
- A failed required copy or download leaves the previous managed rule file intact.
- Bash uses arithmetic that remains successful under `set -e`; it must not use a zero-valued post-increment as a standalone command.
- Error messages identify the missing asset or malformed managed block.
- No installer catches and discards a required-operation failure.

## Documentation Changes

README updates must:

- identify `glue-coding/SKILL.md` as the canonical source;
- show the canonical directory tree;
- document global package and project legacy destinations;
- state that the old raw `skill.md` path is removed;
- distinguish repository governance files from installed skill references;
- avoid claiming discovery or behavior validation.

Handoverbook updates must record:

- the canonical package migration;
- exact validation commands and observed results;
- the preserved v2.4 body scope;
- the fact that discovery and behavior evals remain unexecuted;
- a gate no stronger than the available evidence supports.

## Validation Design

All validation assets live under `test/`. Temporary outputs are created beneath `test/.tmp/` and removed in `finally` blocks.

### Canonical validator

`test/validate-canonical-package.ps1` validates:

1. `glue-coding/SKILL.md` exists and is non-empty.
2. YAML starts and ends with exact `---` delimiters.
3. `name` equals `glue-coding` and matches the parent directory.
4. `description` is present and begins with `Use when`.
5. metadata version equals `2.4`.
6. All three runtime references exist and are non-empty.
7. Every local `references/...` link in `SKILL.md` resolves inside the package.
8. Root `skill.md` no longer exists.

### Installer smoke validation

`test/installer-smoke.ps1` creates an isolated project root containing sentinel content in `.clinerules` and `.windsurfrules`, then invokes the local installers without network access.

It verifies:

- generated Cursor, Cline/Roo, and Windsurf outputs are non-empty;
- sentinels survive installation;
- exactly one managed block exists after two runs;
- installed references are complete and non-empty;
- generated reference paths point to `.glue-coding/references/`;
- no user-level skill directory is modified;
- temporary output is removed after completion.

The PowerShell path is mandatory on Windows. The Bash path runs when a local Bash executable is available; absence is reported as `SKIPPED`, not `PASSED`.

### RED-GREEN sequence

1. Run the canonical validator before migration and record the expected failure for missing `glue-coding/SKILL.md`.
2. Apply the package migration and installer changes.
3. Run the canonical validator and require zero failures.
4. Run the installer smoke validation and require the PowerShell checks to pass.
5. Run the Bash smoke path when available and report its separate result.

These checks prove package structure and local installer behavior only. They do not prove runtime discovery or skill behavior quality.

## EARS Requirements

### Ubiquitous

- The repository shall maintain `glue-coding/SKILL.md` as the only runtime skill source.
- The canonical package shall contain `name`, `description`, and version metadata in valid YAML frontmatter.
- The canonical package shall keep each runtime reference within `glue-coding/references/`.
- The repair shall preserve the existing v2.4 skill body except for required reference-path changes.

### Event-driven

- When an installer targets a global skills directory, the installer shall copy the complete package into `<skills-directory>/glue-coding/`.
- When an installer targets an existing Cline/Roo or Windsurf rule file, the installer shall preserve content outside the Glue Coding managed block.
- When an installer is run repeatedly, the installer shall update the existing managed block without adding a duplicate.

### State-driven

- While validation runs, the validation scripts shall confine generated output to `test/.tmp/` and shall not modify user-level skill directories.
- While required package assets are unavailable, the installer shall retain the previous destination content.

### Unwanted behavior

- If a required package asset is missing, empty, or cannot be fetched, then the installer shall terminate with a non-zero status and identify that asset.
- If managed-block markers are malformed or duplicated, then the installer shall terminate without replacing the existing rule file.
- If Bash is unavailable on Windows, then the smoke validator shall report the Bash scenario as skipped rather than passed.

### Optional feature

- Where a target runtime uses Cursor rule metadata, the adapter generator shall add Cursor-specific frontmatter without adding those fields to canonical Agent Skills frontmatter.
- Where a supported global skills directory exists, the installer shall use the canonical nested package layout.

## File Operations

| Path | Operation | Responsibility |
|---|---|---|
| `skill.md` | Relocate/remove | Eliminate malformed legacy source |
| `glue-coding/SKILL.md` | Create by relocation | Canonical skill instructions |
| `glue-coding/references/*.md` | Relocate three files | Runtime reference material |
| `install.ps1` | Modify | Canonical package install and safe legacy adapter generation |
| `install.sh` | Modify | Same contract for Bash |
| `README.md` | Modify | Package layout and migration guidance |
| `handoverbook.md` | Modify | Evidence and gate status |
| `test/validate-canonical-package.ps1` | Create | Static package conformance |
| `test/installer-smoke.ps1` | Create | Isolated installer behavior validation |

## Risks and Controls

| Risk | Control |
|---|---|
| Existing uncommitted edits are lost | Relocate current working-tree content; never restore files from HEAD |
| Legacy consumers use raw `skill.md` | Document the breaking path and canonical replacement |
| Rule files are overwritten | Managed-block replacement with malformed-marker rejection |
| Remote partial install | Validate non-empty assets before destination replacement |
| Installer implementations drift | Apply the same output contract and shared test assertions to both scripts |
| Structural tests are mistaken for behavior evidence | Handover explicitly keeps discovery/behavior status unverified |

## Acceptance Criteria

- The canonical validator records a pre-migration RED failure and a post-migration GREEN pass.
- The package contains one `SKILL.md` source with valid frontmatter and resolvable references.
- Root `skill.md` is absent.
- Global installer destinations use `<skills-directory>/glue-coding/`.
- Project rule files retain sentinel content and contain exactly one managed block after repeated installation.
- Required-asset and malformed-marker failures return non-zero without destroying prior content.
- README and handoverbook describe the actual package and evidence without claiming behavior validation.
- No user-level installed skill, `evolve.py`, or unrelated working-tree file is modified.
