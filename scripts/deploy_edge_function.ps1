param(
    [Parameter(Mandatory=$false)]
    [string]$ProjectRef = "iqymmaevavzbvvalwlay",
    [Parameter(Mandatory=$false)]
    [switch]$SkipLink = $false
)

$ErrorActionPreference = "Stop"

Write-Host "=== Deploy Edge Function: send-push ===" -ForegroundColor Cyan

# Check if Supabase CLI is installed
$supabase = Get-Command supabase -ErrorAction SilentlyContinue
if (-not $supabase) {
    Write-Host "ERROR: Supabase CLI not found. Install with:" -ForegroundColor Red
    Write-Host "  npm install -g supabase" -ForegroundColor Gray
    exit 1
}

# Check FCM_SERVER_KEY is set
Write-Host "Make sure FCM_SERVER_KEY secret is set in Supabase Dashboard:" -ForegroundColor Yellow
Write-Host "  supabase secrets set FCM_SERVER_KEY=your_fcm_key --project-ref $ProjectRef" -ForegroundColor Gray

# Link project if needed
if (-not $SkipLink) {
    Write-Host "[1/3] Linking project..."
    supabase link --project-ref $ProjectRef
    if ($LASTEXITCODE -ne 0) { throw "Link failed" }
}

Write-Host "[2/3] Deploying function..."
supabase functions deploy send-push --project-ref $ProjectRef --no-verify-jwt
if ($LASTEXITCODE -ne 0) { throw "Deploy failed" }

Write-Host "[3/3] Creating Database Webhook..."
Write-Host "Run this SQL in Supabase SQL Editor to create the webhook:" -ForegroundColor Yellow
Write-Host @"

-- Create webhook to trigger Edge Function on notification INSERT
select supabase_functions.http_request(
  url => 'https://$ProjectRef.functions.supabase.co/send-push',
  method => 'POST',
  headers => '{"Content-Type": "application/json", "Authorization": "Bearer ${env:SUPABASE_ANON_KEY}"}'::jsonb,
  body => jsonb_build_object(
    'user_id', NEW.user_id,
    'title', NEW.title,
    'body', NEW.body,
    'type', NEW.type,
    'ref_id', NEW.ref_id
  )
);
"@ -ForegroundColor Gray

Write-Host "=== Done ===" -ForegroundColor Green
Write-Host "Verify: https://supabase.com/dashboard/project/$ProjectRef/edge-functions" -ForegroundColor Gray
