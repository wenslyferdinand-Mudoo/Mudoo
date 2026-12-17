# ============================================================
# Mudoo -- Assigner toutes les issues au GitHub Project
# Usage: .\docs\assign-issues-to-project.ps1
# Prerequis: gh auth refresh -s project fait au prealable
# ============================================================

$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
$OWNER = "wenslyferdinand-Mudoo"
$REPO  = "$OWNER/Mudoo"
$PROJECT_NUMBER = 1

Write-Host "`n== Recuperation du projet ==" -ForegroundColor Cyan

# Recuperer le node ID du projet
$projectData = gh project list --owner $OWNER --format json 2>&1 | ConvertFrom-Json
$project = $projectData.projects | Where-Object { $_.number -eq $PROJECT_NUMBER }

if (-not $project) {
    Write-Host "ERREUR: Projet #$PROJECT_NUMBER non trouve." -ForegroundColor Red
    Write-Host "Projets disponibles:"
    $projectData.projects | ForEach-Object { Write-Host "  #$($_.number) $($_.title)" }
    exit 1
}

$PROJECT_ID = $project.id
Write-Host "  Projet: $($project.title) (ID: $PROJECT_ID)" -ForegroundColor Green

# Recuperer tous les champs du projet (pour trouver Status)
Write-Host "`n== Recuperation des champs du projet ==" -ForegroundColor Cyan
$fieldsJson = gh project field-list $PROJECT_NUMBER --owner $OWNER --format json 2>&1
$fields = $fieldsJson | ConvertFrom-Json

$statusField = $fields.fields | Where-Object { $_.name -eq "Status" }
if ($statusField) {
    Write-Host "  Champ Status trouve (ID: $($statusField.id))"
    $backlogOption   = $statusField.options | Where-Object { $_.name -like "*Backlog*" }
    $inProgressOption = $statusField.options | Where-Object { $_.name -like "*Progress*" -or $_.name -like "*In Progress*" }
    Write-Host "  Options disponibles: $($statusField.options.name -join ', ')"
} else {
    Write-Host "  Champ Status non trouve - issues ajoutees sans statut" -ForegroundColor Yellow
}

# Recuperer toutes les issues (22 au total)
Write-Host "`n== Recuperation des issues ==" -ForegroundColor Cyan
$allIssues = gh issue list --repo $REPO --limit 50 --json number,title,labels,url 2>&1 | ConvertFrom-Json
Write-Host "  $($allIssues.Count) issues trouvees"

# Ajouter chaque issue au projet et definir le statut
Write-Host "`n== Ajout des issues au projet ==" -ForegroundColor Cyan

foreach ($issue in $allIssues) {
    $isP0 = $issue.labels | Where-Object { $_.name -eq "priority:P0" }

    # Ajouter l issue au projet
    $addResult = gh project item-add $PROJECT_NUMBER --owner $OWNER --url $issue.url 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  SKIP #$($issue.number) (deja dans le projet ou erreur)" -ForegroundColor Yellow
        continue
    }

    # Recuperer le node ID de l item ajoute
    $itemNodeId = $addResult | Select-String -Pattern "Added item" | ForEach-Object { $_.Line }

    if ($statusField -and $isP0 -and $backlogOption) {
        $statusName = $backlogOption.name
        gh project item-edit --project-id $PROJECT_ID --id $addResult --field-id $statusField.id --single-select-option-id $backlogOption.id 2>&1 | Out-Null
    }

    $tag = if ($isP0) { "[P0]" } else { "    " }
    Write-Host "  OK $tag #$($issue.number) $($issue.title.Substring(0, [Math]::Min(60, $issue.title.Length)))"
}

Write-Host "`n== RESUME ==" -ForegroundColor Green
$total = (gh project item-list $PROJECT_NUMBER --owner $OWNER --format json 2>&1 | ConvertFrom-Json).items.Count
Write-Host "  Issues dans le projet: $total"
Write-Host "  URL: https://github.com/users/$OWNER/projects/$PROJECT_NUMBER"
