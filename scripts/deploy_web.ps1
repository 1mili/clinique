param(
    [Parameter(Mandatory=$true)]
    [string]$HostingDir,
    [Parameter(Mandatory=$false)]
    [switch]$SkipBuild = $false
)

$ErrorActionPreference = "Stop"

if (-not $SkipBuild) {
    & "$PSScriptRoot\build_web.ps1" -Mode release
    if ($LASTEXITCODE -ne 0) { throw "Web build failed" }
}

Write-Host "=== Deploying web build to $HostingDir ===" -ForegroundColor Cyan

$source = "build/web"
if (-not (Test-Path $source)) {
    throw "Build directory not found: $source. Run build_web.ps1 first."
}

# Ensure target exists
if (-not (Test-Path $HostingDir)) {
    New-Item -ItemType Directory -Force -Path $HostingDir | Out-Null
}

# Copy files
Copy-Item -Path "$source\*" -Destination $HostingDir -Recurse -Force

Write-Host "=== Deploy complete: $HostingDir ===" -ForegroundColor Green
Write-Host "Serve with: npx serve $HostingDir" -ForegroundColor Gray
