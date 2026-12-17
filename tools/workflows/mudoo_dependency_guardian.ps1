# ============================================================
# MUDOO DEPENDENCY GUARDIAN — Report on dependencies (read-only)
# Safe to run multiple times (idempotent)
# ============================================================

$ErrorActionPreference = 'Continue'
$StartTime = Get-Date
$LogFile = "$PSScriptRoot\logs\mudoo_dependency_guardian.log"
$ReportFile = "$PSScriptRoot\logs\dependency_report.md"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    Write-Host $line -ForegroundColor $(if ($Level -eq 'ERROR') {'Red'} elseif ($Level -eq 'WARN') {'Yellow'} elseif ($Level -eq 'OK') {'Green'} else {'Cyan'})
    Add-Content -Path $LogFile -Value $line
}

New-Item -ItemType Directory -Force -Path "$PSScriptRoot\logs" | Out-Null
Write-Log "=== mudoo_dependency_guardian START ==="

Push-Location "$PSScriptRoot\..\.."

# --- flutter pub outdated ---
Write-Log "Running flutter pub outdated..."
$outdated = & flutter pub outdated 2>&1
$outdatedText = $outdated -join "`n"

# --- flutter pub deps ---
Write-Log "Running flutter pub deps..."
$deps = & flutter pub deps 2>&1
$depsText = $deps -join "`n"

Pop-Location

# --- Count outdated ---
$outdatedLines = $outdated | Where-Object { $_ -match '^\s+\w' -and $_ -notmatch 'Package|No dependencies' }
$outdatedCount = $outdatedLines.Count
Write-Log "Outdated packages: $outdatedCount"

# --- Write Markdown report ---
$reportDate = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$report = @"
# Mudoo Dependency Report
*Generated: $reportDate*

## Outdated Packages ($outdatedCount)

\`\`\`
$outdatedText
\`\`\`

## Dependency Tree

\`\`\`
$depsText
\`\`\`
"@

Set-Content -Path $ReportFile -Value $report
Write-Log "Report written to: $ReportFile" 'OK'

# --- SUMMARY ---
$duration = (Get-Date) - $StartTime
$durationStr = "$([math]::Round($duration.TotalSeconds, 1))s"
if ($outdatedCount -gt 20) {
    Write-Log "Many outdated packages ($outdatedCount) — review recommended" 'WARN'
} else {
    Write-Log "Dependency check complete" 'OK'
}
Write-Log "Duration: $durationStr | Result: SUCCESS"
Write-Log "=== mudoo_dependency_guardian END ==="

Write-Host ""
Write-Host "📦 Dependency report: $outdatedCount outdated packages. See $ReportFile ($durationStr)" -ForegroundColor Green
