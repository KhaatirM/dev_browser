#Requires -Version 5.1
<#
.SYNOPSIS
  CDP smoke test using stock Chrome (no Node required).

.DESCRIPTION
  Verifies /json/version, /json/list, and /json/new (PUT).
  Start Chrome first:
    Start-Process chrome.exe -ArgumentList '--remote-debugging-port=9222','--user-data-dir=$env:TEMP\devbrowser-cdp-test','about:blank'

.PARAMETER Port
  Remote debugging port (default 9222)
#>
param([int]$Port = 9222)

$ErrorActionPreference = "Stop"
$base = "http://127.0.0.1:$Port"

Write-Host "CDP smoke on port $Port ..." -ForegroundColor Cyan

$version = Invoke-RestMethod "$base/json/version"
if (-not $version."Protocol-Version") {
    throw "Missing Protocol-Version - is Chrome running with --remote-debugging-port?"
}
Write-Host "Browser:  $($version.Browser)"
Write-Host "Protocol: $($version.'Protocol-Version')"

$targets = Invoke-RestMethod "$base/json/list"
Write-Host "Targets:  $($targets.Count)"

$newTarget = Invoke-RestMethod -Method Put "$base/json/new?https://example.com"
if (-not $newTarget.webSocketDebuggerUrl) {
    throw "New target missing webSocketDebuggerUrl"
}
Write-Host "Opened:   $($newTarget.url)"
Write-Host "WebSocket: $($newTarget.webSocketDebuggerUrl)"

Write-Host "CDP smoke: PASS" -ForegroundColor Green
