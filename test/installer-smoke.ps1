# test/installer-smoke.ps1 - Isolated installer smoke validation.
# Validates PowerShell and (optionally) Bash installer behavior without network or user-level side effects.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:TestRoot = Join-Path $PSScriptRoot '.tmp' 'installer-smoke'
$script:FakeHome = Join-Path $script:TestRoot 'fake-home'
$script:ProjectRoot = Join-Path $script:TestRoot 'project'
$script:RepoRoot = Split-Path -Parent $PSScriptRoot
$script:InstallerPs1 = Join-Path $script:RepoRoot 'install.ps1'
$script:InstallerSh = Join-Path $script:RepoRoot 'install.sh'
$script:ManagedStart = '# >>> glue-coding managed >>>'
$script:ManagedEnd = '# <<< glue-coding managed <<<'
$script:SentinelContent = '# SENTINEL - do not delete this line'
$script:PsFailed = $false
$script:BashResult = 'NOT_RUN'

# --- Utility helpers ---

function Write-Pass { param([string]$Msg) Write-Host "  PASS: $Msg" -ForegroundColor Green }
function Write-Fail { param([string]$Msg) Write-Host "  FAIL: $Msg" -ForegroundColor Red; $script:PsFailed = $true }

function Initialize-Fixture {
    if (Test-Path -LiteralPath $script:TestRoot) {
        Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
    }
    New-Item -ItemType Directory -Path $script:ProjectRoot -Force | Out-Null
    New-Item -ItemType Directory -Path $script:FakeHome -Force | Out-Null
}

function Initialize-ProjectSentinels {
    $clinerules = Join-Path $script:ProjectRoot '.clinerules'
    $windsurfrules = Join-Path $script:ProjectRoot '.windsurfrules'
    Set-Content -LiteralPath $clinerules -Value $script:SentinelContent -NoNewline
    Set-Content -LiteralPath $windsurfrules -Value $script:SentinelContent -NoNewline
    # Create .git marker so installer detects project root
    New-Item -ItemType Directory -Path (Join-Path $script:ProjectRoot '.git') -Force | Out-Null
}

function Invoke-PsInstaller {
    $env:USERPROFILE = $script:FakeHome
    $env:APPDATA = Join-Path $script:FakeHome 'AppData' 'Roaming'
    $env:HOME = $script:FakeHome
    try {
        Push-Location $script:ProjectRoot
        & $script:InstallerPs1 2>&1 | Out-Null
    } finally {
        Pop-Location
    }
}

# --- Assertion helpers ---

function Assert-FileNonEmpty {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        Write-Fail "$Label missing: $Path"; return $false
    }
    if ([string]::IsNullOrWhiteSpace((Get-Content -LiteralPath $Path -Raw))) {
        Write-Fail "$Label is blank: $Path"; return $false
    }
    Write-Pass "$Label exists and non-empty."
    return $true
}

function Assert-SentinelPreserved {
    param([string]$Path, [string]$Label)
    $content = Get-Content -LiteralPath $Path -Raw
    if ($content -notmatch [regex]::Escape($script:SentinelContent)) {
        Write-Fail "$Label sentinel was destroyed."
    } else {
        Write-Pass "$Label sentinel preserved."
    }
}

function Assert-ExactlyOneManagedBlock {
    param([string]$Path, [string]$Label)
    $content = Get-Content -LiteralPath $Path -Raw
    $startCount = ([regex]::Matches($content, [regex]::Escape($script:ManagedStart))).Count
    $endCount = ([regex]::Matches($content, [regex]::Escape($script:ManagedEnd))).Count
    if ($startCount -ne 1 -or $endCount -ne 1) {
        Write-Fail "$Label has $startCount start / $endCount end markers (expected 1/1)."
    } else {
        Write-Pass "$Label has exactly one managed block."
    }
}

function Assert-ReferencesComplete {
    $refDir = Join-Path $script:ProjectRoot '.glue-coding' 'references'
    foreach ($name in @('dependency-evaluation.md','integration-patterns.md','security-patterns.md','mcp-integration.md','zh-CN.md')) {
        $path = Join-Path $refDir $name
        Assert-FileNonEmpty -Path $path -Label "Reference $name" | Out-Null
    }
}

function Assert-ReferencePathsCorrect {
    param([string]$Path, [string]$Label)
    $content = Get-Content -LiteralPath $Path -Raw
    $refs = [regex]::Matches($content, '((?:references|\.glue-coding/references)/[A-Za-z0-9._-]+\.md)')
    foreach ($m in $refs) {
        if (-not $m.Value.StartsWith('.glue-coding/references/', [StringComparison]::Ordinal)) {
            Write-Fail "$Label contains bare reference path: $($m.Value)"
            return
        }
    }
    Write-Pass "$Label reference paths point to .glue-coding/references/."
}

function Assert-FakeHomeUntouched {
    $items = @(Get-ChildItem -LiteralPath $script:FakeHome -Recurse -ErrorAction SilentlyContinue)
    if ($items.Count -gt 0) {
        Write-Fail "Fake home was modified ($($items.Count) item(s) found)."
    } else {
        Write-Pass "Fake home directory untouched."
    }
}

# --- Negative test helpers ---

function Test-MissingAssetFixture {
    Write-Host "`n--- Negative: missing asset fixture ---" -ForegroundColor Cyan
    $fixtureRoot = Join-Path $script:TestRoot 'fixture-missing'
    $fixtureProject = Join-Path $fixtureRoot 'project'
    New-Item -ItemType Directory -Path $fixtureProject -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $fixtureProject '.git') -Force | Out-Null
    # Create a partial canonical package (missing one reference)
    $pkgDir = Join-Path $fixtureRoot 'glue-coding'
    $refDir = Join-Path $pkgDir 'references'
    New-Item -ItemType Directory -Path $refDir -Force | Out-Null
    Copy-Item (Join-Path $script:RepoRoot 'glue-coding' 'SKILL.md') (Join-Path $pkgDir 'SKILL.md')
    Copy-Item (Join-Path $script:RepoRoot 'glue-coding' 'references' 'dependency-evaluation.md') (Join-Path $refDir 'dependency-evaluation.md')
    # integration-patterns.md deliberately missing
    Copy-Item (Join-Path $script:RepoRoot 'glue-coding' 'references' 'security-patterns.md') (Join-Path $refDir 'security-patterns.md')
    # Build a local installer that resolves from fixture
    $localInstaller = Join-Path $fixtureRoot 'install.ps1'
    Copy-Item $script:InstallerPs1 $localInstaller

    $exitCode = 0
    try {
        Push-Location $fixtureProject
        $env:USERPROFILE = $script:FakeHome
        $env:APPDATA = Join-Path $script:FakeHome 'AppData' 'Roaming'
        & $localInstaller 2>&1 | Out-Null
        $exitCode = $LASTEXITCODE
    } catch {
        $exitCode = 1
    } finally {
        Pop-Location
    }

    if ($exitCode -ne 0) {
        Write-Pass "Missing asset fixture exits non-zero."
    } else {
        Write-Fail "Missing asset fixture should have exited non-zero."
    }
}

function Test-MalformedMarkerFixture {
    Write-Host "`n--- Negative: malformed marker fixture ---" -ForegroundColor Cyan
    $fixtureRoot = Join-Path $script:TestRoot 'fixture-malformed'
    $fixtureProject = Join-Path $fixtureRoot 'project'
    New-Item -ItemType Directory -Path $fixtureProject -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $fixtureProject '.git') -Force | Out-Null
    # Put duplicate start markers in .clinerules
    $badContent = "$script:ManagedStart`n# stuff`n$script:ManagedStart`n# more`n$script:ManagedEnd"
    Set-Content -LiteralPath (Join-Path $fixtureProject '.clinerules') -Value $badContent -NoNewline
    # Copy full canonical package beside installer
    $pkgDir = Join-Path $fixtureRoot 'glue-coding'
    Copy-Item (Join-Path $script:RepoRoot 'glue-coding') $pkgDir -Recurse
    $localInstaller = Join-Path $fixtureRoot 'install.ps1'
    Copy-Item $script:InstallerPs1 $localInstaller

    $priorContent = $badContent
    $exitCode = 0
    try {
        Push-Location $fixtureProject
        $env:USERPROFILE = $script:FakeHome
        $env:APPDATA = Join-Path $script:FakeHome 'AppData' 'Roaming'
        & $localInstaller 2>&1 | Out-Null
        $exitCode = $LASTEXITCODE
    } catch {
        $exitCode = 1
    } finally {
        Pop-Location
    }

    if ($exitCode -ne 0) {
        Write-Pass "Malformed marker fixture exits non-zero."
    } else {
        Write-Fail "Malformed marker fixture should have exited non-zero."
    }
    # Verify prior content unchanged
    $afterContent = Get-Content -LiteralPath (Join-Path $fixtureProject '.clinerules') -Raw
    if ($afterContent -eq $badContent) {
        Write-Pass "Malformed marker: prior destination preserved."
    } else {
        Write-Fail "Malformed marker: prior destination was modified."
    }
}

# --- Bash scenario ---

function Test-BashScenario {
    Write-Host "`n=== Bash Scenario ===" -ForegroundColor Cyan
    $bashExe = Get-Command bash -ErrorAction SilentlyContinue
    if (-not $bashExe) {
        Write-Host "  SKIPPED: No local bash executable found." -ForegroundColor Yellow
        $script:BashResult = 'SKIPPED'
        return
    }
    # Prepare a fresh project for bash
    $bashProject = Join-Path $script:TestRoot 'bash-project'
    if (Test-Path $bashProject) { Remove-Item $bashProject -Recurse -Force }
    New-Item -ItemType Directory -Path $bashProject -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $bashProject '.git') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $bashProject '.clinerules') -Value $script:SentinelContent -NoNewline
    Set-Content -LiteralPath (Join-Path $bashProject '.windsurfrules') -Value $script:SentinelContent -NoNewline

    $bashFakeHome = Join-Path $script:TestRoot 'bash-fake-home'
    New-Item -ItemType Directory -Path $bashFakeHome -Force | Out-Null

    # Detect bash type (Git Bash/MSYS vs WSL) and convert paths accordingly
    $bashType = 'unknown'
    try {
        $unameOut = & bash -c "uname -r 2>/dev/null" 2>&1
        if ($unameOut -match 'Microsoft|WSL') { $bashType = 'wsl' }
        elseif ($unameOut -match 'MSYS|MINGW|Cygwin' -or (& bash -c "echo \$MSYSTEM" 2>&1) -match '\S') { $bashType = 'msys' }
    } catch { }

    if ($bashType -eq 'wsl') {
        # WSL uses /mnt/c/ style paths
        $shPath = $script:InstallerSh -replace '\\','/' -replace '^([A-Z]):',{ '/mnt/' + $_.Groups[1].Value.ToLower() }
        $projPath = $bashProject -replace '\\','/' -replace '^([A-Z]):',{ '/mnt/' + $_.Groups[1].Value.ToLower() }
        $homePath = $bashFakeHome -replace '\\','/' -replace '^([A-Z]):',{ '/mnt/' + $_.Groups[1].Value.ToLower() }
    } else {
        # MSYS/Git Bash uses /d/ style paths
        $shPath = $script:InstallerSh -replace '\\','/' -replace '^([A-Z]):',{ '/' + $_.Groups[1].Value.ToLower() }
        $projPath = $bashProject -replace '\\','/' -replace '^([A-Z]):',{ '/' + $_.Groups[1].Value.ToLower() }
        $homePath = $bashFakeHome -replace '\\','/' -replace '^([A-Z]):',{ '/' + $_.Groups[1].Value.ToLower() }
    }

    # Run twice
    $bashFailed = $false
    for ($run = 1; $run -le 2; $run++) {
        $exitCode = 0
        try {
            $envCmd = "export HOME='$homePath'; export USERPROFILE='$homePath'; export APPDATA='$homePath/AppData/Roaming'; cd '$projPath' && bash '$shPath'"
            & bash -c $envCmd 2>&1 | Out-Null
            $exitCode = $LASTEXITCODE
        } catch {
            $exitCode = 1
        }
        if ($exitCode -ne 0) {
            Write-Host "  FAIL: Bash installer run $run exited $exitCode." -ForegroundColor Red
            $bashFailed = $true
            break
        }
    }

    if (-not $bashFailed) {
        # Validate outputs (use local tracking, not PsFailed)
        $bashOk = $true
        $clinerules = Join-Path $bashProject '.clinerules'
        $windsurfrules = Join-Path $bashProject '.windsurfrules'
        $cursorMdc = Join-Path $bashProject '.cursor' 'rules' 'glue-coding.mdc'

        foreach ($check in @(
            @{ Path = $cursorMdc; Label = 'Bash Cursor adapter' },
            @{ Path = $clinerules; Label = 'Bash Cline rules' },
            @{ Path = $windsurfrules; Label = 'Bash Windsurf rules' }
        )) {
            if (-not (Assert-FileNonEmpty -Path $check.Path -Label $check.Label)) { $bashOk = $false }
        }

        Assert-SentinelPreserved -Path $clinerules -Label 'Bash .clinerules'
        Assert-SentinelPreserved -Path $windsurfrules -Label 'Bash .windsurfrules'
        Assert-ExactlyOneManagedBlock -Path $clinerules -Label 'Bash .clinerules'
        Assert-ExactlyOneManagedBlock -Path $windsurfrules -Label 'Bash .windsurfrules'
        # Check bash fake home
        $bashHomeItems = @(Get-ChildItem -LiteralPath $bashFakeHome -Recurse -ErrorAction SilentlyContinue)
        if ($bashHomeItems.Count -gt 0) {
            Write-Host "  FAIL: Bash fake home modified." -ForegroundColor Red
            $bashOk = $false
        } else {
            Write-Pass "Bash fake home untouched."
        }
        if ($bashOk) {
            Write-Pass "Bash scenario completed."
            $script:BashResult = 'PASSED'
        } else {
            $script:BashResult = 'FAILED'
        }
    } else {
        $script:BashResult = 'FAILED'
    }
}

# --- Main PowerShell scenario ---

function Test-PowerShellScenario {
    Write-Host "=== PowerShell Scenario ===" -ForegroundColor Cyan
    Initialize-Fixture
    Initialize-ProjectSentinels

    # Run installer twice
    for ($run = 1; $run -le 2; $run++) {
        Write-Host "  Run $run..." -ForegroundColor Gray
        Invoke-PsInstaller
    }

    # Assertions
    $clinerules = Join-Path $script:ProjectRoot '.clinerules'
    $windsurfrules = Join-Path $script:ProjectRoot '.windsurfrules'
    $cursorMdc = Join-Path $script:ProjectRoot '.cursor' 'rules' 'glue-coding.mdc'

    Assert-FileNonEmpty -Path $cursorMdc -Label 'Cursor adapter' | Out-Null
    Assert-FileNonEmpty -Path $clinerules -Label 'Cline rules' | Out-Null
    Assert-FileNonEmpty -Path $windsurfrules -Label 'Windsurf rules' | Out-Null
    Assert-SentinelPreserved -Path $clinerules -Label '.clinerules'
    Assert-SentinelPreserved -Path $windsurfrules -Label '.windsurfrules'
    Assert-ExactlyOneManagedBlock -Path $clinerules -Label '.clinerules'
    Assert-ExactlyOneManagedBlock -Path $windsurfrules -Label '.windsurfrules'
    Assert-ReferencesComplete
    Assert-ReferencePathsCorrect -Path $clinerules -Label '.clinerules'
    Assert-ReferencePathsCorrect -Path $windsurfrules -Label '.windsurfrules'
    Assert-FakeHomeUntouched

    # Negative fixtures
    Test-MissingAssetFixture
    Test-MalformedMarkerFixture
}

# --- Entry point ---

try {
    Test-PowerShellScenario
    Test-BashScenario
} finally {
    # Cleanup
    if (Test-Path -LiteralPath $script:TestRoot) {
        Remove-Item -LiteralPath $script:TestRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# Report
Write-Host "`n=== Results ===" -ForegroundColor Cyan
if ($script:PsFailed) {
    Write-Host "PowerShell scenario: FAILED" -ForegroundColor Red
} else {
    Write-Host "PowerShell scenario: PASSED" -ForegroundColor Green
}
Write-Host "Bash scenario: $($script:BashResult)" -ForegroundColor $(
    switch ($script:BashResult) { 'PASSED' { 'Green' } 'SKIPPED' { 'Yellow' } default { 'Red' } }
)

if ($script:PsFailed) { exit 1 }
if ($script:BashResult -eq 'FAILED') { exit 1 }
exit 0
