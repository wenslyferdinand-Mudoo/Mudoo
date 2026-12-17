# ============================================================
# MUDOO DEV PIPELINE — Stabilize Flutter environment
# Safe to run multiple times (idempotent)
# ============================================================

param(
    [switch]$SkipFormat = $false,
    [switch]$SkipRun = $false
)

$ErrorActionPreference = 'Stop'
$StartTime = Get-Date
$LogFile = "$PSScriptRoot\logs\mudoo_dev_pipeline.log"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    Write-Host $line -ForegroundColor $(if ($Level -eq 'ERROR') {'Red'} elseif ($Level -eq 'WARN') {'Yellow'} else {'Cyan'})
    Add-Content -Path $LogFile -Value $line
}

function Exit-WithLog {
    param([string]$Message, [int]$Code = 1)
    Write-Log $Message 'ERROR'
    $duration = (Get-Date) - $StartTime
    Write-Log "Duration: $($duration.TotalSeconds)s | Result: FAILURE"
    exit $Code
}

# Ensure logs directory
New-Item -ItemType Directory -Force -Path "$PSScriptRoot\logs" | Out-Null
Write-Log "=== mudoo_dev_pipeline START ==="

# --- PREFLIGHT CHECKS ---
Write-Log "Preflight: checking pubspec.lock..."
if (-not (Test-Path "$PSScriptRoot\..\..\pubspec.lock")) {
    Exit-WithLog "pubspec.lock missing — run flutter pub get first"
}

Write-Log "Preflight: checking pubspec.yaml..."
if (-not (Test-Path "$PSScriptRoot\..\..\pubspec.yaml")) {
    Exit-WithLog "pubspec.yaml not found"
}

Write-Log "Preflight: checking assets..."
$assetsPath = "$PSScriptRoot\..\..\assets"
if (-not (Test-Path $assetsPath)) {
    Write-Log "assets/ folder not found — skipping asset check" 'WARN'
}

# --- STEP 1: flutter analyze ---
Write-Log "Step 1/5: flutter analyze..."
Push-Location "$PSScriptRoot\..\.."
$analyzeResult = & flutter analyze 2>&1
$analyzeOutput = $analyzeResult -join "`n"
if ($LASTEXITCODE -ne 0) {
    Write-Log $analyzeOutput 'ERROR'
    Pop-Location
    Exit-WithLog "flutter analyze found errors — stopping pipeline"
}
Write-Log "flutter analyze: clean"

# --- STEP 2: dart format ---
if (-not $SkipFormat) {
    Write-Log "Step 2/5: dart format..."
    & dart format . 2>&1 | ForEach-Object { Write-Log $_ }
    Write-Log "dart format: complete"
} else {
    Write-Log "Step 2/5: dart format SKIPPED"
}

# --- STEP 3: flutter clean ---
Write-Log "Step 3/5: flutter clean..."
& flutter clean 2>&1 | ForEach-Object { Write-Log $_ }

# --- STEP 4: flutter pub get ---
Write-Log "Step 4/5: flutter pub get..."
& flutter pub get 2>&1 | ForEach-Object { Write-Log $_ }
if ($LASTEXITCODE -ne 0) {
    Pop-Location
    Exit-WithLog "flutter pub get failed"
}

# --- STEP 5: build_runner (if .g.dart files detected) ---
$generatedFiles = Get-ChildItem -Path . -Filter "*.g.dart" -Recurse -ErrorAction SilentlyContinue
if ($generatedFiles.Count -gt 0) {
    Write-Log "Step 5/5: dart run build_runner build..."
    & dart run build_runner build --delete-conflicting-outputs 2>&1 | ForEach-Object { Write-Log $_ }
} else {
    Write-Log "Step 5/5: build_runner — no .g.dart files detected, skipping"
}

Pop-Location

# --- SUMMARY ---
$duration = (Get-Date) - $StartTime
$durationStr = "$([math]::Round($duration.TotalSeconds, 1))s"
Write-Log "Duration: $durationStr | Result: SUCCESS"
Write-Log "=== mudoo_dev_pipeline END ==="

Write-Host ""
Write-Host "✅ Mudoo environment ready ($durationStr)" -ForegroundColor Green
