#Requires -Version 5.1
<#
.SYNOPSIS
  Fetch Chromium with SSL revocation workaround for Windows offline OCSP.

.DESCRIPTION
  Some networks fail Invoke-WebRequest with CRYPT_E_REVOCATION_OFFLINE.
  This script pre-bootstraps the CIPD client via curl and runs fetch.
#>
param(
    [string]$OutputDir = "C:\src\devbrowser_chromium",
    [string]$DepotToolsDir = "C:\src\depot_tools"
)

$ErrorActionPreference = "Stop"
$env:Path = "$DepotToolsDir;C:\src\node;$env:Path"

function Bootstrap-CipdClient {
    $cipdExe = Join-Path $DepotToolsDir ".cipd_client.exe"
    $versionFile = Join-Path $DepotToolsDir "cipd_client_version"
    $version = (Get-Content $versionFile).Trim()
    $url = "https://chrome-infra-packages.appspot.com/client?platform=windows-amd64&version=$version"
    $digestsFile = "$versionFile.digests"
    $expected = (Select-String -Path $digestsFile -Pattern "^windows-amd64\s+sha256\s+([0-9a-f]+)$").Matches[0].Groups[1].Value

    if ((Test-Path $cipdExe) -and ((Get-FileHash $cipdExe -Algorithm SHA256).Hash.ToLower() -eq $expected)) {
        Write-Host "CIPD client OK"
        return
    }

    Write-Host "Bootstrapping CIPD client via curl..."
    $tmp = "$cipdExe.tmp"
    Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    & curl.exe --ssl-no-revoke -L -o $tmp $url
    $actual = (Get-FileHash $tmp -Algorithm SHA256).Hash.ToLower()
    if ($actual -ne $expected) {
        throw "CIPD hash mismatch: $actual != $expected"
    }
    Move-Item $tmp $cipdExe -Force
    Write-Host "CIPD client installed"
}

Write-Host "== Dev Browser: fetch Chromium (network fix) ==" -ForegroundColor Cyan
Bootstrap-CipdClient

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

Push-Location $OutputDir
try {
    if (-not (Test-Path "src")) {
        Write-Host "Running fetch chromium (~10+ GB, may take hours)..."
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & fetch --nohooks chromium
        $fetchExit = $LASTEXITCODE
        $ErrorActionPreference = $prev
        if ($fetchExit -ne 0 -and -not (Test-Path "src")) {
            throw "fetch chromium failed with exit code $fetchExit"
        }
    } else {
        Write-Host "src/ exists - running gclient sync"
    }
    if (Test-Path "src") {
        Push-Location src
        $ErrorActionPreference = "Continue"
        gclient runhooks
        if ($LASTEXITCODE -ne 0) { throw "gclient runhooks failed" }
        gclient sync -D
        if ($LASTEXITCODE -ne 0) { throw "gclient sync failed" }
        Pop-Location
    } else {
        throw "Chromium src/ was not created. Check network and retry."
    }
} finally {
    Pop-Location
}

Write-Host "Fetch complete." -ForegroundColor Green
