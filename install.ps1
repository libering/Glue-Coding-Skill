# install.ps1 - Install Glue Coding skill to AI IDE/CLI tools (Windows PowerShell)
# Usage: irm https://raw.githubusercontent.com/USER/REPO/main/install.ps1 | iex

param(
  [string]$SkillName = "glue-coding",
  [string]$SkillFile = "skill.md",
  [string]$RepoUrl = "https://raw.githubusercontent.com/libering/glue-coding-skill/main"
)

$ErrorActionPreference = "Stop"

Write-Host "🔗 Installing Glue Coding skill..." -ForegroundColor Green

# Get script directory
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
if (-not $ScriptDir) {
  $ScriptDir = Get-Location
}

# Function to fetch and process skill content
function Get-SkillContent {
  param([bool]$KeepYaml)
  
  $sourceFile = Join-Path $ScriptDir $SkillFile
  $content = ""
  
  if (Test-Path $sourceFile) {
    $content = Get-Content $sourceFile -Raw
  } else {
    $content = (Invoke-WebRequest -Uri "$RepoUrl/$SkillFile" -UseBasicParsing).Content
  }
  
  if ($KeepYaml) {
    return $content
  } else {
    # Strip YAML frontmatter (everything up to the second '---')
    $lines = $content -split "`r`n|`n"
    $yamlCount = 0
    $output = @()
    
    foreach ($line in $lines) {
      if ($line -eq "---") {
        $yamlCount++
        if ($yamlCount -le 2) { continue }
      }
      if ($yamlCount -ge 2) {
        $output += $line
      }
    }
    
    # Remove leading blank lines
    while ($output.Length -gt 0 -and [string]::IsNullOrWhiteSpace($output[0])) {
      $output = $output[1..($output.Length - 1)]
    }
    
    return $output -join "`n"
  }
}

$installed = 0

# ============================================================================
# Project-Level Installation (Highest Priority)
# ============================================================================
Write-Host "Checking for project-level configuration..." -ForegroundColor Cyan

$isProjectRoot = (Test-Path ".git") -or (Test-Path "package.json") -or (Test-Path "requirements.txt") -or (Test-Path ".cursor") -or (Test-Path ".clinerules")

if ($isProjectRoot) {
  Write-Host "Project root detected at $((Get-Location).Path)" -ForegroundColor Green
  
  # Cursor (.mdc format with YAML)
  if (-not (Test-Path ".cursor\rules")) { New-Item -ItemType Directory -Path ".cursor\rules" -Force | Out-Null }
  Set-Content -Path ".cursor\rules\$SkillName.mdc" -Value (Get-SkillContent -KeepYaml $true) -Encoding UTF8
  Write-Host "✓ Installed to project: Cursor (.cursor\rules\$SkillName.mdc)" -ForegroundColor Green
  $installed++

  # Cline / Roo Code (strip YAML)
  Set-Content -Path ".clinerules" -Value (Get-SkillContent -KeepYaml $false) -Encoding UTF8
  Write-Host "✓ Installed to project: Cline/Roo Code (.clinerules)" -ForegroundColor Green
  $installed++

  # Windsurf (strip YAML)
  Set-Content -Path ".windsurfrules" -Value (Get-SkillContent -KeepYaml $false) -Encoding UTF8
  Write-Host "✓ Installed to project: Windsurf (.windsurfrules)" -ForegroundColor Green
  $installed++

  Write-Host "`nProject-level installation complete. Skipping global installation." -ForegroundColor Cyan
} else {
  # ============================================================================
  # Global Installation (Fallback)
  # ============================================================================
  Write-Host "No project root detected. Falling back to global installation..." -ForegroundColor Yellow

  function Install-Global {
    param([string]$TargetDir, [string]$ToolName, [string]$Ext, [bool]$KeepYaml)
    
    try {
      if (Test-Path (Split-Path $TargetDir -Parent) -ErrorAction SilentlyContinue) {
        if (-not (Test-Path $TargetDir)) { New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null }
        $destFile = Join-Path $TargetDir "$SkillName.$Ext"
        Set-Content -Path $destFile -Value (Get-SkillContent -KeepYaml $KeepYaml) -Encoding UTF8
        Write-Host "✓ Installed globally to $ToolName ($TargetDir)" -ForegroundColor Green
        return $true
      }
    } catch {}
    return $false
  }

  $AppData = $env:APPDATA
  $HomeDir = $env:USERPROFILE

  # Cursor
  if (Install-Global "$AppData\Cursor\User\skills" "Cursor" "md" $true) { $installed++ }
  if (Install-Global "$HomeDir\.cursor\skills" "Cursor (Alt)" "md" $true) { $installed++ }

  # Windsurf
  if (Install-Global "$AppData\Windsurf\User\skills" "Windsurf" "md" $false) { $installed++ }
  if (Install-Global "$HomeDir\.windsurf\skills" "Windsurf (Alt)" "md" $false) { $installed++ }

  # Others
  if (Install-Global "$HomeDir\.cline\skills" "Cline" "md" $false) { $installed++ }
  if (Install-Global "$HomeDir\.roo-code\skills" "Roo Code" "md" $false) { $installed++ }
  if (Install-Global "$HomeDir\.continue\skills" "Continue" "md" $false) { $installed++ }
  if (Install-Global "$HomeDir\.aider\skills" "Aider" "md" $false) { $installed++ }
  if (Install-Global "$HomeDir\.kiro\skills" "Kiro" "md" $true) { $installed++ }
}

Write-Host ""
if ($installed -gt 0) {
  Write-Host "✓ Glue Coding skill installed to $installed location(s)" -ForegroundColor Green
} else {
  Write-Host "⚠ Installation failed. No supported environments found." -ForegroundColor Red
}
