#!/usr/bin/env pwsh
# glue-code.ps1 — 極薄 CLI 包裝 for Glue Coding Skill
# Usage: pwsh -NoProfile -File ./glue-code.ps1 <command> [args]
# Commands: install, validate, version, help
# Philosophy: 參數分發與錯誤包裝而已；核心邏輯委派給既有 installer / validator。

$RepoRoot = $PSScriptRoot

function Invoke-GlueCode {
    param(
        [Parameter(Mandatory=$true, Position=0)]
        [ValidateSet('install', 'validate', 'version', 'help')]
        [string]$Command,

        [string]$ProjectRoot
    )

    switch ($Command) {
        'help' {
            Write-Host @"
glue-code — Glue Coding Skill CLI (thin wrapper)

Commands:
  install     Install glue-coding adapters into a project
  validate    Validate canonical package structure
  version     Show skill version

Examples:
  glue-code install                       # interactive prompt for project root
  glue-code install -ProjectRoot ./myapp  # direct invocation
  glue-code validate                      # run canonical package validator
  glue-code version                       # show version from SKILL.md
"@
        }

        'version' {
            $skillPath = Join-Path $RepoRoot 'glue-coding\SKILL.md'
            $version = '3.0.2'
            if (Test-Path $skillPath) {
                $raw = Get-Content $skillPath -Raw
                if ($raw -match 'version\s*:\s*"([^"]+)"') { $version = $Matches[1] }
            }
            Write-Host "glue-coding v$version"
        }

        'validate' {
            & (Join-Path $RepoRoot 'test\validate-canonical-package.ps1')
            exit $LASTEXITCODE
        }

        'install' {
            if (-not $ProjectRoot) {
                $ProjectRoot = Read-Host "Enter project root directory (absolute path)"
            }
            if (-not (Test-Path $ProjectRoot)) {
                Write-Error "Project root not found: $ProjectRoot"
                exit 1
            }
            # Mirror install.ps1's Test-ProjectRoot markers: refuse when the
            # target does not look like a project root, because the installer
            # would otherwise silently fall back to a GLOBAL install.
            $markers = @('.git', 'package.json', 'requirements.txt', '.cursor', '.clinerules', '.windsurfrules')
            $isProject = @($markers | Where-Object { Test-Path (Join-Path $ProjectRoot $_) }).Count -gt 0
            if (-not $isProject) {
                Write-Error "Target '$ProjectRoot' has no project markers (.git / package.json / .cursor / .clinerules / .windsurfrules). The installer would fall back to a GLOBAL install; refusing. Pass a real project root."
                exit 1
            }
            # Delegate to installer from inside the target project root
            # (install.ps1 detects the project root from the working directory)
            Push-Location $ProjectRoot
            try {
                & (Join-Path $RepoRoot 'install.ps1')
                exit $LASTEXITCODE
            } finally {
                Pop-Location
            }
        }

        default {
            Write-Error "Unknown command: $Command"
            Invoke-GlueCode -Command help
            exit 1
        }
    }
}

# Positional binding: first CLI arg becomes $Command
if ($args.Count -eq 0) {
    Invoke-GlueCode -Command help
    exit 1
}
$command = $args[0]
$remaining = @($args | Select-Object -Skip 1)
$ProjectRoot = $null
if ($remaining.Count -gt 0 -and ($remaining -contains '-ProjectRoot')) {
    $ri = [array]::IndexOf($remaining, '-ProjectRoot')
    if ($ri -ge 0 -and ($ri + 1) -lt $remaining.Count) {
        $ProjectRoot = $remaining[$ri + 1]
    }
}
Invoke-GlueCode -Command $command -ProjectRoot $ProjectRoot