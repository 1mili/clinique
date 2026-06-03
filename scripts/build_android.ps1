param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("debug", "release")]
    [string]$Mode = "release",
    [Parameter(Mandatory=$false)]
    [switch]$AppBundle = $false
)

$ErrorActionPreference = "Stop"

Write-Host "=== Clinique Chat: Android Build ($Mode) ===" -ForegroundColor Cyan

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

# 4. Build Android
Write-Host "[4/4] Building Android..." -ForegroundColor Yellow
$modeFlag = if ($Mode -eq "release") { "--release" } else { "--debug" }
if ($AppBundle) {
    flutter build appbundle $modeFlag
} else {
    flutter build apk $modeFlag
}
if ($LASTEXITCODE -ne 0) { throw "flutter build android failed" }

Write-Host "=== Build complete ===" -ForegroundColor Green
