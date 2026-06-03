param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("debug", "release")]
    [string]$Mode = "release"
)

$ErrorActionPreference = "Stop"

Write-Host "=== Clinique Chat: Windows Build ($Mode) ===" -ForegroundColor Cyan

# 1. Get dependencies
Write-Host "[1/4] Fetching dependencies..." -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }

# 2. Run analyzer
Write-Host "[2/4] Running analyzer..." -ForegroundColor Yellow
flutter analyze
if ($LASTEXITCODE -ne 0) { throw "flutter analyze failed" }

# 3. Generate localization
Write-Host "[3/4] Generating localization..." -ForegroundColor Yellow
flutter gen-l10n
if ($LASTEXITCODE -ne 0) { throw "flutter gen-l10n failed" }

# 4. Build Windows
Write-Host "[4/4] Building Windows..." -ForegroundColor Yellow
$modeFlag = if ($Mode -eq "release") { "--release" } else { "--debug" }
flutter build windows $modeFlag
if ($LASTEXITCODE -ne 0) { throw "flutter build windows failed" }

Write-Host "=== Build complete ===" -ForegroundColor Green
