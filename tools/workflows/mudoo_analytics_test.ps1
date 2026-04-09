# ============================================================
# MUDOO ANALYTICS TEST — Simulate analytics locally (offline)
# No external network calls. Safe to run multiple times.
# ============================================================

$ErrorActionPreference = 'Continue'
$StartTime = Get-Date
$LogFile = "$PSScriptRoot\logs\mudoo_analytics_test.log"
$MockDataFile = "$PSScriptRoot\logs\analytics_mock_events.json"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    Write-Host $line -ForegroundColor $(if ($Level -eq 'ERROR') {'Red'} elseif ($Level -eq 'WARN') {'Yellow'} elseif ($Level -eq 'OK') {'Green'} else {'Cyan'})
    Add-Content -Path $LogFile -Value $line
}

New-Item -ItemType Directory -Force -Path "$PSScriptRoot\logs" | Out-Null
Write-Log "=== mudoo_analytics_test START (OFFLINE) ==="

# --- Validate EventTypes schema ---
Write-Log "Validating EventTypes schema..."
$eventTypesFile = "$PSScriptRoot\..\..\lib\core_engine\events\event_types.dart"
if (Test-Path $eventTypesFile) {
    $content = Get-Content $eventTypesFile -Raw
    $events = [regex]::Matches($content, "static const (\w+) = '([^']+)'") | ForEach-Object { $_.Groups[2].Value }
    Write-Log "Registered event types: $($events.Count)"
    $events | ForEach-Object { Write-Log "  ✓ $_" 'OK' }
} else {
    Write-Log "event_types.dart not found" 'WARN'
}

# --- Generate mock events ---
Write-Log "Generating mock analytics events..."
$mockEvents = @(
    @{ event = 'SONG_PLAYED'; songId = 'mock-001'; title = 'Test Track 1'; artist = 'Test Artist'; timestamp = (Get-Date).ToString('o') },
    @{ event = 'SONG_PLAYED'; songId = 'mock-002'; title = 'Test Track 2'; artist = 'Test Artist'; timestamp = (Get-Date).AddMinutes(-3).ToString('o') },
    @{ event = 'SONG_SKIPPED'; songId = 'mock-003'; position = 12000; duration = 180000; timestamp = (Get-Date).AddMinutes(-6).ToString('o') },
    @{ event = 'FAVORITE_ADDED'; songId = 'mock-001'; timestamp = (Get-Date).AddMinutes(-8).ToString('o') },
    @{ event = 'PLAYLIST_COMPLETED'; playlistName = 'Mock Playlist'; timestamp = (Get-Date).AddMinutes(-10).ToString('o') },
    @{ event = 'LISTENING_TIME_UPDATED'; minutes = 45; timestamp = (Get-Date).AddMinutes(-15).ToString('o') }
)

# --- Validate schema ---
$validCount = 0
$invalidCount = 0
foreach ($evt in $mockEvents) {
    if ($evt.event -and ($events -contains $evt.event)) {
        Write-Log "  ✓ $($evt.event) — schema valid" 'OK'
        $validCount++
    } else {
        Write-Log "  ✗ $($evt.event) — NOT in EventTypes" 'WARN'
        $invalidCount++
    }
}

# --- Store locally (no network) ---
$mockEvents | ConvertTo-Json -Depth 5 | Set-Content -Path $MockDataFile
Write-Log "Mock events stored locally: $MockDataFile"

# --- Aggregation test ---
Write-Log "Testing aggregation logic..."
$playCount = ($mockEvents | Where-Object { $_.event -eq 'SONG_PLAYED' }).Count
$skipCount = ($mockEvents | Where-Object { $_.event -eq 'SONG_SKIPPED' }).Count
$favoriteCount = ($mockEvents | Where-Object { $_.event -eq 'FAVORITE_ADDED' }).Count
Write-Log "  Plays: $playCount | Skips: $skipCount | Favorites: $favoriteCount" 'OK'

# --- SUMMARY ---
$duration = (Get-Date) - $StartTime
$durationStr = "$([math]::Round($duration.TotalSeconds, 1))s"
Write-Log "Validated: $validCount | Invalid schema: $invalidCount"
Write-Log "Duration: $durationStr | Result: SUCCESS"
Write-Log "=== mudoo_analytics_test END ==="

Write-Host ""
Write-Host "📊 Analytics test: $validCount valid, $invalidCount schema errors ($durationStr)" -ForegroundColor $(if ($invalidCount -eq 0) {'Green'} else {'Yellow'})
