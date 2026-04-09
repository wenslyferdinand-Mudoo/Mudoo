# ============================================================
# MUDOO WORKFLOW MASTER RUNNER
# Usage: .\run_workflow.ps1 <workflow_name>
# Usage: .\run_workflow.ps1 --all
# ============================================================

param(
    [string]$Workflow = "",
    [switch]$All = $false,
    [switch]$List = $false
)

$ScriptDir = $PSScriptRoot

$WorkflowMap = @{
    'mudoo_dev_pipeline'       = "$ScriptDir\mudoo_dev_pipeline.ps1"
    'mudoo_code_health'        = "$ScriptDir\mudoo_code_health.ps1"
    'mudoo_engine_simulation'  = "$ScriptDir\mudoo_engine_simulation.ps1"
    'mudoo_performance_guard'  = "$ScriptDir\mudoo_performance_guard.ps1"
    'mudoo_dependency_guardian'= "$ScriptDir\mudoo_dependency_guardian.ps1"
    'mudoo_ai_validation'      = "$ScriptDir\mudoo_ai_validation.ps1"
    'mudoo_analytics_test'     = "$ScriptDir\mudoo_analytics_test.ps1"
}

if ($List) {
    Write-Host ""
    Write-Host "Available Mudoo Workflows:" -ForegroundColor Cyan
    $WorkflowMap.Keys | Sort-Object | ForEach-Object {
        Write-Host "  - $_" -ForegroundColor White
    }
    Write-Host ""
    exit 0
}

function Invoke-Workflow {
    param([string]$Name)
    if ($WorkflowMap.ContainsKey($Name)) {
        Write-Host ""
        Write-Host "▶ Running: $Name" -ForegroundColor Cyan
        Write-Host ("─" * 60) -ForegroundColor DarkGray
        & $WorkflowMap[$Name]
        Write-Host ("─" * 60) -ForegroundColor DarkGray
    } else {
        Write-Host "Unknown workflow: $Name" -ForegroundColor Red
        Write-Host "Run with --list to see available workflows"
        exit 1
    }
}

if ($All) {
    $StartTime = Get-Date
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║     MUDOO WORKFLOW SYSTEM — FULL RUN         ║" -ForegroundColor Cyan
    Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Cyan

    $results = @{}
    foreach ($wf in $WorkflowMap.Keys | Sort-Object) {
        try {
            Invoke-Workflow $wf
            $results[$wf] = '✅ PASSED'
        } catch {
            $results[$wf] = "❌ FAILED: $_"
        }
    }

    $duration = (Get-Date) - $StartTime
    Write-Host ""
    Write-Host "═══ FINAL SUMMARY ════════════════════════════" -ForegroundColor Cyan
    foreach ($wf in $results.Keys | Sort-Object) {
        Write-Host "  $($results[$wf])  $wf"
    }
    Write-Host "Total time: $([math]::Round($duration.TotalSeconds, 1))s" -ForegroundColor Gray
    Write-Host ""

} elseif ($Workflow -ne "") {
    Invoke-Workflow $Workflow
} else {
    Write-Host ""
    Write-Host "Mudoo Workflow Runner" -ForegroundColor Cyan
    Write-Host "Usage:" -ForegroundColor White
    Write-Host "  .\run_workflow.ps1 mudoo_dev_pipeline"
    Write-Host "  .\run_workflow.ps1 --all"
    Write-Host "  .\run_workflow.ps1 --list"
    Write-Host ""
}
