#Requires -Version 5.1
<#
.SYNOPSIS
  Install small Dev Browser prerequisites (run on stable Wi-Fi).

.DESCRIPTION
  Installs: depot_tools, Node.js LTS, Rust.
  Does NOT fetch Chromium (use fetch-chromium.ps1 for that).

.EXAMPLE
  .\engine\scripts\install-prerequisites.ps1
#>
$ErrorActionPreference = "Stop"

$DepotToolsDir = "C:\src\depot_tools"
$NodeMsi = "$env:TEMP\node-lts.msi"
$Rustup = "$env:TEMP\rustup-init.exe"

function Test-ValidFile($Path, [long]$MinBytes) {
    if (-not (Test-Path $Path)) { return $false }
    $len = (Get-Item $Path).Length
    if ($len -lt $MinBytes) {
        Write-Warning "File too small ($len bytes): $Path"
        return $false
    }
    $head = Get-Content $Path -TotalCount 1 -ErrorAction SilentlyContinue
    if ($head -match "<!DOCTYPE|<html") {
        Write-Warning "File is HTML, not a binary installer: $Path"
        return $false
    }
    return $true
}

function Invoke-Download($Url, $OutFile, [long]$MinBytes) {
    Remove-Item $OutFile -Force -ErrorAction SilentlyContinue
    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
        & curl.exe -L -o $OutFile $Url
    } else {
        Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing
    }
    if (-not (Test-ValidFile $OutFile $MinBytes)) {
        throw "Download failed: $Url"
    }
}

Write-Host "== Dev Browser: install prerequisites ==" -ForegroundColor Cyan

# depot_tools
if (-not (Test-Path "$DepotToolsDir\fetch.bat")) {
    if (-not (Test-Path "C:\src")) { New-Item -ItemType Directory -Path "C:\src" -Force | Out-Null }
    Write-Host "Cloning depot_tools..."
    git clone https://chromium.googlesource.com/chromium/tools/depot_tools.git $DepotToolsDir
} else {
    Write-Host "depot_tools: already installed"
}

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -notlike "*$DepotToolsDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$DepotToolsDir;$userPath", "User")
    Write-Host "Added depot_tools to user PATH (open a new terminal to use)"
}

# Node.js LTS
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "Downloading Node.js LTS..."
    Invoke-Download "https://nodejs.org/dist/v22.16.0/node-v22.16.0-x64.msi" $NodeMsi 10MB
    Write-Host "Installing Node.js..."
    Start-Process msiexec.exe -ArgumentList "/i", $NodeMsi, "/qn", "/norestart" -Wait
    Write-Host "Node.js installed. Open a new terminal and run: node --version"
} else {
    Write-Host "Node.js: already installed ($(node --version))"
}

# Rust
if (-not (Get-Command rustc -ErrorAction SilentlyContinue)) {
    Write-Host "Downloading rustup..."
    Invoke-Download "https://win.rustup.rs/x86_64" $Rustup 5MB
    Write-Host "Installing Rust..."
    & $Rustup -y --default-toolchain stable
    Write-Host "Rust installed. Open a new terminal and run: rustc --version"
} else {
    Write-Host "Rust: already installed ($(rustc --version))"
}

Write-Host ""
Write-Host "Done." -ForegroundColor Green
Write-Host "Next (large download): .\engine\scripts\fetch-chromium.ps1"
