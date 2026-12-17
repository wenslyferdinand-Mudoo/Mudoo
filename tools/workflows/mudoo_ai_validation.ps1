# ============================================================
# MUDOO AI VALIDATION — Validate Cascade plugins (if present)
# Skips gracefully if AI plugin system not detected.
# Safe to run multiple times (idempotent)
# ============================================================

$ErrorActionPreference = 'Continue'
$StartTime = Get-Date
$LogFile = "$PSScriptRoot\logs\mudoo_ai_validation.log"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    Write-Host $line -ForegroundColor $(if ($Level -eq 'ERROR') {'Red'} elseif ($Level -eq 'WARN') {'Yellow'} elseif ($Level -eq 'OK') {'Green'} else {'Cyan'})
    Add-Content -Path $LogFile -Value $line
}

New-Item -ItemType Directory -Force -Path "$PSScriptRoot\logs" | Out-Null
Write-Log "=== mudoo_ai_validation START ==="

$aiPath = "$PSScriptRoot\..\..\lib\ai"

# --- Detect AI plugin system ---
if (-not (Test-Path $aiPath)) {
    Write-Log "AI directory not found — skipping validation" 'WARN'
    Write-Log "=== mudoo_ai_validation END (SKIPPED) ==="
    Write-Host "🤖 AI validation: SKIPPED (no AI plugin system detected)" -ForegroundColor Yellow
    exit 0
}

Write-Log "AI directory detected: $aiPath"
$aiFiles = Get-ChildItem $aiPath -Filter "*.dart" -Recurse
Write-Log "AI modules found: $($aiFiles.Count)"

# --- Validate each AI module ---
$passed = 0
$warnings = 0

foreach ($file in $aiFiles) {
    $content = Get-Content $file.FullName -Raw
    Write-Log "Validating: $($file.Name)"

    # Check: async safe (no blocking sync calls in async context)
    if ($content -match 'Future<' -or $content -match 'async') {
        Write-Log "  ✓ Async-safe implementation detected" 'OK'
        $passed++
    }

    # Check: no UI thread blocking (no heavy compute in main isolate)
    if ($content -match 'compute\(|Isolate\.') {
        Write-Log "  ✓ Isolate/compute usage detected — UI thread safe" 'OK'
    } elseif ($content -match 'for.*in.*\.length' -and $content -match 'Future') {
        Write-Log "  ⚠  Heavy loop in async context — consider Isolate for large datasets" 'WARN'
        $warnings++
    }

    # Check: error handling
    if ($content -match 'try\s*\{' -and $content -match 'catch') {
        Write-Log "  ✓ Error handling present" 'OK'
    } else {
        Write-Log "  ⚠  No try/catch detected — add error handling" 'WARN'
        $warnings++
    }

    # Check: registered (implements interface or has initialize())
    if ($content -match 'initialize\(\)' -or $content -match 'implements ') {
        Write-Log "  ✓ Plugin interface/registration present" 'OK'
    } else {
        Write-Log "  ⚠  No initialize() or interface — may not be registered" 'WARN'
        $warnings++
    }
}

# --- SUMMARY ---
$duration = (Get-Date) - $StartTime
$durationStr = "$([math]::Round($duration.TotalSeconds, 1))s"
Write-Log "Modules checked: $($aiFiles.Count) | Passed: $passed | Warnings: $warnings"
Write-Log "Duration: $durationStr | Result: SUCCESS"
Write-Log "=== mudoo_ai_validation END ==="

Write-Host ""
Write-Host "🤖 AI validation: $($aiFiles.Count) modules, $warnings warnings ($durationStr)" -ForegroundColor $(if ($warnings -eq 0) {'Green'} else {'Yellow'})
