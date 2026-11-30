# Requirements Document: Glue Coding P0 Canonical Package Repair

## Introduction

This specification derives the required behavior from the approved Glue Coding P0 Canonical Package Repair design. The repair establishes one nested Agent Skills-compatible canonical package, makes both installers derive their outputs from that package, adds isolated and non-destructive validation, and updates repository documentation without changing the v2.4 governance behavior.

## Glossary

- **Repository_Repair**: The complete set of repository changes covered by this specification.
- **Canonical_Package**: The nested runtime package rooted at `glue-coding/`.
- **Canonical_Skill**: The sole runtime instruction source at `glue-coding/SKILL.md`.
- **Runtime_Reference**: One of `dependency-evaluation.md`, `integration-patterns.md`, or `security-patterns.md` installed with the Canonical_Skill.
- **Governance_Reference**: The repository-only file `references/skill-iteration-rubric.md`.
- **PowerShell_Installer**: The repository installer at `install.ps1`.
- **Bash_Installer**: The repository installer at `install.sh`.
- **Installer**: The PowerShell_Installer or Bash_Installer.
- **Required_Asset**: The Canonical_Skill or any Runtime_Reference.
- **Global_Skills_Directory**: A supported user-level Agent Skills destination detected by an Installer.
- **Legacy_Adapter**: A generated Cursor, Cline/Roo, or Windsurf project rule derived from the Canonical_Skill.
- **Managed_Block**: Generated content delimited by `# >>> glue-coding managed >>>` and `# <<< glue-coding managed <<<`.
- **Project_Root**: The isolated or real project directory targeted for Legacy_Adapter installation.
- **Canonical_Validator**: The PowerShell validation script at `test/validate-canonical-package.ps1`.
- **Installer_Smoke_Validator**: The PowerShell validation script at `test/installer-smoke.ps1`.
- **Validation_Script**: The Canonical_Validator or Installer_Smoke_Validator.
- **Validation_Temporary_Root**: The repository directory `test/.tmp/` used for generated validation artifacts.
- **Raw_Repository_URL**: The configured remote base URL used to retrieve Required_Assets when local assets are unavailable.
- **README**: The repository usage document at `README.md`.
- **handoverbook**: The repository evidence and status record at `handoverbook.md`.
- **RED_Result**: The expected pre-migration Canonical_Validator failure caused by the missing Canonical_Skill.
- **GREEN_Result**: A validation execution that terminates with zero failures.
- **User_Level_Skill**: Any installed skill outside this repository.
- **v2.4_Body**: The existing Markdown instruction body and its governance behavior from root `skill.md`, excluding malformed frontmatter and required reference-path changes.

## Requirements

### Requirement 1: Establish the Canonical Package

**User Story:** As a skill maintainer, I want one nested canonical runtime package, so that every generated output derives from one source.

#### Acceptance Criteria

1. THE Repository_Repair SHALL maintain `glue-coding/SKILL.md` as the sole manually maintained runtime skill source.
2. THE Canonical_Skill SHALL contain YAML frontmatter delimited by exact `---` lines.
3. THE Canonical_Skill SHALL define `name` as `glue-coding`, a non-empty `description` beginning with `Use when`, and metadata version `2.4`.
4. THE Canonical_Package SHALL contain each Runtime_Reference under `glue-coding/references/`.
5. THE Repository_Repair SHALL retain the Governance_Reference at `references/skill-iteration-rubric.md` outside the Canonical_Package.
6. WHEN the root skill source is migrated, THE Repository_Repair SHALL preserve the v2.4_Body except for Runtime_Reference path changes required by the Canonical_Package location.
7. WHEN the Canonical_Package migration completes, THE Repository_Repair SHALL remove root `skill.md` without creating a compatibility copy.
8. THE Canonical_Skill SHALL use local `references/...` links that resolve to files inside the Canonical_Package.

### Requirement 2: Resolve Installer Source Assets

**User Story:** As an installer user, I want installers to resolve a complete canonical package, so that local and remote installation produce the same package structure.

#### Acceptance Criteria

1. THE Installer SHALL treat the Canonical_Skill and all three Runtime_References as Required_Assets.
2. WHERE a non-empty local Required_Asset exists beside the Installer, THE Installer SHALL select the local Required_Asset before attempting remote retrieval.
3. WHEN a local Required_Asset is unavailable, THE Installer SHALL request the Required_Asset from the Raw_Repository_URL.
4. IF a remote Required_Asset request returns a non-success HTTP response, THEN THE Installer SHALL terminate with a non-zero exit status and identify the Required_Asset.
5. IF a Required_Asset is missing or blank, THEN THE Installer SHALL terminate with a non-zero exit status and identify the Required_Asset.
6. WHILE any Required_Asset remains unavailable, THE Installer SHALL retain the previous destination content unchanged.

### Requirement 3: Install Global Nested Packages

**User Story:** As an Agent Skills user, I want global installation to use the nested package convention, so that runtime discovery receives a complete skill package.

#### Acceptance Criteria

1. WHERE a supported Global_Skills_Directory exists, THE Installer SHALL copy the complete Canonical_Package to `<skills-directory>/glue-coding/`.
2. WHEN global installation completes, THE Installer SHALL place the Canonical_Skill at `<skills-directory>/glue-coding/SKILL.md`.
3. WHEN global installation completes, THE Installer SHALL place all Runtime_References at `<skills-directory>/glue-coding/references/`.
4. THE Installer SHALL leave the deprecated flat destination `<skills-directory>/glue-coding.md` absent.
5. THE Installer SHALL leave Runtime_References absent from the shared root of each Global_Skills_Directory.

### Requirement 4: Generate Project Legacy Adapters Safely

**User Story:** As a project maintainer, I want generated legacy adapters to preserve project-owned rules, so that installation does not overwrite unrelated content.

#### Acceptance Criteria

1. WHEN the Installer generates a Legacy_Adapter, THE Installer SHALL derive the Legacy_Adapter from the Canonical_Skill rather than a separately maintained source.
2. WHERE the Project_Root supports Cursor, THE Installer SHALL atomically replace `.cursor/rules/glue-coding.mdc` with a non-empty Legacy_Adapter containing Cursor-specific `globs` and `alwaysApply` frontmatter.
3. WHERE the Project_Root supports Cline/Roo, THE Installer SHALL place the generated skill body inside one Managed_Block in `.clinerules`.
4. WHERE the Project_Root supports Windsurf, THE Installer SHALL place the generated skill body inside one Managed_Block in `.windsurfrules`.
5. WHEN a target rule file contains no Managed_Block marker, THE Installer SHALL append one complete Managed_Block while preserving the existing content.
6. WHEN a target rule file contains one complete Managed_Block, THE Installer SHALL replace only that Managed_Block while preserving all content outside the Managed_Block.
7. WHEN the Installer runs repeatedly against the same Project_Root, THE Installer SHALL produce exactly one complete Managed_Block in each managed rule file.
8. IF a target rule file contains multiple, incomplete, or reversed Managed_Block markers, THEN THE Installer SHALL terminate with a non-zero exit status without replacing that rule file.
9. WHEN the Installer writes project Runtime_References, THE Installer SHALL place all Runtime_References under `.glue-coding/references/`.
10. WHEN the Installer generates a Legacy_Adapter, THE Installer SHALL rewrite Runtime_Reference paths to `.glue-coding/references/`.
11. THE Legacy_Adapter SHALL exclude Agent Skills YAML frontmatter except for the Cursor-specific frontmatter required by Criterion 4.2.

### Requirement 5: Preserve Installer Failure Atomicity

**User Story:** As an installer user, I want required operations to fail fast and preserve existing files, so that partial failures do not corrupt project rules or installed packages.

#### Acceptance Criteria

1. WHEN the Installer replaces a destination file, THE Installer SHALL write a validated temporary sibling file before replacing the destination.
2. IF a required copy, download, validation, or replacement operation fails, THEN THE Installer SHALL return a non-zero exit status without discarding the failure.
3. IF Legacy_Adapter generation fails before destination replacement, THEN THE Installer SHALL retain the previous destination file unchanged.
4. WHILE the Bash_Installer runs with `set -e`, THE Bash_Installer SHALL use arithmetic expressions whose successful path returns a zero exit status.
5. WHEN an Installer reports a Required_Asset or Managed_Block failure, THE Installer SHALL name the failed asset or malformed target file in the error message.

### Requirement 6: Validate the Canonical Package

**User Story:** As a maintainer, I want a deterministic package validator, so that the repository can prove structural conformance before installation tests.

#### Acceptance Criteria

1. IF `glue-coding/SKILL.md` is missing or blank, THEN THE Canonical_Validator SHALL report a failure.
2. THE Canonical_Validator SHALL verify the exact YAML delimiters and required frontmatter values defined by Requirement 1.3.
3. THE Canonical_Validator SHALL verify that the Canonical_Skill name matches the parent directory name.
4. IF any Runtime_Reference is missing or blank, THEN THE Canonical_Validator SHALL report a failure.
5. IF any local `references/...` link in the Canonical_Skill does not resolve inside the Canonical_Package, THEN THE Canonical_Validator SHALL report a failure.
6. WHILE root `skill.md` exists, THE Canonical_Validator SHALL report a failure.
7. WHEN the Canonical_Validator runs before package migration, THE Canonical_Validator SHALL produce the RED_Result for the missing Canonical_Skill.
8. WHEN all canonical package criteria hold, THE Canonical_Validator SHALL produce a GREEN_Result.

### Requirement 7: Validate Installers Without Destructive Side Effects

**User Story:** As a maintainer, I want isolated installer smoke validation, so that installer safety can be checked without modifying user-level installations.

#### Acceptance Criteria

1. WHEN the Installer_Smoke_Validator starts, THE Installer_Smoke_Validator SHALL create an isolated Project_Root beneath the Validation_Temporary_Root.
2. WHILE installer smoke validation runs, THE Installer_Smoke_Validator SHALL invoke local Installers without network access.
3. WHEN the Installer_Smoke_Validator prepares `.clinerules` and `.windsurfrules`, THE Installer_Smoke_Validator SHALL add sentinel content outside the Managed_Block region.
4. WHEN each available Installer has run twice, THE Installer_Smoke_Validator SHALL verify that Cursor, Cline/Roo, and Windsurf outputs are non-empty.
5. WHEN each available Installer has run twice, THE Installer_Smoke_Validator SHALL verify that each managed rule file retains its sentinel and contains exactly one complete Managed_Block.
6. WHEN each available Installer has run twice, THE Installer_Smoke_Validator SHALL verify that all installed Runtime_References are present and non-empty.
7. WHEN each available Installer has run twice, THE Installer_Smoke_Validator SHALL verify that generated Legacy_Adapter paths target `.glue-coding/references/`.
8. WHILE installer smoke validation runs, THE Installer_Smoke_Validator SHALL leave every User_Level_Skill unchanged.
9. WHEN installer smoke validation finishes or fails, THE Installer_Smoke_Validator SHALL remove generated artifacts beneath the Validation_Temporary_Root through cleanup logic.
10. WHERE validation runs on Windows, THE Installer_Smoke_Validator SHALL require the PowerShell_Installer scenario to execute and pass.
11. WHERE a local Bash executable is available, THE Installer_Smoke_Validator SHALL execute the Bash_Installer scenario and report its result separately.
12. IF no local Bash executable is available on Windows, THEN THE Installer_Smoke_Validator SHALL report the Bash_Installer scenario as `SKIPPED` rather than `PASSED`.
13. IF a Required_Asset is unavailable or a Managed_Block is malformed, THEN THE Installer_Smoke_Validator SHALL verify a non-zero Installer exit status and unchanged prior destination content.

### Requirement 8: Confine Validation Artifacts

**User Story:** As a repository contributor, I want validation artifacts isolated and cleaned up, so that validation does not pollute the worktree or user environment.

#### Acceptance Criteria

1. THE Repository_Repair SHALL place every Validation_Script under `test/`.
2. WHILE a Validation_Script runs, THE Validation_Script SHALL confine generated output to the Validation_Temporary_Root.
3. WHEN a Validation_Script terminates, THE Validation_Script SHALL execute cleanup logic for generated temporary output.
4. WHILE a Validation_Script runs, THE Validation_Script SHALL leave all User_Level_Skills unchanged.

### Requirement 9: Update Repository Documentation

**User Story:** As a maintainer, I want repository documentation to match the repaired package and available evidence, so that future work starts from accurate paths and validation status.

#### Acceptance Criteria

1. THE README SHALL identify `glue-coding/SKILL.md` as the Canonical_Skill.
2. THE README SHALL show the Canonical_Package directory tree and distinguish Runtime_References from the Governance_Reference.
3. THE README SHALL document the nested global package destination and each supported project Legacy_Adapter destination.
4. THE README SHALL state that the deprecated raw root `skill.md` path has been removed.
5. THE README SHALL limit validation claims to package structure and isolated local installer behavior.
6. THE handoverbook SHALL record the Canonical_Package migration and the preserved v2.4_Body scope.
7. WHEN validation commands have been executed, THE handoverbook SHALL record each exact command and observed result.
8. THE handoverbook SHALL record discovery and behavior evaluation as unexecuted.
9. WHEN the handoverbook states a delivery gate, THE handoverbook SHALL limit the gate to the evidence produced by the Canonical_Validator and Installer_Smoke_Validator.

### Requirement 10: Preserve Excluded State

**User Story:** As the repository owner, I want the repair confined to the approved files, so that unrelated work and installed environments remain intact.

#### Acceptance Criteria

1. THE Repository_Repair SHALL leave `glue-coding-skill-workspace/scripts/evolve.py` unchanged.
2. THE Repository_Repair SHALL leave every User_Level_Skill unchanged.
3. THE Repository_Repair SHALL preserve pre-existing unrelated working-tree changes.
4. THE Repository_Repair SHALL finish with all repair changes uncommitted.
5. THE Repository_Repair SHALL leave the v2.4_Body behavior unchanged.
6. THE Repository_Repair SHALL leave discovery and cross-model behavior evaluation unexecuted.
