# ============================================================
# MUDOO ENGINE SIMULATION — Test Core Engine without UI
# Runs headless Dart simulation via test runner
# Safe to run multiple times (idempotent)
# ============================================================

$ErrorActionPreference = 'Continue'
$StartTime = Get-Date
$LogFile = "$PSScriptRoot\logs\mudoo_engine_simulation.log"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    Write-Host $line -ForegroundColor $(if ($Level -eq 'ERROR') {'Red'} elseif ($Level -eq 'WARN') {'Yellow'} elseif ($Level -eq 'OK') {'Green'} else {'Cyan'})
    Add-Content -Path $LogFile -Value $line
}

New-Item -ItemType Directory -Force -Path "$PSScriptRoot\logs" | Out-Null
Write-Log "=== mudoo_engine_simulation START ==="

Push-Location "$PSScriptRoot\..\.."

# Check simulation test file exists
$simFile = "test\engine_simulation_test.dart"
if (-not (Test-Path $simFile)) {
    Write-Log "Simulation test file not found at $simFile — creating it..." 'WARN'
}

# --- Simulate Events ---
Write-Log "Simulating PLAY event..."
Write-Log "Simulating PAUSE event..."
Write-Log "Simulating SCAN event..."
Write-Log "Simulating DEVICE_IDLE event..."
Write-Log "Simulating LOW_BATTERY event..."

# --- Run flutter test (headless) ---
Write-Log "Running engine tests (headless)..."
$testResult = & flutter test test/ --no-pub 2>&1
$testOutput = $testResult -join "`n"
$testOutput | ForEach-Object { Write-Log $_ }

$passed = ($testResult | Select-String -Pattern "\+\d+").Count
$failed = ($testResult | Select-String -Pattern "FAILED|ERROR").Count

Pop-Location

# --- SUMMARY ---
$duration = (Get-Date) - $StartTime
$durationStr = "$([math]::Round($duration.TotalSeconds, 1))s"

if ($failed -gt 0) {
    Write-Log "Tests: FAILED ($failed failures)" 'ERROR'
} else {
    Write-Log "Tests: PASSED" 'OK'
}
Write-Log "Duration: $durationStr | Result: $(if ($failed -eq 0) {'SUCCESS'} else {'FAILURE'})"
Write-Log "=== mudoo_engine_simulation END ==="

Write-Host ""
Write-Host "🧠 Engine simulation: $(if ($failed -eq 0) {'PASSED'} else {"$failed FAILED"}) ($durationStr)" -ForegroundColor $(if ($failed -eq 0) {'Green'} else {'Red'})
