#Requires -Version 5.1
<#
.SYNOPSIS
  Applies Dev Browser GN args and patches to a Chromium checkout.

.PARAMETER ChromiumSrc
  Path to chromium/src (e.g. C:\src\devbrowser_chromium\src)

.PARAMETER OutDir
  GN output directory name under src/ (default: DevBrowser)
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$ChromiumSrc,

    [string]$OutDir = "DevBrowser"
)

$ErrorActionPreference = "Stop"

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$ArgsFile = Join-Path $RepoRoot "engine\args.gn.devbrowser"
$PatchesDir = Join-Path $RepoRoot "engine\patches"
$OutPath = Join-Path $ChromiumSrc "out\$OutDir"

if (-not (Test-Path $ChromiumSrc)) {
    throw "Chromium src not found: $ChromiumSrc"
}

if (-not (Test-Path $ArgsFile)) {
    throw "args.gn.devbrowser not found: $ArgsFile"
}

Write-Host "== Dev Browser: apply config ==" -ForegroundColor Cyan
Write-Host "Chromium src: $ChromiumSrc"
Write-Host "Output dir:   out/$OutDir"

# Copy GN args
New-Item -ItemType Directory -Path $OutPath -Force | Out-Null
Copy-Item -Path $ArgsFile -Destination (Join-Path $OutPath "args.gn") -Force
Write-Host "Copied args.gn"

# Apply patches in order
$Patches = Get-ChildItem -Path $PatchesDir -Filter "*.patch" -ErrorAction SilentlyContinue | Sort-Object Name
if ($Patches.Count -eq 0) {
    Write-Host "No patches in engine/patches/ - skipping patch apply."
} else {
    Push-Location $ChromiumSrc
    try {
        foreach ($patch in $Patches) {
            Write-Host "Applying $($patch.Name) ..."
            git apply --check $patch.FullName 2>$null
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "Patch may already be applied or context mismatch: $($patch.Name)"
                git apply --reverse --check $patch.FullName 2>$null
                if ($LASTEXITCODE -eq 0) {
                    Write-Host "  (already applied, skipping)"
                    continue
                }
            }
            git apply $patch.FullName
            if ($LASTEXITCODE -ne 0) {
                throw "Failed to apply $($patch.Name)"
            }
        }
    } finally {
        Pop-Location
    }
}

# Generate ninja files if gn is available
$env:Path = "C:\src\depot_tools;$env:Path"
if (Get-Command gn -ErrorAction SilentlyContinue) {
    Push-Location $ChromiumSrc
    try {
        Write-Host "Running gn gen out/$OutDir ..."
        gn gen "out/$OutDir"
    } finally {
        Pop-Location
    }
} else {
    Write-Host "gn not found - run manually: cd $ChromiumSrc && gn gen out/$OutDir"
}

Write-Host "Done." -ForegroundColor Green
