# ============================================================
# Mudoo -- GitHub Issues Auto-Creator v2
# Usage: .\docs\create-github-issues-v2.ps1
# Prerequis: gh auth login fait au prealable
# ============================================================

$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
$REPO = "wenslyferdinand-Mudoo/Mudoo"

function New-Issue($title, $labels, $body) {
    $tmp = [System.IO.Path]::GetTempFileName()
    Set-Content -Path $tmp -Value $body -Encoding UTF8
    $out = gh issue create --repo $REPO --title $title --label $labels --body-file $tmp 2>&1
    Remove-Item $tmp -Force
    if ($LASTEXITCODE -eq 0) { Write-Host "  OK  $title" -ForegroundColor Green }
    else { Write-Host "  ERR $title" -ForegroundColor Red; Write-Host "      $out" }
}

function New-Label($name, $color, $desc) {
    gh label create $name --color $color --description $desc --repo $REPO 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Host "  OK  $name" -ForegroundColor Green }
    else { Write-Host "  SKP $name (existe deja)" -ForegroundColor Yellow }
}

# ── LABELS ──────────────────────────────────────────────────
Write-Host "`n== LABELS ==" -ForegroundColor Cyan
New-Label "phase:1-stabilisation" "d73a4a" "Phase 1 - Stabilisation critique"
New-Label "phase:2-core"          "e4811b" "Phase 2 - Core completion"
New-Label "phase:3-intelligence"  "fbca04" "Phase 3 - Intelligence IA"
New-Label "phase:4-production"    "0075ca" "Phase 4 - Production"
New-Label "priority:P0"           "b60205" "Critical - blocker"
New-Label "priority:P1"           "e99695" "High priority"
New-Label "priority:P2"           "fef2c0" "Medium priority"
New-Label "priority:P3"           "c2e0c6" "Low priority"
New-Label "type:refactor"         "5319e7" "Code refactoring"
New-Label "type:feature"          "0e8a16" "New feature"
New-Label "type:bug"              "d73a4a" "Bug fix"
New-Label "type:infra"            "006b75" "Infrastructure / CI-CD"

# ── PHASE 1 ─────────────────────────────────────────────────
Write-Host "`n== PHASE 1 - Stabilisation (P0) ==" -ForegroundColor Red

New-Issue "[REFACTOR] Supprimer les services audio dupliques -- UnifiedAudioService SSOT" `
    "phase:1-stabilisation,priority:P0,type:refactor" `
@'
## Objectif
Supprimer les 6 services audio concurrents. `UnifiedAudioService` devient la seule source de verite.

## Fichiers a supprimer
- `lib/services/audio_service.dart`
- `lib/services/audio_service_final.dart`
- `lib/services/audio_service_new.dart`
- `lib/services/audio_player_handler.dart`
- `lib/services/audio_player_service.dart`
- `lib/services/mudoo_audio_service.dart`

## Fichier SSOT a conserver
- `lib/services/unified_audio_service.dart`

## Fichiers a mettre a jour
- `lib/core/services/initialization_manager.dart`
- `lib/providers/audio_provider.dart`

## Notes techniques
- L ordre d init dans main.dart NE DOIT PAS CHANGER (step 10 de InitializationManager)
- AudioService.init(builder: () => UnifiedAudioService.instance) reste en place
- Aucun widget ne doit appeler audioService.dispose()
- Ne jamais appeler AudioService.init() dans initState()

## Acceptance Criteria
- [ ] flutter analyze --no-fatal-infos: 0 nouvelles erreurs
- [ ] Un seul service audio dans lib/services/
- [ ] Playback fonctionne (play, pause, skip, seek)
- [ ] Lock screen / notification operationnels
- [ ] Tous les imports resolus

## Branch
`refactor/unify-audio-service-ssot`
'@

New-Issue "[REFACTOR] Supprimer les services DB dupliques -- DatabaseService SSOT SQLite" `
    "phase:1-stabilisation,priority:P0,type:refactor" `
@'
## Objectif
Unifier la base de donnees. SQLite via DatabaseService (lib/core/database/) est la source unique de verite.

## Fichiers a supprimer/fusionner
- `lib/services/database_service.dart` (doublon)
- `lib/services/hive_database_service.dart`
- `lib/services/persistence_engine.dart`

## Fichiers SSOT a conserver
- `lib/core/database/database_service.dart`
- `lib/core/database/database_schema.dart`
- `lib/data/local/db/dao/playlist_dao.dart`
- `lib/data/local/db/dao/track_dao.dart`
- `lib/data/local/db/migrations/migration_v1.dart`

## Notes techniques
- SQLite version 2, base mudoo.db
- Hive peut rester pour preferences legeres (non-musicales)
- Toutes les tables musicales passent exclusivement par DatabaseService

## Acceptance Criteria
- [ ] Un seul service SQLite utilise par tous les providers
- [ ] lib/data/local/db/dao/ utilise DatabaseService
- [ ] Aucune reference HiveDatabaseService pour donnees musicales
- [ ] Donnees de playlist non perdues apres migration
- [ ] flutter analyze --no-fatal-infos: 0 nouvelles erreurs

## Branch
`refactor/unify-sqlite-database-ssot`
'@

New-Issue "[REFACTOR] Unifier l architecture des Playlists -- supprimer la double implementation" `
    "phase:1-stabilisation,priority:P0,type:refactor" `
@'
## Objectif
Unifier les deux implementations de playlist concurrentes vers une architecture DAO propre.

## Dependances
Requiert issue SQLite SSOT (issue 1.2)

## Fichiers impactes
- `lib/features/playlist/services/playlist_service.dart` -> SSOT
- `lib/core/services/playlist_service.dart` -> a supprimer/fusionner
- `lib/data/local/db/dao/playlist_dao.dart`
- `lib/data/repositories/playlist_repository_impl.dart`
- `lib/domain/repositories_interfaces/i_playlist_repository.dart`
- `lib/providers/playlist_provider.dart`
- `lib/ui/screens/playlist_detail_screen.dart`

## Acceptance Criteria
- [ ] Un seul service de playlist actif
- [ ] CRUD playlist fonctionnel (create, read, update, delete)
- [ ] Playlists persistent apres redemarrage de l app
- [ ] lib/domain/usecases/playlist/get_playlists_use_case.dart utilise
- [ ] Aucune regression sur playlist_detail_screen.dart

## Branch
`refactor/unify-playlist-architecture`
'@

New-Issue "[FEATURE] Implementer FTS5 SQLite pour la recherche -- supprimer la recherche memoire O(n)" `
    "phase:1-stabilisation,priority:P0,type:feature" `
@'
## Objectif
Remplacer la recherche O(n) en memoire par des requetes FTS5 SQLite.

## Dependances
Requiert issue SQLite SSOT (issue 1.2)

## Fichiers a modifier
- `lib/core/database/database_schema.dart` -> verifier virtual table FTS5
- `lib/services/search_engine.dart` -> remplacer logique O(n) par FTS5
- `lib/providers/search_provider.dart`
- `lib/data/local/db/dao/track_dao.dart` -> ajouter searchFts5(query)

## Requete FTS5 cible
SELECT * FROM tracks_fts WHERE tracks_fts MATCH ? ORDER BY rank

## Notes techniques
- FTS5 non disponible sur tous les appareils -> fallback LIKE
- Indexer: title, artist, album, genre
- Tokenisation unicode61 pour support HT/FR/EN/ES
- Re-index apres scan (WorkManager)

## Acceptance Criteria
- [ ] Recherche < 100ms pour 10K tracks
- [ ] Recherche partielle fonctionne (ex: bey -> Beyonce)
- [ ] Fallback LIKE si FTS5 indisponible
- [ ] Aucune iteration O(n) dans search_provider.dart
- [ ] Tests dans test/services/

## Branch
`feat/fts5-search-engine`
'@

New-Issue "[REFACTOR] Supprimer les services recommendation et auth dupliques" `
    "phase:1-stabilisation,priority:P0,type:refactor" `
@'
## Objectif
Supprimer les doublons de services recommendation et auth.

## Fichiers a supprimer
- `lib/services/recommendation_service.dart` -> garder la version _final
- `lib/services/auth_service.dart` -> garder la version _final

## Renommages cibles
- recommendation_service_final.dart -> recommendation_service.dart
- auth_service_final.dart -> auth_service.dart

## Acceptance Criteria
- [ ] Un seul fichier par service
- [ ] Aucune reference aux fichiers supprimes
- [ ] flutter analyze: 0 nouvelles erreurs

## Branch
`refactor/remove-duplicate-services`
'@

New-Issue "[BUG] Retirer la debug console de la build de production" `
    "phase:1-stabilisation,priority:P0,type:bug" `
@'
## Objectif
lib/core/debug_console.dart est expose en production. Conditionner par kDebugMode.

## Fichiers impactes
- `lib/core/debug_console.dart`
- Tout widget qui l affiche

## Fix
```dart
import 'package:flutter/foundation.dart';
if (kDebugMode) DebugConsoleWidget() else const SizedBox.shrink()
```

## Acceptance Criteria
- [ ] Debug console invisible en mode release
- [ ] Conditionne par kDebugMode
- [ ] flutter build apk --release: aucune reference debug_console

## Branch
`fix/hide-debug-console-production`
'@

# ── PHASE 2 ─────────────────────────────────────────────────
Write-Host "`n== PHASE 2 - Core Completion (P1) ==" -ForegroundColor DarkYellow

New-Issue "[FEATURE] Finaliser l integration Gemma -- UI telechargement + cycle de vie modele" `
    "phase:2-core,priority:P1,type:feature" `
@'
## Objectif
Le backend Gemma est implemente (Kotlin + Dart). Il manque l UI de telechargement et le wiring.

## Fichiers a creer/modifier
- `lib/ui/screens/gemma_settings_screen.dart` (NOUVEAU)
- `lib/core/services/gemma_model_manager.dart` -> exposer downloadProgress stream
- `lib/core/services/gemma_compatibility_service.dart` -> exposer report en UI
- `android/app/src/main/kotlin/com/mudoo/player/GemmaChannel.kt`
- `android/app/src/main/kotlin/com/mudoo/player/GemmaModelManager.kt`
- `android/app/src/main/kotlin/com/mudoo/player/GemmaCompatibilityChecker.kt`

## UI a implementer
- Bouton Telecharger Gemma 2B (ou 4B selon compatibilite)
- ProgressBar via EventChannel (com.mudoo.player/gemma_download)
- Etats: non-telecharge / en cours / pret / charge
- Bouton Supprimer le modele avec confirmation

## Notes techniques
- JAMAIS charger le modele si GemmaCompatibilityReport.level == NONE
- OOM catchee explicitement dans GemmaChannel.kt
- Semaphore(1) sur infer() -- ne pas appeler loadModel pendant une inference
- MediaPipe tasks-genai:0.10.14

## Acceptance Criteria
- [ ] GemmaCompatibilityService.checkCompatibility() appele avant telechargement
- [ ] Progress bar fonctionnel via EventChannel
- [ ] Pause/resume telechargement fonctionnel
- [ ] UI reflete l etat reel du modele
- [ ] Teste sur appareil < 4Go RAM (doit afficher non compatible)

## Branch
`feat/gemma-model-ui-lifecycle`
'@

New-Issue "[FEATURE] Finaliser ArtworkRepository -- cache unifie + invalidation" `
    "phase:2-core,priority:P1,type:feature" `
@'
## Objectif
Brancher ArtworkRepository comme SSOT pour tous les artworks.

## Fichiers a finaliser
- `lib/data/repositories/artwork_repository.dart` -> SSOT
- `lib/services/artwork_cleanup_service.dart`
- `lib/features/enrichment/cover_art_fetch_service.dart`
- `lib/ui/widgets/common/track_artwork_widget.dart`

## Architecture cible
TrackArtworkWidget -> ArtworkRepository.getArtwork(trackId)
CoverArtFetchService -> ArtworkRepository.saveArtwork(trackId, bytes)
ArtworkCleanupService -> ArtworkRepository.deleteStale()

## Notes techniques
- Cache memoire LRU (max 100 entrees)
- Stockage: getApplicationDocumentsDirectory()/covers/{trackId}_hd.jpg
- Uri.file() pour chemins locaux (JAMAIS Uri.parse())

## Acceptance Criteria
- [ ] Artwork charge depuis cache local en < 50ms
- [ ] Pas de double-fetch pour meme trackId
- [ ] ArtworkRepository.invalidate(trackId) declenche rebuild widget
- [ ] Nettoyage automatique covers orphelins

## Branch
`feat/unify-artwork-repository`
'@

New-Issue "[FEATURE] Finaliser LyricsService -- affichage synchronise LRC + persistance SQLite" `
    "phase:2-core,priority:P1,type:feature" `
@'
## Objectif
Integrer LyricsService dans le Now Playing screen avec synchronisation temps reel.

## Fichiers a modifier
- `lib/core/services/lyrics_service.dart` -> completer parsing LRC
- `lib/features/lyrics/services/lyrics_service.dart` -> harmoniser
- `lib/features/lyrics/lyrics_repository.dart` -> persistance SQLite
- Now Playing screen -> affichage synchronise

## Fonctionnalites requises
1. Parser format LRC [mm:ss.xx] Text
2. Synchronisation avec position player (UnifiedAudioService.positionStream)
3. Highlight de la ligne courante
4. Persistance SQLite (table: lyrics)
5. Edition manuelle

## Notes techniques
- Ecouter UnifiedAudioService.instance.positionStream
- Ne pas appeler AudioService.init() dans initState()
- Utiliser ValueListenableBuilder pour la position

## Acceptance Criteria
- [ ] Paroles affichees dans Now Playing
- [ ] Ligne courante surlignee en temps reel
- [ ] Auto-scroll vers ligne courante
- [ ] Paroles persistees en SQLite
- [ ] Support LRC + texte brut

## Branch
`feat/lyrics-service-sync-display`
'@

New-Issue "[FEATURE] Finaliser Music Recognition Pipeline -- ACRCloud + MusicBrainz fallback" `
    "phase:2-core,priority:P1,type:feature" `
@'
## Objectif
Valider et finaliser le pipeline de reconnaissance musicale avec fallback MusicBrainz.

## Fichiers impactes
- `lib/features/enrichment/music_recognition_service.dart`
- `lib/services/recognition_queue_service.dart`
- `lib/features/enrichment/enrichment_applier_service.dart`
- `lib/models/enrichment_settings.dart` (wifiOnly=false, gemmaAnalysis=true)
- `lib/providers/library_provider.dart`

## Pipeline cible
generateFingerprint (RandomAccessFile 512KB, 5s timeout)
-> findByFingerprint() DEDUP
-> ACRCloud (10s) -> fallback MusicBrainz (10s)
-> downloadCover -> ArtworkRepository
-> analyzeTrack Gemma (seulement si isModelLoaded)
-> saveOrUpdate TrackEnrichment

## Notes techniques
- Externaliser credentials ACRCloud dans lib/core/config/env.dart (JAMAIS hardcoder)
- Gemma analyze conditionnel a isModelLoaded

## Acceptance Criteria
- [ ] Reconnaissance via MusicBrainz sans credentials ACRCloud
- [ ] Fingerprint en < 5s pour 512KB
- [ ] Cover sauvegarde dans ArtworkRepository
- [ ] TrackEnrichment persiste en SQLite
- [ ] Enrichissement declenche apres scan

## Branch
`feat/music-recognition-pipeline`
'@

New-Issue "[REFACTOR] Unifier les services audio fingerprint" `
    "phase:2-core,priority:P1,type:refactor" `
@'
## Objectif
Supprimer le doublon de fingerprinting.

## Conserver
- `lib/core/services/audio_fingerprint_service.dart`

## Supprimer
- `lib/services/audio_fingerprinting_service.dart`

## Wirer dans
- `lib/features/enrichment/music_recognition_service.dart`

## Acceptance Criteria
- [ ] Un seul service de fingerprinting
- [ ] MusicRecognitionService utilise AudioFingerprintService
- [ ] flutter analyze: 0 nouvelles erreurs

## Branch
`refactor/unify-fingerprint-service`
'@

# ── PHASE 3 ─────────────────────────────────────────────────
Write-Host "`n== PHASE 3 - Intelligence (P2) ==" -ForegroundColor Yellow

New-Issue "[FEATURE] Smart Music Intelligence Engine -- orchestrateur central IA" `
    "phase:3-intelligence,priority:P2,type:feature" `
@'
## Objectif
Creer l orchestrateur IA central qui agrege signaux d ecoute et inferences Gemma.

## Dependances
Requiert issue Gemma (2.1) + Music Recognition (2.4)

## Fichiers a completer
- `lib/services/listening_intelligence_service.dart`
- `lib/services/smart_index_service.dart`
- `lib/features/enrichment/ai_enrichment_service.dart`
- `lib/providers/dashboard_provider.dart`

## Fonctionnalites
1. Indexation smart (genre, mood, energie) via Gemma.classifyTrack()
2. Score de popularite locale (play count x recency)
3. Agregation metadonnees enrichies

## Notes techniques
- Gate OBLIGATOIRE: tous les appels Gemma -> if (isModelLoaded)
- Timeout 5s par inference
- Donnees cachees en SQLite

## Acceptance Criteria
- [ ] classifyTrack() stocke genre/mood/language dans TrackEnrichment
- [ ] Score popularite calcule et persiste
- [ ] Dashboard affiche stats d ecoute
- [ ] Aucun appel Gemma si modele non charge

## Branch
`feat/smart-music-intelligence-engine`
'@

New-Issue "[FEATURE] Recommandations IA -- Vous aimerez aussi" `
    "phase:3-intelligence,priority:P2,type:feature" `
@'
## Objectif
Recommandations de pistes basees sur le contexte d ecoute via Gemma.

## Dependances
Requiert issue Smart Intelligence Engine (3.1)

## Fichiers
- `lib/core/services/gemma_inference_service.dart` -> recommendTracks() deja implemente
- `lib/services/recommendation_service_final.dart`
- `lib/providers/quick_playlists_provider.dart`

## Fallback si Gemma non charge
-> Recommandation SQL par genre/artist similaire

## Acceptance Criteria
- [ ] Section recommandations visible sur home screen
- [ ] Recommandation basee sur piste en cours
- [ ] Fallback SQL fonctionnel si Gemma absent
- [ ] Cache 30 minutes minimum

## Branch
`feat/ai-track-recommendations`
'@

New-Issue "[FEATURE] Playlists intelligentes auto-generees" `
    "phase:3-intelligence,priority:P2,type:feature" `
@'
## Objectif
4 types de playlists generees automatiquement basees sur patterns d ecoute.

## Dependances
Requiert issue Smart Engine (3.1) + Playlist SSOT (1.3)

## Fichiers
- `lib/features/smart_playlist/`
- `lib/services/smart_index_service.dart`
- `lib/core/services/gemma_inference_service.dart` -> generatePlaylistMeta()
- `lib/providers/quick_playlists_provider.dart`

## Types de playlists
- Energie du matin (mood: energetic, 6h-10h)
- Detente (mood: chill, tempo < 90bpm)
- Redecouverte (non ecoute depuis > 30j)
- Top de la semaine (play count 7 derniers jours)

## Acceptance Criteria
- [ ] 4 types de playlists generes automatiquement
- [ ] Mise a jour quotidienne via WorkManager
- [ ] Fallback SQL si Gemma absent
- [ ] Playlists visibles sur home_screen

## Branch
`feat/smart-auto-playlists`
'@

New-Issue "[FEATURE] Enrichissement automatique des metadonnees au demarrage" `
    "phase:3-intelligence,priority:P2,type:feature" `
@'
## Objectif
Declencher l enrichissement des pistes non-reconnues en background via WorkManager.

## Dependances
Requiert issue Music Recognition (2.4) + ArtworkRepository (2.2)

## Fichiers
- `lib/core/services/work_manager_service.dart`
- `lib/services/recognition_queue_service.dart`
- `lib/core/services/startup_scan_policy_service.dart`

## Politique de declenchement
- Demarrage: enrichir max 50 pistes non traitees
- Background: enrichir le reste (WorkManager, toutes les 6h)
- WiFi only: configurable dans EnrichmentSettings

## Notes techniques
- WorkManager constraint: NetworkType.CONNECTED
- Traitement en Isolate (ne pas bloquer l UI)

## Acceptance Criteria
- [ ] Tache WorkManager enregistree au demarrage
- [ ] Enrichissement background sans impact UI
- [ ] Respecte wifiOnly de EnrichmentSettings

## Branch
`feat/background-metadata-enrichment`
'@

# ── PHASE 4 ─────────────────────────────────────────────────
Write-Host "`n== PHASE 4 - Production (P3) ==" -ForegroundColor Green

New-Issue "[FEATURE] Android Auto -- support lecture audio en voiture" `
    "phase:4-production,priority:P3,type:feature" `
@'
## Objectif
Integrer Mudoo dans Android Auto.

## Dependances
Requiert issue UnifiedAudioService SSOT (1.1)

## Fichiers
- `android/app/src/main/AndroidManifest.xml`
- `android/app/src/main/res/xml/automotive_app_desc.xml` (NOUVEAU)
- `lib/services/unified_audio_service.dart` -> verifier onGetRoot() / onLoadChildren()
- `lib/services/intent_handler_service.dart`

## Notes techniques
- MediaBrowserServiceCompat deja fourni par BaseAudioHandler
- Ne pas modifier AndroidManifest.xml sans verification complete

## Acceptance Criteria
- [ ] App visible dans Android Auto
- [ ] Lecture, pause, skip fonctionnels depuis Auto
- [ ] Now Playing affiche sur ecran Auto
- [ ] Teste avec Android Auto test app

## Branch
`feat/android-auto-support`
'@

New-Issue "[FEATURE] Firebase Auth -- activation et protection des donnees utilisateur" `
    "phase:4-production,priority:P3,type:feature" `
@'
## Objectif
Activer Firebase Auth pour le cloud sync et la protection des donnees.

## Dependances
Requiert issue Remove Duplicate Services (1.5)

## Fichiers
- `lib/services/auth_service_final.dart`
- `lib/services/firestore_service.dart`
- `lib/providers/profile_provider.dart`
- `lib/models/user_profile.dart`

## Flows
1. Connexion anonyme (auto)
2. Connexion Google (optionnelle)
3. Deconnexion avec conservation donnees locales

## Acceptance Criteria
- [ ] Connexion anonyme automatique au premier lancement
- [ ] Donnees locales conservees apres deconnexion
- [ ] Firebase Auth initialise avant FirebaseFirestore

## Branch
`feat/firebase-auth-activation`
'@

New-Issue "[FEATURE] Cloud Sync -- synchronisation playlists et preferences" `
    "phase:4-production,priority:P3,type:feature" `
@'
## Objectif
Synchroniser playlists et preferences via Firestore (local-first).

## Dependances
Requiert Firebase Auth (4.2) + Playlist SSOT (1.3)

## Fichiers
- `lib/services/firestore_service.dart`
- `lib/data/repositories/playlist_repository_impl.dart`
- `lib/services/user_settings_service.dart`

## Strategie
- Local first (SQLite SSOT)
- Sync Firestore en background
- Conflict resolution: last-write-wins

## Acceptance Criteria
- [ ] Playlists synchronisees entre appareils
- [ ] Sync offline -> online fonctionnel
- [ ] Aucune perte de donnees
- [ ] Toggle desactivation dans settings

## Branch
`feat/cloud-sync-playlists`
'@

New-Issue "[FEATURE] In-App Purchase -- Premium subscription" `
    "phase:4-production,priority:P3,type:feature" `
@'
## Objectif
Modele Premium pour fonctionnalites avancees (Cloud Sync, Gemma IA, Egaliseur avance).

## Dependances
Requiert Firebase Auth (4.2)

## Fichiers a creer
- `lib/services/purchase_service.dart` (NOUVEAU)
- `lib/providers/premium_provider.dart` (NOUVEAU)
- `lib/ui/screens/premium_screen.dart` (NOUVEAU)

## Notes techniques
- Package in_app_purchase (officiel Flutter)
- Verifier receipt cote serveur via Firebase Functions

## Acceptance Criteria
- [ ] Subscription achetable via Google Play
- [ ] Features premium debloquees apres achat
- [ ] Restauration d achat fonctionnelle
- [ ] Teste en sandbox

## Branch
`feat/in-app-purchase-premium`
'@

New-Issue "[INFRA] Optimisation performance -- profiling et reduction memoire" `
    "phase:4-production,priority:P3,type:infra" `
@'
## Metriques cibles
- Demarrage a froid: < 3s
- Chargement librairie 10K tracks: < 2s
- RAM en lecture: < 150 Mo
- Pas de jank (< 16ms/frame)

## Fichiers a auditer
- `lib/core/services/initialization_manager.dart` -> paralleliser steps
- `lib/providers/library_provider.dart` -> lazy loading
- `lib/services/unified_audio_service.dart`
- `lib/core/services/performance_monitor.dart` -> activer

## Acceptance Criteria
- [ ] Performance Monitor actif en debug
- [ ] Rapport DevTools annexe a la PR
- [ ] Demarrage < 3s sur appareil mid-range
- [ ] Aucun Memory Leak
- [ ] flutter build apk --release --obfuscate reussi

## Branch
`infra/performance-profiling-optimization`
'@

New-Issue "[INFRA] Release pipeline -- CI/CD GitHub Actions + deploiement automatique" `
    "phase:4-production,priority:P3,type:infra" `
@'
## Objectif
Mettre a jour et valider le pipeline CI/CD release.

## Fichiers
- `.github/workflows/release.yml` -> FLUTTER_VERSION: 3.41.4
- `.github/workflows/qa_pipeline.yml`
- `android/app/build.gradle.kts`

## Etapes du pipeline
1. flutter analyze --no-fatal-infos
2. flutter test
3. flutter build apk --release --obfuscate
4. Upload APK sur GitHub Releases
5. Firebase Hosting deploy

## Secrets requis
KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD

## Acceptance Criteria
- [ ] Pipeline declenche par git tag v*
- [ ] flutter analyze passe
- [ ] APK signe produit automatiquement
- [ ] FLUTTER_VERSION mis a jour a 3.41.4

## Branch
`infra/update-release-pipeline`
'@

# ── RESUME ──────────────────────────────────────────────────
Write-Host "`n== TERMINE ==" -ForegroundColor Green
Write-Host "Issues creees sur $REPO"
Write-Host "GitHub Projects: https://github.com/users/wenslyferdinand-Mudoo/projects/1"
Write-Host ""
Write-Host "Verification:"
$count = (gh issue list --repo $REPO --limit 50 --json number 2>&1 | ConvertFrom-Json).Count
Write-Host "  Total issues actives: $count"
