# ============================================================
# Mudoo — GitHub Issues Auto-Creator
# Usage: .\docs\create-github-issues.ps1
# Prérequis: gh auth login fait au préalable
# ============================================================

$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
$REPO = "wenslyferdinand-Mudoo/Mudoo"

Write-Host "`n🏷️  Création des labels..." -ForegroundColor Cyan

$labels = @(
  @{ name="phase:1-stabilisation"; color="d73a4a"; desc="Phase 1 - Stabilisation critique" },
  @{ name="phase:2-core";          color="e4811b"; desc="Phase 2 - Core completion" },
  @{ name="phase:3-intelligence";  color="fbca04"; desc="Phase 3 - Intelligence IA" },
  @{ name="phase:4-production";    color="0075ca"; desc="Phase 4 - Production" },
  @{ name="priority:P0";           color="b60205"; desc="Critical - blocker" },
  @{ name="priority:P1";           color="e99695"; desc="High priority" },
  @{ name="priority:P2";           color="fef2c0"; desc="Medium priority" },
  @{ name="priority:P3";           color="c2e0c6"; desc="Low priority" },
  @{ name="type:refactor";         color="5319e7"; desc="Code refactoring" },
  @{ name="type:feature";          color="0e8a16"; desc="New feature" },
  @{ name="type:bug";              color="d73a4a"; desc="Bug fix" },
  @{ name="type:infra";            color="006b75"; desc="Infrastructure / CI-CD" }
)

foreach ($l in $labels) {
  $r = gh label create $l.name --color $l.color --description $l.desc --repo $REPO 2>&1
  if ($LASTEXITCODE -eq 0) { Write-Host "  ✅ $($l.name)" }
  else { Write-Host "  ⚠️  $($l.name) (existe déjà ou erreur)" -ForegroundColor Yellow }
}

Write-Host "`n📝 Création des issues Phase 1 — Stabilisation..." -ForegroundColor Red

# ISSUE 1.1
gh issue create --repo $REPO `
  --title "[REFACTOR] Supprimer les services audio dupliqués — UnifiedAudioService comme SSOT" `
  --label "phase:1-stabilisation,priority:P0,type:refactor" `
  --body @"
## 🎯 Objectif
Supprimer les 6 services audio dupliqués. \`UnifiedAudioService\` devient la seule source de vérité.

## 📁 Fichiers à supprimer
- \`lib/services/audio_service.dart\`
- \`lib/services/audio_service_final.dart\`
- \`lib/services/audio_service_new.dart\`
- \`lib/services/audio_player_handler.dart\`
- \`lib/services/audio_player_service.dart\`
- \`lib/services/mudoo_audio_service.dart\`

## 📁 Fichier SSOT à conserver
- \`lib/services/unified_audio_service.dart\`

## 📁 Fichiers à mettre à jour
- \`lib/core/services/initialization_manager.dart\`
- \`lib/providers/audio_provider.dart\`

## ⚠️ Notes techniques
- L'ordre d'init dans \`main.dart\` NE DOIT PAS CHANGER (step 10 de InitializationManager)
- \`AudioService.init(builder: () => UnifiedAudioService.instance)\` reste en place
- Aucun widget ne doit appeler \`audioService.dispose()\`
- Ne jamais appeler \`AudioService.init()\` dans \`initState()\`

## ✅ Acceptance Criteria
- [ ] \`flutter analyze --no-fatal-infos\` retourne 0 nouvelles erreurs
- [ ] Un seul service audio dans \`lib/services/\`
- [ ] Playback fonctionne (play, pause, skip, seek)
- [ ] Lock screen / notification opérationnels
- [ ] Tous les imports résolus

## 🌿 Branch
\`refactor/unify-audio-service-ssot\`
"@

Write-Host "  ✅ Issue 1.1 créée"

# ISSUE 1.2
gh issue create --repo $REPO `
  --title "[REFACTOR] Supprimer les services DB dupliqués — DatabaseService comme SSOT SQLite" `
  --label "phase:1-stabilisation,priority:P0,type:refactor" `
  --body @"
## 🎯 Objectif
Unifier la base de données. SQLite via \`DatabaseService\` (\`lib/core/database/\`) est la seule source de vérité.

## 📁 Fichiers à supprimer/fusionner
- \`lib/services/database_service.dart\` (doublon)
- \`lib/services/hive_database_service.dart\`
- \`lib/services/persistence_engine.dart\` (si duplique DB)

## 📁 Fichiers SSOT à conserver
- \`lib/core/database/database_service.dart\`
- \`lib/core/database/database_schema.dart\`
- \`lib/data/local/db/dao/playlist_dao.dart\`
- \`lib/data/local/db/dao/track_dao.dart\`
- \`lib/data/local/db/migrations/migration_v1.dart\`

## ⚠️ Notes techniques
- SQLite version 2, base \`mudoo.db\`
- Hive peut rester pour préférences légères (non-musicales)
- Toutes les tables musicales passent exclusivement par DatabaseService

## ✅ Acceptance Criteria
- [ ] Un seul service SQLite utilisé par tous les providers
- [ ] \`lib/data/local/db/dao/\` utilise DatabaseService
- [ ] Aucune référence HiveDatabaseService pour données musicales
- [ ] Données de playlist non perdues après migration
- [ ] \`flutter analyze --no-fatal-infos\`: 0 nouvelles erreurs

## 🌿 Branch
\`refactor/unify-sqlite-database-ssot\`
"@

Write-Host "  ✅ Issue 1.2 créée"

# ISSUE 1.3
gh issue create --repo $REPO `
  --title "[REFACTOR] Unifier l'architecture des Playlists — supprimer la double implémentation" `
  --label "phase:1-stabilisation,priority:P0,type:refactor" `
  --body @"
## 🎯 Objectif
Unifier les deux implémentations de playlist concurrentes vers une architecture DAO propre.

## 📁 Fichiers impactés
- \`lib/features/playlist/services/playlist_service.dart\` → SSOT
- \`lib/core/services/playlist_service.dart\` → à supprimer/fusionner
- \`lib/data/local/db/dao/playlist_dao.dart\`
- \`lib/data/repositories/playlist_repository_impl.dart\`
- \`lib/domain/repositories_interfaces/i_playlist_repository.dart\`
- \`lib/providers/playlist_provider.dart\`
- \`lib/ui/screens/playlist_detail_screen.dart\`

## ⚠️ Dépendances
Requiert #issue-1.2 (Unification SQLite)

## ✅ Acceptance Criteria
- [ ] Un seul service de playlist actif
- [ ] CRUD playlist fonctionnel (create, read, update, delete)
- [ ] Playlists persistent après redémarrage de l'app
- [ ] \`lib/domain/usecases/playlist/get_playlists_use_case.dart\` utilisé
- [ ] Aucune régression sur \`playlist_detail_screen.dart\`

## 🌿 Branch
\`refactor/unify-playlist-architecture\`
"@

Write-Host "  ✅ Issue 1.3 créée"

# ISSUE 1.4
gh issue create --repo $REPO `
  --title "[FEATURE] Implémenter FTS5 SQLite pour la recherche — supprimer la recherche mémoire O(n)" `
  --label "phase:1-stabilisation,priority:P0,type:feature" `
  --body @"
## 🎯 Objectif
Remplacer la recherche O(n) en mémoire par des requêtes FTS5 SQLite. Les virtual tables FTS5 existent dans \`database_schema.dart\` mais ne sont pas utilisées.

## 📁 Fichiers à modifier
- \`lib/core/database/database_schema.dart\` → vérifier virtual table FTS5
- \`lib/services/search_engine.dart\` → remplacer logique O(n) par FTS5
- \`lib/providers/search_provider.dart\`
- \`lib/data/local/db/dao/track_dao.dart\` → ajouter \`searchFts5(query)\`

## ⚠️ Notes techniques
\`\`\`sql
SELECT * FROM tracks_fts WHERE tracks_fts MATCH ? ORDER BY rank
\`\`\`
- FTS5 non disponible sur tous les appareils → fallback LIKE
- Indexer: title, artist, album, genre
- Tokenisation "unicode61" pour support HT/FR/EN/ES
- Re-index après scan (WorkManager)

## ⚠️ Dépendances
Requiert #issue-1.2 (Unification SQLite)

## ✅ Acceptance Criteria
- [ ] Recherche < 100ms pour 10K tracks
- [ ] Recherche partielle fonctionne ("bey" → "Beyoncé")
- [ ] Fallback LIKE si FTS5 indisponible
- [ ] Aucune itération O(n) dans \`search_provider.dart\`
- [ ] Tests dans \`test/services/\`

## 🌿 Branch
\`feat/fts5-search-engine\`
"@

Write-Host "  ✅ Issue 1.4 créée"

# ISSUE 1.5
gh issue create --repo $REPO `
  --title "[REFACTOR] Supprimer les services recommendation et auth dupliqués" `
  --label "phase:1-stabilisation,priority:P0,type:refactor" `
  --body @"
## 🎯 Objectif
Supprimer les doublons de services recommendation et auth.

## 📁 Fichiers à supprimer
- \`lib/services/recommendation_service.dart\` → garder \`_final\`
- \`lib/services/auth_service.dart\` → garder \`_final\`

## 📁 Renommages cibles
- \`recommendation_service_final.dart\` → \`recommendation_service.dart\`
- \`auth_service_final.dart\` → \`auth_service.dart\`

## ✅ Acceptance Criteria
- [ ] Un seul fichier par service
- [ ] Aucune référence aux fichiers supprimés
- [ ] \`flutter analyze\`: 0 nouvelles erreurs

## 🌿 Branch
\`refactor/remove-duplicate-services\`
"@

Write-Host "  ✅ Issue 1.5 créée"

# ISSUE 1.6
gh issue create --repo $REPO `
  --title "[BUG] Retirer la debug console de la build de production" `
  --label "phase:1-stabilisation,priority:P0,type:bug" `
  --body @"
## 🎯 Objectif
\`lib/core/debug_console.dart\` est exposé en production. Conditionner par \`kDebugMode\`.

## 📁 Fichiers impactés
- \`lib/core/debug_console.dart\`
- Tout widget qui l'affiche

## Fix
\`\`\`dart
import 'package:flutter/foundation.dart';
// ...
if (kDebugMode) DebugConsoleWidget() else const SizedBox.shrink()
\`\`\`

## ✅ Acceptance Criteria
- [ ] Debug console invisible en mode release
- [ ] Conditionné par \`kDebugMode\`
- [ ] \`flutter build apk --release\`: aucune référence debug_console

## 🌿 Branch
\`fix/hide-debug-console-production\`
"@

Write-Host "  ✅ Issue 1.6 créée"

Write-Host "`n📝 Création des issues Phase 2 — Core Completion..." -ForegroundColor DarkYellow

# ISSUE 2.1
gh issue create --repo $REPO `
  --title "[FEATURE] Finaliser l'intégration Gemma — UI téléchargement + cycle de vie modèle" `
  --label "phase:2-core,priority:P1,type:feature" `
  --body @"
## 🎯 Objectif
Le backend Gemma est implémenté (Kotlin + Dart). Il manque l'UI de téléchargement et le wiring dans l'app.

## 📁 Fichiers à créer/modifier
- \`lib/ui/screens/gemma_settings_screen.dart\` (NOUVEAU)
- \`lib/core/services/gemma_model_manager.dart\` → exposer downloadProgress stream
- \`lib/core/services/gemma_compatibility_service.dart\` → exposer report en UI
- \`android/app/src/main/kotlin/com/mudoo/player/GemmaChannel.kt\`
- \`android/app/src/main/kotlin/com/mudoo/player/GemmaModelManager.kt\`
- \`android/app/src/main/kotlin/com/mudoo/player/GemmaCompatibilityChecker.kt\`

## 🏗️ UI à implémenter
- Bouton "Télécharger Gemma 2B" (ou 4B selon compatibilité)
- ProgressBar via EventChannel (\`com.mudoo.player/gemma_download\`)
- États: non-téléchargé / en cours / prêt / chargé
- Bouton "Supprimer le modèle" avec confirmation

## ⚠️ Notes techniques
- JAMAIS charger le modèle si \`GemmaCompatibilityReport.level == NONE\`
- OOM catchée explicitement dans \`GemmaChannel.kt\`
- \`Semaphore(1)\` sur \`infer()\` — ne pas appeler \`loadModel\` pendant une inférence
- MediaPipe tasks-genai:0.10.14

## ✅ Acceptance Criteria
- [ ] \`GemmaCompatibilityService.checkCompatibility()\` appelé avant téléchargement
- [ ] Progress bar fonctionnel via EventChannel
- [ ] Pause/resume téléchargement fonctionnel
- [ ] UI reflète l'état réel du modèle
- [ ] Testé sur appareil < 4Go RAM (doit afficher "non compatible")

## 🌿 Branch
\`feat/gemma-model-ui-lifecycle\`
"@

Write-Host "  ✅ Issue 2.1 créée"

# ISSUE 2.2
gh issue create --repo $REPO `
  --title "[FEATURE] Finaliser ArtworkRepository — cache unifié + invalidation" `
  --label "phase:2-core,priority:P1,type:feature" `
  --body @"
## 🎯 Objectif
Brancher \`ArtworkRepository\` comme SSOT pour tous les artworks. Le cache est actuellement fragmenté.

## 📁 Fichiers à finaliser
- \`lib/data/repositories/artwork_repository.dart\` → SSOT
- \`lib/services/artwork_cleanup_service.dart\`
- \`lib/features/enrichment/cover_art_fetch_service.dart\`
- \`lib/ui/widgets/common/track_artwork_widget.dart\`

## 🏗️ Architecture cible
\`\`\`
TrackArtworkWidget → ArtworkRepository.getArtwork(trackId)
CoverArtFetchService → ArtworkRepository.saveArtwork(trackId, bytes)
ArtworkCleanupService → ArtworkRepository.deleteStale()
\`\`\`

## ⚠️ Notes techniques
- Cache mémoire LRU (max 100 entrées)
- Stockage: \`getApplicationDocumentsDirectory()/covers/{trackId}_hd.jpg\`
- \`Uri.file()\` pour chemins locaux (JAMAIS \`Uri.parse()\`)

## ✅ Acceptance Criteria
- [ ] Artwork chargé depuis cache local en < 50ms
- [ ] Pas de double-fetch pour même trackId
- [ ] \`ArtworkRepository.invalidate(trackId)\` déclenche rebuild widget
- [ ] Nettoyage automatique covers orphelins

## 🌿 Branch
\`feat/unify-artwork-repository\`
"@

Write-Host "  ✅ Issue 2.2 créée"

# ISSUE 2.3
gh issue create --repo $REPO `
  --title "[FEATURE] Finaliser LyricsService — affichage synchronisé LRC + persistance SQLite" `
  --label "phase:2-core,priority:P1,type:feature" `
  --body @"
## 🎯 Objectif
Intégrer \`LyricsService\` dans le Now Playing screen avec synchronisation temps réel.

## 📁 Fichiers à modifier
- \`lib/core/services/lyrics_service.dart\` → compléter parsing LRC
- \`lib/features/lyrics/services/lyrics_service.dart\` → harmoniser
- \`lib/features/lyrics/lyrics_repository.dart\` → persistance SQLite
- Now Playing screen → affichage synchronisé

## 🏗️ Fonctionnalités requises
1. Parser format LRC \`[mm:ss.xx] Text\`
2. Synchronisation avec position player (\`UnifiedAudioService.positionStream\`)
3. Highlight de la ligne courante
4. Persistance SQLite (table: lyrics)
5. Édition manuelle

## ⚠️ Notes techniques
- Écouter \`UnifiedAudioService.instance.positionStream\`
- Ne pas appeler \`AudioService.init()\` dans \`initState()\`
- Utiliser \`ValueListenableBuilder\` pour la position

## ✅ Acceptance Criteria
- [ ] Paroles affichées dans Now Playing
- [ ] Ligne courante surlignée en temps réel
- [ ] Auto-scroll vers ligne courante
- [ ] Paroles persistées en SQLite
- [ ] Support LRC + texte brut

## 🌿 Branch
\`feat/lyrics-service-sync-display\`
"@

Write-Host "  ✅ Issue 2.3 créée"

# ISSUE 2.4
gh issue create --repo $REPO `
  --title "[FEATURE] Finaliser Music Recognition Pipeline — ACRCloud + MusicBrainz fallback" `
  --label "phase:2-core,priority:P1,type:feature" `
  --body @"
## 🎯 Objectif
Valider et finaliser le pipeline de reconnaissance musicale avec fallback MusicBrainz.

## 📁 Fichiers impactés
- \`lib/features/enrichment/music_recognition_service.dart\`
- \`lib/services/recognition_queue_service.dart\`
- \`lib/features/enrichment/enrichment_applier_service.dart\`
- \`lib/models/enrichment_settings.dart\` (wifiOnly=false, gemmaAnalysis=true)
- \`lib/providers/library_provider.dart\`

## 🏗️ Pipeline cible
\`\`\`
generateFingerprint (RandomAccessFile 512KB, 5s timeout)
→ findByFingerprint() DEDUP
→ ACRCloud (10s) → fallback MusicBrainz (10s)
→ downloadCover → ArtworkRepository
→ analyzeTrack Gemma (seulement si isModelLoaded)
→ saveOrUpdate TrackEnrichment
\`\`\`

## ⚠️ Notes techniques
- Externaliser credentials ACRCloud dans \`lib/core/config/env.dart\` (JAMAIS hardcoder)
- Gemma analyze conditionnel à \`isModelLoaded\`

## ✅ Acceptance Criteria
- [ ] Reconnaissance via MusicBrainz sans credentials ACRCloud
- [ ] Fingerprint en < 5s pour 512KB
- [ ] Cover sauvé dans ArtworkRepository
- [ ] TrackEnrichment persisté en SQLite
- [ ] Enrichissement déclenché après scan

## 🌿 Branch
\`feat/music-recognition-pipeline\`
"@

Write-Host "  ✅ Issue 2.4 créée"

# ISSUE 2.5
gh issue create --repo $REPO `
  --title "[REFACTOR] Unifier les services audio fingerprint" `
  --label "phase:2-core,priority:P1,type:refactor" `
  --body @"
## 🎯 Objectif
Supprimer le doublon de fingerprinting.

## 📁 Conserver
- \`lib/core/services/audio_fingerprint_service.dart\`

## 📁 Supprimer
- \`lib/services/audio_fingerprinting_service.dart\`

## ✅ Acceptance Criteria
- [ ] Un seul service de fingerprinting
- [ ] \`MusicRecognitionService\` utilise \`AudioFingerprintService\`
- [ ] \`flutter analyze\`: 0 nouvelles erreurs

## 🌿 Branch
\`refactor/unify-fingerprint-service\`
"@

Write-Host "  ✅ Issue 2.5 créée"

Write-Host "`n📝 Création des issues Phase 3 — Intelligence..." -ForegroundColor Yellow

# ISSUE 3.1
gh issue create --repo $REPO `
  --title "[FEATURE] Smart Music Intelligence Engine — orchestrateur central IA" `
  --label "phase:3-intelligence,priority:P2,type:feature" `
  --body @"
## 🎯 Objectif
Créer l'orchestrateur IA central qui agrège signaux d'écoute et inférences Gemma.

## 📁 Fichiers à compléter
- \`lib/services/listening_intelligence_service.dart\`
- \`lib/services/smart_index_service.dart\`
- \`lib/features/enrichment/ai_enrichment_service.dart\`
- \`lib/providers/dashboard_provider.dart\`

## 🏗️ Fonctionnalités
1. Indexation smart (genre, mood, énergie) via \`Gemma.classifyTrack()\`
2. Score de popularité locale (play count × recency)
3. Agrégation métadonnées enrichies

## ⚠️ Notes techniques
- Gate OBLIGATOIRE: tous les appels Gemma → \`if (isModelLoaded)\`
- Timeout 5s par inférence
- Données cachées en SQLite — pas de recalcul au démarrage

## ⚠️ Dépendances
Requiert #issue-2.1 (Gemma) + #issue-2.4 (Music Recognition)

## ✅ Acceptance Criteria
- [ ] \`classifyTrack()\` stocke genre/mood/language dans TrackEnrichment
- [ ] Score popularité calculé et persisté
- [ ] Dashboard affiche stats d'écoute
- [ ] Aucun appel Gemma si modèle non chargé

## 🌿 Branch
\`feat/smart-music-intelligence-engine\`
"@

Write-Host "  ✅ Issue 3.1 créée"

# ISSUE 3.2
gh issue create --repo $REPO `
  --title "[FEATURE] Recommandations IA — Vous aimerez aussi" `
  --label "phase:3-intelligence,priority:P2,type:feature" `
  --body @"
## 🎯 Objectif
Recommandations de pistes basées sur le contexte d'écoute via Gemma.

## 📁 Fichiers
- \`lib/core/services/gemma_inference_service.dart\` → \`recommendTracks()\` déjà implémenté
- \`lib/services/recommendation_service_final.dart\`
- \`lib/providers/quick_playlists_provider.dart\`

## 🏗️ Fallback si Gemma non chargé
→ Recommandation SQL par genre/artist similaire

## ⚠️ Dépendances
Requiert #issue-3.1

## ✅ Acceptance Criteria
- [ ] Section recommandations visible sur home screen
- [ ] Recommandation basée sur piste en cours
- [ ] Fallback SQL fonctionnel si Gemma absent
- [ ] Cache 30 minutes minimum

## 🌿 Branch
\`feat/ai-track-recommendations\`
"@

Write-Host "  ✅ Issue 3.2 créée"

# ISSUE 3.3
gh issue create --repo $REPO `
  --title "[FEATURE] Playlists intelligentes auto-générées" `
  --label "phase:3-intelligence,priority:P2,type:feature" `
  --body @"
## 🎯 Objectif
4 types de playlists générées automatiquement basées sur patterns d'écoute.

## 📁 Fichiers
- \`lib/features/smart_playlist/\`
- \`lib/services/smart_index_service.dart\`
- \`lib/core/services/gemma_inference_service.dart\` → \`generatePlaylistMeta()\`
- \`lib/providers/quick_playlists_provider.dart\`

## 🏗️ Types de playlists
- "Énergie du matin" (mood: energetic, 6h-10h)
- "Détente" (mood: chill, tempo < 90bpm)
- "Redécouvertes" (non écouté depuis > 30j)
- "Top de la semaine" (play count 7 derniers jours)

## ⚠️ Dépendances
Requiert #issue-3.1 + #issue-1.3 (Playlist SSOT)

## ✅ Acceptance Criteria
- [ ] 4 types de playlists générés automatiquement
- [ ] Mise à jour quotidienne via WorkManager
- [ ] Fallback SQL si Gemma absent
- [ ] Playlists visibles sur home_screen

## 🌿 Branch
\`feat/smart-auto-playlists\`
"@

Write-Host "  ✅ Issue 3.3 créée"

# ISSUE 3.4
gh issue create --repo $REPO `
  --title "[FEATURE] Enrichissement automatique des métadonnées au démarrage" `
  --label "phase:3-intelligence,priority:P2,type:feature" `
  --body @"
## 🎯 Objectif
Déclencher l'enrichissement des pistes non-reconnues en background via WorkManager.

## 📁 Fichiers
- \`lib/core/services/work_manager_service.dart\`
- \`lib/services/recognition_queue_service.dart\`
- \`lib/core/services/startup_scan_policy_service.dart\`

## 🏗️ Politique de déclenchement
- Démarrage: enrichir max 50 pistes non traitées
- Background: enrichir le reste (WorkManager, toutes les 6h)
- WiFi only: configurable dans \`EnrichmentSettings\`

## ⚠️ Notes techniques
- WorkManager constraint: NetworkType.CONNECTED
- Traitement en Isolate (ne pas bloquer l'UI)

## ✅ Acceptance Criteria
- [ ] Tâche WorkManager enregistrée au démarrage
- [ ] Enrichissement background sans impact UI
- [ ] Respecte \`wifiOnly\` de EnrichmentSettings

## 🌿 Branch
\`feat/background-metadata-enrichment\`
"@

Write-Host "  ✅ Issue 3.4 créée"

Write-Host "`n📝 Création des issues Phase 4 — Production..." -ForegroundColor Green

# ISSUE 4.1
gh issue create --repo $REPO `
  --title "[FEATURE] Android Auto — support lecture audio en voiture" `
  --label "phase:4-production,priority:P3,type:feature" `
  --body @"
## 🎯 Objectif
Intégrer Mudoo dans Android Auto.

## 📁 Fichiers
- \`android/app/src/main/AndroidManifest.xml\`
- \`android/app/src/main/res/xml/automotive_app_desc.xml\` (NOUVEAU)
- \`lib/services/unified_audio_service.dart\` → vérifier \`onGetRoot()\` / \`onLoadChildren()\`
- \`lib/services/intent_handler_service.dart\`

## ⚠️ Notes techniques
- \`MediaBrowserServiceCompat\` déjà fourni par BaseAudioHandler
- Ne pas modifier \`AndroidManifest.xml\` sans vérification complète

## ✅ Acceptance Criteria
- [ ] App visible dans Android Auto
- [ ] Lecture, pause, skip fonctionnels depuis Auto
- [ ] Now Playing affiché sur écran Auto
- [ ] Testé avec Android Auto test app

## 🌿 Branch
\`feat/android-auto-support\`
"@

Write-Host "  ✅ Issue 4.1 créée"

# ISSUE 4.2
gh issue create --repo $REPO `
  --title "[FEATURE] Firebase Auth — activation et protection des données utilisateur" `
  --label "phase:4-production,priority:P3,type:feature" `
  --body @"
## 🎯 Objectif
Activer Firebase Auth pour le cloud sync et la protection des données.

## 📁 Fichiers
- \`lib/services/auth_service_final.dart\`
- \`lib/services/firestore_service.dart\`
- \`lib/providers/profile_provider.dart\`
- \`lib/models/user_profile.dart\`

## 🏗️ Flows
1. Connexion anonyme (auto)
2. Connexion Google (optionnelle)
3. Déconnexion avec conservation données locales

## ✅ Acceptance Criteria
- [ ] Connexion anonyme automatique au premier lancement
- [ ] Données locales conservées après déconnexion
- [ ] Firebase Auth initialisé avant FirebaseFirestore

## 🌿 Branch
\`feat/firebase-auth-activation\`
"@

Write-Host "  ✅ Issue 4.2 créée"

# ISSUE 4.3
gh issue create --repo $REPO `
  --title "[FEATURE] Cloud Sync — synchronisation playlists et préférences" `
  --label "phase:4-production,priority:P3,type:feature" `
  --body @"
## 🎯 Objectif
Synchroniser playlists et préférences via Firestore (local-first).

## 📁 Fichiers
- \`lib/services/firestore_service.dart\`
- \`lib/data/repositories/playlist_repository_impl.dart\`
- \`lib/services/user_settings_service.dart\`

## 🏗️ Stratégie
- Local first (SQLite SSOT)
- Sync Firestore en background
- Conflict resolution: last-write-wins

## ✅ Acceptance Criteria
- [ ] Playlists synchronisées entre appareils
- [ ] Sync offline → online fonctionnel
- [ ] Aucune perte de données
- [ ] Toggle désactivation dans settings

## 🌿 Branch
\`feat/cloud-sync-playlists\`
"@

Write-Host "  ✅ Issue 4.3 créée"

# ISSUE 4.4
gh issue create --repo $REPO `
  --title "[FEATURE] In-App Purchase — Premium subscription" `
  --label "phase:4-production,priority:P3,type:feature" `
  --body @"
## 🎯 Objectif
Modèle Premium pour fonctionnalités avancées (Cloud Sync, Gemma IA, Égaliseur avancé).

## 📁 Fichiers à créer
- \`lib/services/purchase_service.dart\` (NOUVEAU)
- \`lib/providers/premium_provider.dart\` (NOUVEAU)
- \`lib/ui/screens/premium_screen.dart\` (NOUVEAU)

## ⚠️ Notes techniques
- Package \`in_app_purchase\` (officiel Flutter)
- Vérifier receipt côté serveur via Firebase Functions

## ✅ Acceptance Criteria
- [ ] Subscription achetable via Google Play
- [ ] Features premium débloquées après achat
- [ ] Restauration d'achat fonctionnelle
- [ ] Testé en sandbox

## 🌿 Branch
\`feat/in-app-purchase-premium\`
"@

Write-Host "  ✅ Issue 4.4 créée"

# ISSUE 4.5
gh issue create --repo $REPO `
  --title "[INFRA] Optimisation performance — profiling et réduction mémoire" `
  --label "phase:4-production,priority:P3,type:infra" `
  --body @"
## 🎯 Métriques cibles
- Démarrage à froid: < 3s
- Chargement librairie 10K tracks: < 2s
- RAM en lecture: < 150 Mo
- Pas de jank (< 16ms/frame)

## 📁 Fichiers à auditer
- \`lib/core/services/initialization_manager.dart\` → paralléliser steps
- \`lib/providers/library_provider.dart\` → lazy loading
- \`lib/services/unified_audio_service.dart\`
- \`lib/core/services/performance_monitor.dart\` → activer

## ✅ Acceptance Criteria
- [ ] Performance Monitor actif en debug
- [ ] Rapport DevTools annexé à la PR
- [ ] Démarrage < 3s sur appareil mid-range
- [ ] Aucun Memory Leak
- [ ] \`flutter build apk --release --obfuscate\` réussi

## 🌿 Branch
\`infra/performance-profiling-optimization\`
"@

Write-Host "  ✅ Issue 4.5 créée"

# ISSUE 4.6
gh issue create --repo $REPO `
  --title "[INFRA] Release pipeline — CI/CD GitHub Actions + déploiement automatique" `
  --label "phase:4-production,priority:P3,type:infra" `
  --body @"
## 🎯 Objectif
Mettre à jour et valider le pipeline CI/CD release.

## 📁 Fichiers
- \`.github/workflows/release.yml\` → \`FLUTTER_VERSION: "3.41.4"\`
- \`.github/workflows/qa_pipeline.yml\`
- \`android/app/build.gradle.kts\`

## 🏗️ Étapes du pipeline
1. \`flutter analyze --no-fatal-infos\`
2. \`flutter test\`
3. \`flutter build apk --release --obfuscate\`
4. Upload APK sur GitHub Releases
5. Firebase Hosting deploy

## ⚠️ Secrets requis
\`KEYSTORE_BASE64\`, \`KEYSTORE_PASSWORD\`, \`KEY_ALIAS\`, \`KEY_PASSWORD\`

## ✅ Acceptance Criteria
- [ ] Pipeline déclenché par \`git tag v*\`
- [ ] \`flutter analyze\` passe
- [ ] APK signé produit automatiquement
- [ ] FLUTTER_VERSION mis à jour à 3.41.4

## 🌿 Branch
\`infra/update-release-pipeline\`
"@

Write-Host "  ✅ Issue 4.6 créée"

Write-Host "`n✅ TERMINÉ — 22 issues créées sur $REPO" -ForegroundColor Green
Write-Host "👉 https://github.com/users/wenslyferdinand-Mudoo/projects/1" -ForegroundColor Cyan
