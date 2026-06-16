#Requires -Version 5.1
<#
.SYNOPSIS
  Start Chrome in CDP debug mode (same flags Dev Browser will use).

.PARAMETER Port
  Remote debugging port (default 9222)

.PARAMETER Url
  Initial page to open (default about:blank)

.EXAMPLE
  .\engine\scripts\launch-chrome-debug.ps1
  .\engine\scripts\launch-chrome-debug.ps1 -Url "https://example.com"
#>
param(
    [int]$Port = 9222,
    [string]$Url = "about:blank",
    [string]$Chrome = "${env:ProgramFiles}\Google\Chrome\Application\chrome.exe",
    [string]$UserDataDir = "$env:TEMP\devbrowser-cdp-test"
)

if (-not (Test-Path $Chrome)) {
    throw "Chrome not found: $Chrome"
}

Start-Process -FilePath $Chrome -ArgumentList @(
    "--remote-debugging-port=$Port",
    "--user-data-dir=$UserDataDir",
    "--no-first-run",
    "--no-default-browser-check",
    $Url
)

Write-Host "Chrome started on CDP port $Port"
Write-Host "Profile: $UserDataDir"
Write-Host ""
Write-Host "Test:  Invoke-RestMethod http://127.0.0.1:$Port/json/version"
Write-Host "Open:  Invoke-RestMethod -Method Put `"http://127.0.0.1:$Port/json/new?https://example.com`""
