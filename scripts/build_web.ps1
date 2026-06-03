param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("debug", "release")]
    [string]$Mode = "release",
    [Parameter(Mandatory=$false)]
    [string]$OutputDir = "build/web"
)

$ErrorActionPreference = "Stop"

Write-Host "=== Clinique Chat: Web Build ($Mode) ===" -ForegroundColor Cyan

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

# 4. Build web
Write-Host "[4/4] Building web..." -ForegroundColor Yellow
$modeFlag = if ($Mode -eq "release") { "--release" } else { "--debug" }
flutter build web $modeFlag --no-tree-shake-icons
if ($LASTEXITCODE -ne 0) { throw "flutter build web failed" }

Write-Host "=== Build complete: $OutputDir ===" -ForegroundColor Green
