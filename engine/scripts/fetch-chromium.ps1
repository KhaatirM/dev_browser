#Requires -Version 5.1
<#
.SYNOPSIS
  Fetches a Chromium source checkout for Dev Browser engine work.

.DESCRIPTION
  Clones depot_tools if missing, then runs `fetch chromium` into a sibling
  directory of this repo (default: C:\src\devbrowser_chromium).

.PARAMETER OutputDir
  Directory for the gclient root (contains src/).

.EXAMPLE
  .\engine\scripts\fetch-chromium.ps1
  .\engine\scripts\fetch-chromium.ps1 -OutputDir D:\chromium\devbrowser
#>
param(
    [string]$OutputDir = "C:\src\devbrowser_chromium",
    [string]$DepotToolsDir = "C:\src\depot_tools"
)

$ErrorActionPreference = "Stop"

function Test-Command($Name) {
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

Write-Host "== Dev Browser: fetch Chromium ==" -ForegroundColor Cyan

if (-not (Test-Path $DepotToolsDir)) {
    Write-Host "Cloning depot_tools to $DepotToolsDir ..."
    $parent = Split-Path $DepotToolsDir -Parent
    if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    git clone https://chromium.googlesource.com/chromium/tools/depot_tools.git $DepotToolsDir
}

$env:Path = "$DepotToolsDir;$env:Path"

if (-not (Test-Command "fetch")) {
    throw "depot_tools not on PATH. Add $DepotToolsDir to your user PATH and open a new terminal."
}

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

Push-Location $OutputDir
try {
    if (-not (Test-Path "src")) {
        Write-Host "Running fetch chromium in $OutputDir (this downloads ~10+ GB) ..."
        fetch --nohooks chromium
    } else {
        Write-Host "src/ already exists - skipping fetch. Run gclient sync to update."
    }

    if (Test-Path "src") {
        Push-Location src
        Write-Host "Running gclient runhooks ..."
        gclient runhooks
        Write-Host "Running gclient sync ..."
        gclient sync -D
        Pop-Location
    }
} finally {
    Pop-Location
}

Write-Host ""
Write-Host "Next steps:" -ForegroundColor Green
Write-Host "  1. .\engine\scripts\apply-config.ps1 -ChromiumSrc `"$OutputDir\src`""
Write-Host "  2. cd $OutputDir\src"
Write-Host "  3. autoninja -C out/DevBrowser content_shell   # smoke test"
Write-Host "  4. autoninja -C out/DevBrowser chrome          # full browser"
