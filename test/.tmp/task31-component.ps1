param([Parameter(Mandatory = $true)][string]$RepoRoot)

$ErrorActionPreference = "Stop"

function Assert-True {
  param([bool]$Condition, [string]$Message)
  if (-not $Condition) { throw $Message }
}

function Invoke-InDirectory {
  param([string]$Directory, [string]$Installer, [hashtable]$Arguments = @{})
  Push-Location $Directory
  try { & $Installer @Arguments } finally { Pop-Location }
}

function Assert-ScriptStructure {
  param([string]$Installer)
  $errors = $null
  $tokens = $null
  $ast = [Management.Automation.Language.Parser]::ParseFile($Installer, [ref]$tokens, [ref]$errors)
  Assert-True ($errors.Count -eq 0) "PowerShell parser reported: $($errors.Message -join '; ')"
  $lineCount = (Get-Content $Installer).Count
  Assert-True ($lineCount -lt 500) "install.ps1 has $lineCount lines"
  $functions = $ast.FindAll({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] }, $true)
  $oversized = $functions | Where-Object { ($_.Extent.EndLineNumber - $_.Extent.StartLineNumber + 1) -ge 50 }
  Assert-True (-not $oversized) "Functions at or above 50 lines: $($oversized.Name -join ', ')"
}

function Assert-ProjectInstall {
  param([string]$Root, [string]$Installer)
  New-Item -ItemType Directory -Path (Join-Path $Root ".git") -Force | Out-Null
  [IO.File]::WriteAllText((Join-Path $Root ".clinerules"), "cline-top`n")
  [IO.File]::WriteAllText((Join-Path $Root ".windsurfrules"), "windsurf-top`n")
  Invoke-InDirectory $Root $Installer
  [IO.File]::AppendAllText((Join-Path $Root ".clinerules"), "`ncline-tail")
  [IO.File]::AppendAllText((Join-Path $Root ".windsurfrules"), "`nwindsurf-tail")
  Invoke-InDirectory $Root $Installer
}

function Assert-ProjectOutputs {
  param([string]$Root)
  $cursor = [IO.File]::ReadAllText((Join-Path $Root ".cursor/rules/glue-coding.mdc"))
  $cline = [IO.File]::ReadAllText((Join-Path $Root ".clinerules"))
  $windsurf = [IO.File]::ReadAllText((Join-Path $Root ".windsurfrules"))
  Assert-True ($cursor -match '(?m)^globs: "\*\*/\*"\r?$') "Cursor globs frontmatter is incorrect"
  Assert-True ($cursor -match '(?m)^alwaysApply: true\r?$') "Cursor alwaysApply frontmatter is incorrect"
  Assert-True ($cursor -notmatch '(?m)^name: glue-coding\r?$') "Cursor retained Agent Skills YAML"
  foreach ($case in @(@($cline, "cline-top", "cline-tail"), @($windsurf, "windsurf-top", "windsurf-tail"))) {
    Assert-True ($case[0].Contains($case[1]) -and $case[0].Contains($case[2])) "Managed rule sentinel changed"
    Assert-True (([regex]::Matches($case[0], [regex]::Escape("# >>> glue-coding managed >>>"))).Count -eq 1) "Duplicate managed start marker"
    Assert-True (([regex]::Matches($case[0], [regex]::Escape("# <<< glue-coding managed <<<"))).Count -eq 1) "Duplicate managed end marker"
    Assert-True ($case[0] -match '\.glue-coding/references/dependency-evaluation\.md') "Project reference path was not rewritten"
    Assert-True ($case[0] -notmatch '(?m)^name: glue-coding\r?$') "Managed body retained Agent Skills YAML"
  }
  foreach ($name in @("dependency-evaluation.md", "integration-patterns.md", "security-patterns.md")) {
    $path = Join-Path $Root ".glue-coding/references/$name"
    Assert-True ((Test-Path $path -PathType Leaf) -and (Get-Item $path).Length -gt 0) "Missing project reference $name"
  }
  Assert-True (-not (Get-ChildItem $Root -Recurse -File | Where-Object Name -Match '\.(tmp|bak)$')) "Atomic artifacts remain"
}

function Assert-MalformedRejection {
  param([string]$Root, [string]$Installer)
  $path = Join-Path $Root ".clinerules"
  $malformed = "cline-sentinel`n# >>> glue-coding managed >>>`nincomplete"
  [IO.File]::WriteAllText($path, $malformed)
  $failed = $false
  try { Invoke-InDirectory $Root $Installer } catch { $failed = $true; $message = $_.Exception.Message }
  Assert-True $failed "Malformed managed block unexpectedly succeeded"
  Assert-True ($message.Contains($path)) "Malformed block error did not name its target"
  Assert-True ([IO.File]::ReadAllText($path) -ceq $malformed) "Malformed managed target changed"
}

function New-MissingAssetFixture {
  param([string]$Root, [string]$RepoRoot)
  New-Item -ItemType Directory -Path (Join-Path $Root "glue-coding/references") -Force | Out-Null
  Copy-Item (Join-Path $RepoRoot "install.ps1") (Join-Path $Root "install.ps1")
  Copy-Item (Join-Path $RepoRoot "glue-coding/SKILL.md") (Join-Path $Root "glue-coding/SKILL.md")
  foreach ($name in @("dependency-evaluation.md", "integration-patterns.md")) {
    Copy-Item (Join-Path $RepoRoot "glue-coding/references/$name") (Join-Path $Root "glue-coding/references/$name")
  }
  [IO.File]::WriteAllText((Join-Path $Root "glue-coding/references/security-patterns.md"), "")
}

function Assert-MissingAssetRejection {
  param([string]$Root, [string]$FixtureRoot)
  New-Item -ItemType Directory -Path (Join-Path $Root ".git") -Force | Out-Null
  New-Item -ItemType Directory -Path (Join-Path $Root ".cursor/rules") -Force | Out-Null
  $cursorPath = Join-Path $Root ".cursor/rules/glue-coding.mdc"
  [IO.File]::WriteAllText($cursorPath, "prior-cursor")
  $failed = $false
  try { Invoke-InDirectory $Root (Join-Path $FixtureRoot "install.ps1") @{ RepoUrl = "http://127.0.0.1:1" } }
  catch { $failed = $true; $message = $_.Exception.Message }
  Assert-True $failed "Blank required asset unexpectedly succeeded"
  Assert-True ($message.Contains("glue-coding/references/security-patterns.md")) "Asset error did not name the failed asset. Actual: $message"
  Assert-True ([IO.File]::ReadAllText($cursorPath) -ceq "prior-cursor") "Asset failure changed prior destination"
}

function Assert-GlobalInstall {
  param([string]$Root, [string]$Installer)
  $isolatedHome = Join-Path $Root "home"
  $appData = Join-Path $Root "appdata"
  $working = Join-Path $Root "cwd"
  New-Item -ItemType Directory -Path (Join-Path $isolatedHome ".kiro/skills"), $appData, $working -Force | Out-Null
  [IO.File]::WriteAllText((Join-Path $isolatedHome ".kiro/skills/glue-coding.md"), "legacy")
  [IO.File]::WriteAllText((Join-Path $isolatedHome ".kiro/skills/dependency-evaluation.md"), "legacy")
  $env:USERPROFILE = $isolatedHome
  $env:APPDATA = $appData
  Invoke-InDirectory $working $Installer
  $package = Join-Path $isolatedHome ".kiro/skills/glue-coding"
  foreach ($relative in @("SKILL.md", "references/dependency-evaluation.md", "references/integration-patterns.md", "references/security-patterns.md")) {
    $path = Join-Path $package $relative
    Assert-True ((Test-Path $path -PathType Leaf) -and (Get-Item $path).Length -gt 0) "Missing global asset $relative"
  }
  Assert-True (-not (Test-Path (Join-Path $isolatedHome ".kiro/skills/glue-coding.md"))) "Deprecated flat skill remains"
  Assert-True (-not (Test-Path (Join-Path $isolatedHome ".kiro/skills/dependency-evaluation.md"))) "Shared-root reference remains"
}

$installer = (Resolve-Path (Join-Path $RepoRoot "install.ps1")).Path
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ("glue-coding-task31-" + [guid]::NewGuid().ToString("N"))
$oldProfile = $env:USERPROFILE
$oldAppData = $env:APPDATA
try {
  Assert-ScriptStructure $installer
  New-Item -ItemType Directory -Path $tempRoot | Out-Null
  $project = Join-Path $tempRoot "project"
  Assert-ProjectInstall $project $installer
  Assert-ProjectOutputs $project
  Assert-MalformedRejection $project $installer
  $fixture = Join-Path $tempRoot "missing-source"
  New-MissingAssetFixture $fixture $RepoRoot
  Assert-MissingAssetRejection (Join-Path $tempRoot "missing-project") $fixture
  Assert-GlobalInstall (Join-Path $tempRoot "global") $installer
  Write-Host "PASS: syntax, size, project, managed-block, asset-failure, atomicity, and global-layout checks passed."
} finally {
  $env:USERPROFILE = $oldProfile
  $env:APPDATA = $oldAppData
  if (Test-Path $tempRoot) { Remove-Item $tempRoot -Recurse -Force }
}
