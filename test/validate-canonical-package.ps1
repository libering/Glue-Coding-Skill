Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Failures = [System.Collections.Generic.List[string]]::new()

function Add-ValidationFailure {
    param([Parameter(Mandatory)][string]$Message)

    $script:Failures.Add($Message)
    Write-Host "FAIL: $Message" -ForegroundColor Red
}

function Test-NonBlankFile {
    param(
        [Parameter(Mandatory)][string]$LiteralPath,
        [Parameter(Mandatory)][string]$Label
    )

    if (-not (Test-Path -LiteralPath $LiteralPath -PathType Leaf)) {
        Add-ValidationFailure "$Label is missing: $LiteralPath"
        return $false
    }

    if ([string]::IsNullOrWhiteSpace((Get-Content -LiteralPath $LiteralPath -Raw))) {
        Add-ValidationFailure "$Label is blank: $LiteralPath"
        return $false
    }

    return $true
}

function Get-Frontmatter {
    param([Parameter(Mandatory)][string]$Content)

    $lines = [regex]::Split($Content, '\r?\n')
    if ($lines.Count -eq 0 -or $lines[0] -cne '---') {
        Add-ValidationFailure 'Canonical SKILL.md must begin with an exact --- delimiter.'
        return $null
    }

    $closingIndex = -1
    for ($index = 1; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -ceq '---') {
            $closingIndex = $index
            break
        }
    }

    if ($closingIndex -lt 0) {
        Add-ValidationFailure 'Canonical SKILL.md frontmatter must end with an exact --- delimiter.'
        return $null
    }

    $frontmatterLines = if ($closingIndex -gt 1) { $lines[1..($closingIndex - 1)] } else { @() }
    return [pscustomobject]@{ Lines = @($frontmatterLines) }
}

function Get-TopLevelScalar {
    param(
        [Parameter(Mandatory)][string[]]$Lines,
        [Parameter(Mandatory)][string]$Key
    )

    $pattern = '^' + [regex]::Escape($Key) + ':\s*(.*?)\s*$'
    foreach ($line in $Lines) {
        if ($line -match $pattern) {
            return $Matches[1].Trim('"', "'")
        }
    }

    return $null
}

function Get-MetadataVersion {
    param([Parameter(Mandatory)][string[]]$Lines)

    $metadataIndex = [Array]::IndexOf($Lines, 'metadata:')
    if ($metadataIndex -lt 0) {
        return $null
    }

    for ($index = $metadataIndex + 1; $index -lt $Lines.Count; $index++) {
        $line = $Lines[$index]
        if ($line -match '^\S') {
            break
        }
        if ($line -match '^\s+version:\s*(.*?)\s*$') {
            return $Matches[1].Trim('"', "'")
        }
    }

    return $null
}

function Test-CanonicalFrontmatter {
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][string]$ExpectedName,
        [Parameter(Mandatory)][string]$PackageDirectoryName
    )

    $frontmatter = Get-Frontmatter -Content $Content
    if ($null -eq $frontmatter) { return }

    $name = Get-TopLevelScalar -Lines $frontmatter.Lines -Key 'name'
    if ($name -cne $ExpectedName) {
        Add-ValidationFailure "Frontmatter name must equal '$ExpectedName'."
    }
    if ($name -cne $PackageDirectoryName) {
        Add-ValidationFailure "Frontmatter name '$name' must match parent directory '$PackageDirectoryName'."
    }

    $description = Get-TopLevelScalar -Lines $frontmatter.Lines -Key 'description'
    if ([string]::IsNullOrWhiteSpace($description) -or -not $description.StartsWith('Use when', [StringComparison]::Ordinal)) {
        Add-ValidationFailure "Frontmatter description must be non-empty and begin with 'Use when'."
    }

    if ((Get-MetadataVersion -Lines $frontmatter.Lines) -cne '3.0.1') {
        Add-ValidationFailure "Frontmatter metadata version must equal '3.0.1'."
    }
}

function Test-PackageLocalReferences {
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][string]$PackageRoot
    )

    $packagePrefix = [IO.Path]::GetFullPath($PackageRoot).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $referencePaths = [regex]::Matches($Content, '(?<![\w./-])(references/[A-Za-z0-9._/-]+)') |
        ForEach-Object { $_.Groups[1].Value } |
        Sort-Object -Unique

    foreach ($referencePath in $referencePaths) {
        $platformPath = $referencePath.Replace('/', [IO.Path]::DirectorySeparatorChar)
        $resolvedPath = [IO.Path]::GetFullPath((Join-Path $PackageRoot $platformPath))
        if (-not $resolvedPath.StartsWith($packagePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            Add-ValidationFailure "Reference escapes the canonical package: $referencePath"
        }
        elseif (-not (Test-Path -LiteralPath $resolvedPath -PathType Leaf)) {
            Add-ValidationFailure "Package-local reference does not resolve: $referencePath"
        }
    }
}

function Invoke-CanonicalPackageValidation {
    $testRoot = Split-Path -Parent $PSCommandPath
    $repositoryRoot = Split-Path -Parent $testRoot
    $packageName = 'glue-coding'
    $packageRoot = Join-Path $repositoryRoot $packageName
    $skillPath = Join-Path $packageRoot 'SKILL.md'

    $skillExists = Test-NonBlankFile -LiteralPath $skillPath -Label 'Canonical skill glue-coding/SKILL.md'
    if ($skillExists) {
        $skillContent = Get-Content -LiteralPath $skillPath -Raw
        Test-CanonicalFrontmatter -Content $skillContent -ExpectedName $packageName -PackageDirectoryName (Split-Path -Leaf $packageRoot)
        Test-PackageLocalReferences -Content $skillContent -PackageRoot $packageRoot
    }

    foreach ($fileName in @('dependency-evaluation.md', 'integration-patterns.md', 'security-patterns.md', 'mcp-integration.md', 'zh-CN.md')) {
        $referencePath = Join-Path $packageRoot "references/$fileName"
        [void](Test-NonBlankFile -LiteralPath $referencePath -Label "Runtime reference glue-coding/references/$fileName")
    }

    $legacySkillPath = Join-Path $repositoryRoot 'skill.md'
    if (Test-Path -LiteralPath $legacySkillPath) {
        Add-ValidationFailure "Root skill.md must not exist: $legacySkillPath"
    }
}

Invoke-CanonicalPackageValidation

if ($script:Failures.Count -gt 0) {
    Write-Host "Canonical package validation failed with $($script:Failures.Count) failure(s)." -ForegroundColor Red
    exit 1
}

Write-Host 'Canonical package validation passed.' -ForegroundColor Green
exit 0
