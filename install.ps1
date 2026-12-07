# install.ps1 - Install the Glue Coding canonical package and project adapters.
# Usage: irm https://raw.githubusercontent.com/libering/glue-coding-skill/main/install.ps1 | iex

param(
  [string]$SkillName = "glue-coding",
  [string]$RepoUrl = "https://raw.githubusercontent.com/libering/glue-coding-skill/main"
)

$ErrorActionPreference = "Stop"
$script:PackageName = "glue-coding"
$script:ManagedStart = "# >>> glue-coding managed >>>"
$script:ManagedEnd = "# <<< glue-coding managed <<<"
$script:Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }

function Get-RequiredAssetDefinitions {
  return @(
    [pscustomobject]@{ RelativePath = "glue-coding/SKILL.md"; PackagePath = "SKILL.md"; IsReference = $false }
    [pscustomobject]@{ RelativePath = "glue-coding/references/dependency-evaluation.md"; PackagePath = "references/dependency-evaluation.md"; IsReference = $true }
    [pscustomobject]@{ RelativePath = "glue-coding/references/integration-patterns.md"; PackagePath = "references/integration-patterns.md"; IsReference = $true }
    [pscustomobject]@{ RelativePath = "glue-coding/references/security-patterns.md"; PackagePath = "references/security-patterns.md"; IsReference = $true }
    [pscustomobject]@{ RelativePath = "glue-coding/references/mcp-integration.md"; PackagePath = "references/mcp-integration.md"; IsReference = $true }
    [pscustomobject]@{ RelativePath = "glue-coding/references/zh-CN.md"; PackagePath = "references/zh-CN.md"; IsReference = $true }
  )
}

function Get-RemoteAssetContent {
  param([string]$RelativePath)

  $uri = "$($RepoUrl.TrimEnd('/'))/$RelativePath"
  try {
    $response = Invoke-WebRequest -Uri $uri -UseBasicParsing -TimeoutSec 30
    if ($null -eq $response.StatusCode -or [int]$response.StatusCode -lt 200 -or [int]$response.StatusCode -ge 300) {
      throw "HTTP status $($response.StatusCode)"
    }
    $content = [string]$response.Content
    if ([string]::IsNullOrWhiteSpace($content)) {
      throw "response body was blank"
    }
    return $content
  } catch {
    throw "Required asset '$RelativePath' remote retrieval failed from '$uri': $($_.Exception.Message)"
  }
}

function Resolve-RequiredAssets {
  $resolved = [ordered]@{}
  foreach ($definition in Get-RequiredAssetDefinitions) {
    $localRelative = $definition.RelativePath.Replace('/', [IO.Path]::DirectorySeparatorChar)
    $localPath = Join-Path $ScriptDir $localRelative
    $content = $null
    if (Test-Path -LiteralPath $localPath -PathType Leaf) {
      try { $content = [IO.File]::ReadAllText($localPath) }
      catch { throw "Required asset '$($definition.RelativePath)' local read failed: $($_.Exception.Message)" }
    }
    if ([string]::IsNullOrWhiteSpace($content)) {
      $content = Get-RemoteAssetContent -RelativePath $definition.RelativePath
    }
    if ([string]::IsNullOrWhiteSpace($content)) {
      throw "Required asset '$($definition.RelativePath)' is missing or blank."
    }
    $resolved[$definition.RelativePath] = $content
  }
  return $resolved
}

function Get-SkillBody {
  param([string]$SkillContent)

  $frontmatter = [regex]::Match(
    $SkillContent,
    '\A---(?:\r?\n)(?s:.*?)(?:\r?\n)---(?:\r?\n)?'
  )
  if (-not $frontmatter.Success) {
    throw "Required asset 'glue-coding/SKILL.md' has invalid Agent Skills YAML frontmatter."
  }
  $body = $SkillContent.Substring($frontmatter.Length).TrimStart([char[]]"`r`n")
  if ([string]::IsNullOrWhiteSpace($body)) {
    throw "Required asset 'glue-coding/SKILL.md' has a blank skill body."
  }
  return $body
}

function Convert-ToProjectBody {
  param([string]$SkillBody)

  $referenceNames = 'dependency-evaluation\.md|integration-patterns\.md|security-patterns\.md|mcp-integration\.md|zh-CN\.md'
  $pattern = "(?<![A-Za-z0-9_./-])references/(?=($referenceNames))"
  return [regex]::Replace($SkillBody, $pattern, ".glue-coding/references/")
}

function New-CursorAdapter {
  param([string]$ProjectBody)

  return @"
---
globs: "**/*"
alwaysApply: true
---

$ProjectBody
"@
}

function Get-ManagedRuleContent {
  param([string]$ExistingContent, [string]$TargetPath, [string]$GeneratedBody)

  $startCount = ([regex]::Matches($ExistingContent, [regex]::Escape($script:ManagedStart))).Count
  $endCount = ([regex]::Matches($ExistingContent, [regex]::Escape($script:ManagedEnd))).Count
  if ($startCount -gt 1 -or $endCount -gt 1 -or $startCount -ne $endCount) {
    throw "Malformed managed block in '$TargetPath': expected zero or one complete marker pair."
  }
  $block = "$($script:ManagedStart)`n$GeneratedBody`n$($script:ManagedEnd)"
  if ($startCount -eq 0) {
    if ([string]::IsNullOrEmpty($ExistingContent)) { return $block }
    $separator = if ($ExistingContent.EndsWith("`n")) { "`n" } else { "`n`n" }
    return "$ExistingContent$separator$block"
  }
  $startIndex = $ExistingContent.IndexOf($script:ManagedStart, [StringComparison]::Ordinal)
  $endIndex = $ExistingContent.IndexOf($script:ManagedEnd, [StringComparison]::Ordinal)
  if ($startIndex -lt 0 -or $endIndex -lt $startIndex) {
    throw "Malformed managed block in '$TargetPath': markers are reversed or incomplete."
  }
  $suffixIndex = $endIndex + $script:ManagedEnd.Length
  return $ExistingContent.Substring(0, $startIndex) + $block + $ExistingContent.Substring($suffixIndex)
}

function Get-ExistingText {
  param([string]$Path)

  if (-not (Test-Path -LiteralPath $Path)) { return "" }
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    throw "Destination '$Path' exists but is not a file."
  }
  return [IO.File]::ReadAllText($Path)
}

function Write-AtomicText {
  param([string]$Path, [string]$Content)

  if ([string]::IsNullOrWhiteSpace($Content)) {
    throw "Refusing to replace '$Path' with blank content."
  }
  $parent = Split-Path -Parent $Path
  if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
  }
  $leaf = [IO.Path]::GetFileName($Path)
  $operationId = [guid]::NewGuid().ToString('N')
  $temporaryPath = Join-Path $parent ".$leaf.$operationId.tmp"
  $backupPath = Join-Path $parent ".$leaf.$operationId.bak"
  try {
    [IO.File]::WriteAllText($temporaryPath, $Content, $script:Utf8NoBom)
    if ((Get-Item -LiteralPath $temporaryPath).Length -le 0) {
      throw "Temporary sibling for '$Path' was blank."
    }
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
      [IO.File]::Replace($temporaryPath, $Path, $backupPath)
      Remove-Item -LiteralPath $backupPath -Force
    } else {
      [IO.File]::Move($temporaryPath, $Path)
    }
  } finally {
    foreach ($artifact in @($temporaryPath, $backupPath)) {
      if (Test-Path -LiteralPath $artifact) {
        Remove-Item -LiteralPath $artifact -Force -ErrorAction SilentlyContinue
      }
    }
  }
}

function Write-CanonicalPackage {
  param([string]$PackageRoot, $Assets)

  foreach ($definition in Get-RequiredAssetDefinitions) {
    $relative = $definition.PackagePath.Replace('/', [IO.Path]::DirectorySeparatorChar)
    $destination = Join-Path $PackageRoot $relative
    Write-AtomicText -Path $destination -Content $Assets[$definition.RelativePath]
  }
}

function Write-ProjectReferences {
  param([string]$ProjectRoot, $Assets)

  $assetRoot = Join-Path $ProjectRoot ".glue-coding"
  foreach ($definition in Get-RequiredAssetDefinitions) {
    if (-not $definition.IsReference) { continue }
    $relative = $definition.PackagePath.Replace('/', [IO.Path]::DirectorySeparatorChar)
    $destination = Join-Path $assetRoot $relative
    Write-AtomicText -Path $destination -Content $Assets[$definition.RelativePath]
  }
}

function Install-ProjectAdapters {
  param([string]$ProjectRoot, $Assets)

  $skillContent = $Assets["glue-coding/SKILL.md"]
  $projectBody = Convert-ToProjectBody -SkillBody (Get-SkillBody -SkillContent $skillContent)
  $cursorContent = New-CursorAdapter -ProjectBody $projectBody
  $cursorPath = Join-Path $ProjectRoot ".cursor/rules/$SkillName.mdc"
  $clinePath = Join-Path $ProjectRoot ".clinerules"
  $windsurfPath = Join-Path $ProjectRoot ".windsurfrules"
  $clineContent = Get-ManagedRuleContent -ExistingContent (Get-ExistingText $clinePath) -TargetPath $clinePath -GeneratedBody $projectBody
  $windsurfContent = Get-ManagedRuleContent -ExistingContent (Get-ExistingText $windsurfPath) -TargetPath $windsurfPath -GeneratedBody $projectBody

  Write-ProjectReferences -ProjectRoot $ProjectRoot -Assets $Assets
  Write-AtomicText -Path $cursorPath -Content $cursorContent
  Write-AtomicText -Path $clinePath -Content $clineContent
  Write-AtomicText -Path $windsurfPath -Content $windsurfContent
  Write-Host "Installed project adapters and references under '$ProjectRoot'." -ForegroundColor Green
}

function Test-ProjectRoot {
  param([string]$Root)

  $markers = @(
    ".git", "package.json", "requirements.txt", ".cursor", ".clinerules", ".windsurfrules"
  )
  foreach ($marker in $markers) {
    if (Test-Path -LiteralPath (Join-Path $Root $marker)) { return $true }
  }
  return $false
}

function Get-GlobalTargets {
  $targets = @()
  if ($env:APPDATA) {
    $targets += [pscustomobject]@{ Path = Join-Path $env:APPDATA "Cursor/User/skills"; Name = "Cursor" }
    $targets += [pscustomobject]@{ Path = Join-Path $env:APPDATA "Windsurf/User/skills"; Name = "Windsurf" }
  }
  if ($env:USERPROFILE) {
    $targets += [pscustomobject]@{ Path = Join-Path $env:USERPROFILE ".cursor/skills"; Name = "Cursor (Alt)" }
    $targets += [pscustomobject]@{ Path = Join-Path $env:USERPROFILE ".windsurf/skills"; Name = "Windsurf (Alt)" }
    $targets += [pscustomobject]@{ Path = Join-Path $env:USERPROFILE ".cline/skills"; Name = "Cline" }
    $targets += [pscustomobject]@{ Path = Join-Path $env:USERPROFILE ".roo-code/skills"; Name = "Roo Code" }
    $targets += [pscustomobject]@{ Path = Join-Path $env:USERPROFILE ".continue/skills"; Name = "Continue" }
    $targets += [pscustomobject]@{ Path = Join-Path $env:USERPROFILE ".aider/skills"; Name = "Aider" }
    $targets += [pscustomobject]@{ Path = Join-Path $env:USERPROFILE ".kiro/skills"; Name = "Kiro" }
  }
  return $targets
}

function Test-GlobalTargetSupported {
  param([string]$SkillsDirectory)

  if (Test-Path -LiteralPath $SkillsDirectory -PathType Container) { return $true }
  $parent = Split-Path -Parent $SkillsDirectory
  return -not [string]::IsNullOrWhiteSpace($parent) -and (Test-Path -LiteralPath $parent -PathType Container)
}

function Remove-DeprecatedGlobalLayout {
  param([string]$SkillsDirectory)

  $legacyFiles = @((Join-Path $SkillsDirectory "$SkillName.md"))
  foreach ($definition in Get-RequiredAssetDefinitions) {
    if ($definition.IsReference) {
      $legacyFiles += Join-Path $SkillsDirectory ([IO.Path]::GetFileName($definition.PackagePath))
    }
  }
  foreach ($legacyFile in $legacyFiles) {
    if (Test-Path -LiteralPath $legacyFile) {
      Remove-Item -LiteralPath $legacyFile -Force
    }
  }
}

function Install-GlobalPackages {
  param($Assets)

  $installed = 0
  foreach ($target in Get-GlobalTargets) {
    if (-not (Test-GlobalTargetSupported -SkillsDirectory $target.Path)) { continue }
    $packageRoot = Join-Path $target.Path $script:PackageName
    Write-CanonicalPackage -PackageRoot $packageRoot -Assets $Assets
    Remove-DeprecatedGlobalLayout -SkillsDirectory $target.Path
    Write-Host "Installed global package for $($target.Name) at '$packageRoot'." -ForegroundColor Green
    $installed++
  }
  if ($installed -eq 0) {
    throw "Installation failed: no supported global skills directory was found."
  }
  return $installed
}

function Invoke-Installer {
  if ($SkillName -ne $script:PackageName) {
    throw "SkillName must remain '$($script:PackageName)' for the canonical package contract."
  }
  Write-Host "Installing Glue Coding canonical package..." -ForegroundColor Green
  $assets = Resolve-RequiredAssets
  $projectRoot = (Get-Location).Path
  if (Test-ProjectRoot -Root $projectRoot) {
    Install-ProjectAdapters -ProjectRoot $projectRoot -Assets $assets
    Write-Host "Project-level installation complete; global installation skipped." -ForegroundColor Cyan
    return
  }
  $count = Install-GlobalPackages -Assets $assets
  Write-Host "Installed Glue Coding to $count global location(s)." -ForegroundColor Green
}

Invoke-Installer
