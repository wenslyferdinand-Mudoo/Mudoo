# ============================================================
# MUDOO CODE HEALTH — Maintain code quality automatically
# Safe to run multiple times (idempotent)
# ============================================================

$ErrorActionPreference = 'Continue'
$StartTime = Get-Date
$LogFile = "$PSScriptRoot\logs\mudoo_code_health.log"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    Write-Host $line -ForegroundColor $(if ($Level -eq 'ERROR') {'Red'} elseif ($Level -eq 'WARN') {'Yellow'} elseif ($Level -eq 'OK') {'Green'} else {'Cyan'})
    Add-Content -Path $LogFile -Value $line
}

New-Item -ItemType Directory -Force -Path "$PSScriptRoot\logs" | Out-Null
Write-Log "=== mudoo_code_health START ==="

Push-Location "$PSScriptRoot\..\.."

# --- STEP 1: Initial analyze ---
Write-Log "Step 1/3: flutter analyze (before fixes)..."
$before = & flutter analyze 2>&1
$issuesBefore = ($before | Select-String -Pattern "issue").Count
Write-Log "Issues before: $issuesBefore"

# --- STEP 2: dart fix --apply ---
Write-Log "Step 2/3: dart fix --apply..."
$fixResult = & dart fix --apply 2>&1
$fixResult | ForEach-Object { Write-Log $_ }
Write-Log "dart fix: applied"

# --- STEP 3: Re-analyze ---
Write-Log "Step 3/3: flutter analyze (after fixes)..."
$after = & flutter analyze 2>&1
$issuesAfter = ($after | Select-String -Pattern "issue").Count
$fixed = $issuesBefore - $issuesAfter

Pop-Location

# --- SUMMARY ---
$duration = (Get-Date) - $StartTime
$durationStr = "$([math]::Round($duration.TotalSeconds, 1))s"
Write-Log "Issues before: $issuesBefore | After: $issuesAfter | Fixed: $fixed" 'OK'
Write-Log "Duration: $durationStr | Result: SUCCESS"
Write-Log "=== mudoo_code_health END ==="

Write-Host ""
Write-Host "📊 Code health report: $fixed issues fixed, $issuesAfter remaining ($durationStr)" -ForegroundColor Green
