param(
    [Parameter(Mandatory=$false)]
    [switch]$Docker = $false,
    [Parameter(Mandatory=$false)]
    [switch]$Prod = $false
)

$ErrorActionPreference = "Stop"

Write-Host "=== Clinique Chat: Project Setup ===" -ForegroundColor Cyan

# ── Step 1: Flutter dependencies ──
Write-Host "[1/5] Installing Flutter dependencies..." -ForegroundColor Cyan
flutter pub get
if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }

# ── Step 2: Generate localization ──
Write-Host "[2/5] Generating localization..." -ForegroundColor Cyan
flutter gen-l10n
if ($LASTEXITCODE -ne 0) { throw "flutter gen-l10n failed" }

# ── Step 3: Run analyzer ──
Write-Host "[3/5] Running analyzer..." -ForegroundColor Cyan
flutter analyze
if ($LASTEXITCODE -ne 0) { throw "flutter analyze found issues" }

# ── Step 4: Database setup ──
if ($Docker) {
    $dockerCmd = Get-Command docker -ErrorAction SilentlyContinue
    if (-not $dockerCmd) {
        Write-Host "[4/5] WARNING: Docker not found. Install Docker Desktop first:" -ForegroundColor Yellow
        Write-Host "  https://docs.docker.com/desktop/setup/install/windows-install/" -ForegroundColor Gray
        Write-Host "  Then run supabase_schema.sql manually in SQL Editor" -ForegroundColor Yellow
    } else {
        Write-Host "[4/5] Starting Docker Supabase stack..." -ForegroundColor Cyan
        $ErrorActionPreference = "Continue"
        docker compose up -d 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Host "  Docker compose failed. Run manually: docker compose up -d" -ForegroundColor Yellow
        } else {
            Write-Host "Supabase Studio: http://localhost:8000" -ForegroundColor Green
        }
        $ErrorActionPreference = "Stop"
    }
} else {
    Write-Host "[4/5] DATABASE SETUP (manual):" -ForegroundColor Cyan
    Write-Host "  Open supabase_schema.sql and execute in Supabase SQL Editor" -ForegroundColor Yellow
}

# ── Step 5: Production overrides ──
if ($Prod) {
    Write-Host "[5/5] Applying production config..." -ForegroundColor Cyan
    if (Test-Path ".env") {
        $envContent = Get-Content ".env" -Raw
        $envContent = $envContent -replace "DISABLE_SIGNUP=false", "DISABLE_SIGNUP=true"
        Set-Content ".env" -Value $envContent
        Write-Host "  DISABLE_SIGNUP set to true" -ForegroundColor Green
    } else {
        Write-Host "  .env not found. Copy .env.example to .env and edit manually." -ForegroundColor Yellow
    }
}

Write-Host "=== Setup Complete ===" -ForegroundColor Green
Write-Host "Run: flutter run -d chrome" -ForegroundColor Gray
