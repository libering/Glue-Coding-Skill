# Glue Coding P0 Canonical Package Repair Implementation Plan

> **For agentic workers:** Execute leaf tasks in the dependency waves below. Keep all changes uncommitted.

**Goal:** Repair the repository around one nested `glue-coding` canonical package, safe fail-fast installers, isolated validation, and evidence-aligned documentation.

**Architecture:** `glue-coding/SKILL.md` and its three colocated runtime references form the only installable source package. PowerShell and Bash installers derive nested global packages and project legacy adapters from that source, while validation stays under `test/` and runs only against isolated temporary roots.

**Tech Stack:** Markdown, YAML frontmatter, PowerShell, Bash, Git worktree inspection.

## Global Constraints

- Preserve the current working-tree version of the v2.4 skill body; only repair frontmatter and required runtime reference paths.
- Do not modify `glue-coding-skill-workspace/scripts/evolve.py`, user-level installed skills, or unrelated working-tree files.
- Do not run discovery, cross-model evaluation, or behavior evaluation.
- Do not create a compatibility copy of root `skill.md`.
- Do not create a Git commit.
- Keep every script below 500 lines and every function below 50 lines; split helpers by responsibility if needed.
- Use fail-fast error handling. Do not catch and discard required-operation failures.
- Property-based testing is not included because this repair validates filesystem layout, installer wiring, and external shell behavior through deterministic structural and smoke checks.

## Tasks

- [x] 1. Establish the RED structural validation baseline
  - [x] 1.1 Create and run the canonical package validator against the pre-migration tree
    - **Component:** `test/validate-canonical-package.ps1`
    - Create a focused PowerShell validator that reports all structural failures and exits non-zero when any check fails.
    - Check canonical file presence and non-blank content, exact YAML delimiters, `name: glue-coding`, parent-directory/name agreement, a `Use when` description, metadata version `2.4`, three non-empty runtime references, package-local `references/...` link resolution, and absence of root `skill.md`.
    - Resolve all repository paths from the validator location. Do not read or write user-level skill directories.
    - Run `pwsh -NoProfile -File .\test\validate-canonical-package.ps1` before migration.
    - Record the expected RED result: non-zero exit with a failure identifying missing `glue-coding/SKILL.md`. Do not weaken the validator to accommodate the old layout.
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7, 8.1, 8.4_

- [x] 2. Migrate the canonical package from current working-tree content
  - [x] 2.1 Relocate the runtime skill into the canonical package
    - **Component:** `glue-coding/SKILL.md` and its relocated source `skill.md`
    - Move the current working-tree content of `skill.md` to `glue-coding/SKILL.md`; do not reconstruct the body from `HEAD` or another installed copy.
    - Replace only the malformed metadata with the approved `name`, `description`, and version `2.4` frontmatter.
    - Rewrite only runtime reference paths required by the nested package location.
    - Remove root `skill.md` as part of the relocation and create no compatibility copy.
    - _Requirements: 1.1, 1.2, 1.3, 1.6, 1.7, 1.8, 10.3, 10.5_

  - [x] 2.2 Relocate the dependency evaluation runtime reference
    - **Component:** `glue-coding/references/dependency-evaluation.md`
    - Move the current working-tree file from `references/dependency-evaluation.md` without changing its behavior or prose.
    - Leave `references/skill-iteration-rubric.md` in the repository governance directory.
    - _Requirements: 1.4, 1.5, 10.3, 10.5_

  - [x] 2.3 Relocate the integration patterns runtime reference
    - **Component:** `glue-coding/references/integration-patterns.md`
    - Move the current working-tree file from `references/integration-patterns.md` without changing its behavior or prose.
    - Leave `references/skill-iteration-rubric.md` in the repository governance directory.
    - _Requirements: 1.4, 1.5, 10.3, 10.5_

  - [x] 2.4 Relocate the security patterns runtime reference
    - **Component:** `glue-coding/references/security-patterns.md`
    - Move the current working-tree file from `references/security-patterns.md` without changing its behavior or prose.
    - Leave `references/skill-iteration-rubric.md` in the repository governance directory.
    - _Requirements: 1.4, 1.5, 10.3, 10.5_

- [ ] 3. Repair installers and isolated smoke validation
  - [x] 3.1 Repair the PowerShell installer
    - **Component:** `install.ps1`
    - Replace the flat `skill.md` source contract with the four approved Required_Asset paths under `glue-coding/`.
    - Prefer non-empty local assets, require successful remote responses for fallback retrieval, and identify any missing, blank, or failed asset before returning non-zero.
    - Install complete global packages under `<skills-directory>/glue-coding/`; stop creating flat skill files or root-level shared references.
    - Generate Cursor output atomically with Cursor-only frontmatter. Generate Cline/Roo and Windsurf bodies without Agent Skills YAML.
    - Implement exact managed-block append/replace behavior for `.clinerules` and `.windsurfrules`; reject multiple, incomplete, or reversed markers before replacement.
    - Install project references under `.glue-coding/references/` and rewrite adapter links to that path.
    - Use validated temporary sibling files for destination replacement and propagate every required-operation failure.
    - Keep project-root detection compatible with existing Cursor, Cline/Roo, and Windsurf behavior.
    - _Requirements: 2.1-2.6, 3.1-3.5, 4.1-4.11, 5.1, 5.2, 5.3, 5.5_

  - [x] 3.2 Repair the Bash installer
    - **Component:** `install.sh`
    - Implement the same Required_Asset, nested global package, project adapter, managed-block, project reference, atomic replacement, and fail-fast contracts as `install.ps1`.
    - Use `curl` options that fail on non-success HTTP responses and reject blank downloads before destination replacement.
    - Replace zero-valued standalone post-increments with arithmetic safe under `set -e`.
    - Preserve existing project-root detection behavior and produce the same destination layout as the PowerShell installer.
    - _Requirements: 2.1-2.6, 3.1-3.5, 4.1-4.11, 5.1-5.5_

  - [-] 3.3 Create the isolated installer smoke validator
    - **Component:** `test/installer-smoke.ps1`
    - Create isolated fixtures only beneath `test/.tmp/`, with a `finally` cleanup path for success and failure.
    - Invoke the repository-local `install.ps1` from an isolated project root with no network dependency and with sentinel content in `.clinerules` and `.windsurfrules`.
    - Run each available installer twice and verify non-empty Cursor, Cline/Roo, and Windsurf outputs; preserved sentinels; exactly one managed block; complete non-empty references; and `.glue-coding/references/` adapter links.
    - Exercise missing/blank Required_Asset and malformed-marker fixtures using copied installer fixtures beneath `test/.tmp/`; require non-zero exits and byte-preserved prior destinations.
    - Isolate `HOME`, `USERPROFILE`, and `APPDATA` beneath the temporary fixture and verify that no path outside the fixture changed.
    - Require the PowerShell scenario on Windows. Detect a local Bash executable, run the Bash scenario when available, and otherwise report `SKIPPED` without reporting `PASSED`.
    - Report PowerShell and Bash outcomes separately.
    - _Requirements: 7.1-7.13, 8.1-8.4, 10.2_

- [ ] 4. Align repository documentation before final validation
  - [-] 4.1 Update canonical package and installer guidance
    - **Component:** `README.md`
    - Identify `glue-coding/SKILL.md` as the canonical source and show the nested package tree.
    - Distinguish runtime references under `glue-coding/references/` from repository governance at `references/skill-iteration-rubric.md`.
    - Document nested global destinations and Cursor, Cline/Roo, and Windsurf project destinations, including `.glue-coding/references/`.
    - Remove raw root `skill.md` activation guidance and state that the old path was removed.
    - Limit claims to structural and isolated local installer validation; make no discovery or behavior-validation claim.
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5_

  - [-] 4.2 Record the migration scope and pending validation gate
    - **Component:** `handoverbook.md`
    - Record the canonical package migration, exact planned validation commands, and the preserved v2.4 body boundary.
    - State that discovery and behavior evaluations remain unexecuted.
    - Mark canonical GREEN, PowerShell smoke, and optional Bash smoke results as pending until Tasks 5.1 and 5.2 produce evidence.
    - Set no gate stronger than the currently recorded evidence.
    - _Requirements: 9.6, 9.8, 9.9, 10.5, 10.6_

- [ ] 5. Run final non-destructive validation and reconcile evidence
  - [~] 5.1 Run the canonical validator for the GREEN result
    - **Component:** Canonical package structural validation
    - Run `pwsh -NoProfile -File .\test\validate-canonical-package.ps1` from the repository root.
    - Require exit code `0` and zero reported failures before continuing.
    - If the command fails, repair only the component named by the failure and rerun this task.
    - _Requirements: 6.8, 8.2, 8.3, 8.4_

  - [~] 5.2 Run isolated installer smoke validation
    - **Component:** Installer smoke validation
    - Run `pwsh -NoProfile -File .\test\installer-smoke.ps1` from the repository root.
    - Require the PowerShell scenario to pass, require the Bash scenario to pass when Bash is available, and accept only an explicit `SKIPPED` result when Bash is unavailable.
    - Require cleanup of `test/.tmp/` outputs and no modification outside the isolated fixture.
    - If the command fails, repair only the named installer or smoke-validator component and rerun the affected validation.
    - _Requirements: 7.4-7.13, 8.2, 8.3, 8.4_

  - [~] 5.3 Replace pending handover results with observed evidence
    - **Component:** `handoverbook.md`
    - Record the exact commands from Tasks 5.1 and 5.2 with their observed exit codes and PowerShell/Bash scenario results.
    - Preserve `SKIPPED` as a distinct Bash status when Bash was unavailable.
    - State that the evidence covers canonical structure and isolated local installer behavior only.
    - Keep discovery and behavior evaluation marked unexecuted, then set the gate no higher than the recorded evidence supports.
    - _Requirements: 9.7, 9.8, 9.9, 10.6_

  - [~] 5.4 Verify protected scope and uncommitted delivery
    - **Component:** Repository scope audit
    - Run `git status --short` and `git diff --name-status` without staging files.
    - Confirm `glue-coding-skill-workspace/scripts/evolve.py`, every User_Level_Skill, and unrelated working-tree files were not changed by this repair.
    - Confirm the diff contains no v2.4 behavior rewrite beyond frontmatter and required reference-path changes.
    - Confirm no commit was created and leave all repair changes uncommitted.
    - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5, 10.6_

## Notes

- Tasks 1.1, 5.1, and 5.2 are required validation gates, not optional test tasks.
- The RED result must precede package migration. GREEN and smoke validation must follow implementation and documentation changes.
- Each leaf task owns one file or one validation/audit component. Tasks that revisit `handoverbook.md` are separated into different dependency waves.
- Do not stage or commit any file during this plan.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1"] },
    { "id": 1, "tasks": ["2.1", "2.2", "2.3", "2.4"] },
    { "id": 2, "tasks": ["3.1", "3.2"] },
    { "id": 3, "tasks": ["3.3", "4.1", "4.2"] },
    { "id": 4, "tasks": ["5.1"] },
    { "id": 5, "tasks": ["5.2"] },
    { "id": 6, "tasks": ["5.3"] },
    { "id": 7, "tasks": ["5.4"] }
  ]
}
```
