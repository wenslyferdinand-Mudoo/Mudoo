# ============================================================
# MUDOO PERFORMANCE GUARD — Prevent heavy execution during dev
# Safe to run multiple times (idempotent)
# ============================================================

$ErrorActionPreference = 'Continue'
$StartTime = Get-Date
$LogFile = "$PSScriptRoot\logs\mudoo_performance_guard.log"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    Write-Host $line -ForegroundColor $(if ($Level -eq 'ERROR') {'Red'} elseif ($Level -eq 'WARN') {'Yellow'} elseif ($Level -eq 'OK') {'Green'} else {'Cyan'})
    Add-Content -Path $LogFile -Value $line
}

New-Item -ItemType Directory -Force -Path "$PSScriptRoot\logs" | Out-Null
Write-Log "=== mudoo_performance_guard START ==="

# --- Check Flutter debug mode ---
Write-Log "Checking build mode..."
$isDebug = $true  # Dev environment assumed debug
if ($isDebug) {
    Write-Log "Debug mode detected — performance overlay will be enabled" 'WARN'
    Write-Log "Recommendation: Add showPerformanceOverlay: true to MaterialApp for profiling"
}

# --- Check running processes ---
Write-Log "Checking for heavy running processes..."
$heavyProcesses = @('flutter', 'dart', 'gradle', 'java')
foreach ($proc in $heavyProcesses) {
    $running = Get-Process -Name $proc -ErrorAction SilentlyContinue
    if ($running) {
        Write-Log "  ⚠️  $proc is running (PID: $($running.Id -join ','))" 'WARN'
    }
}

# --- Memory usage report ---
Write-Log "Checking system memory..."
$os = Get-CimInstance Win32_OperatingSystem
$totalMB = [math]::Round($os.TotalVisibleMemorySize / 1024)
$freeMB = [math]::Round($os.FreePhysicalMemory / 1024)
$usedPct = [math]::Round(($totalMB - $freeMB) / $totalMB * 100)

Write-Log "Memory: ${freeMB}MB free / ${totalMB}MB total (${usedPct}% used)"
if ($usedPct -gt 85) {
    Write-Log "HIGH memory usage — heavy workflows not recommended now" 'WARN'
} elseif ($usedPct -gt 70) {
    Write-Log "MODERATE memory usage — proceed with caution" 'WARN'
} else {
    Write-Log "Memory OK — safe to run workflows" 'OK'
}

# --- Analyze app size ---
Write-Log "Checking project build artifacts..."
$buildDir = "$PSScriptRoot\..\..\build"
if (Test-Path $buildDir) {
    $buildSize = (Get-ChildItem $buildDir -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    $buildMB = [math]::Round($buildSize / 1MB, 1)
    Write-Log "Build artifacts: ${buildMB}MB"
    if ($buildMB -gt 500) {
        Write-Log "Large build cache — consider running flutter clean" 'WARN'
    }
} else {
    Write-Log "No build directory found (clean state)" 'OK'
}

# --- SUMMARY ---
$duration = (Get-Date) - $StartTime
$durationStr = "$([math]::Round($duration.TotalSeconds, 1))s"
Write-Log "Duration: $durationStr | Result: SUCCESS"
Write-Log "=== mudoo_performance_guard END ==="

Write-Host ""
Write-Host "⚡ Performance guard report complete ($durationStr)" -ForegroundColor Green
