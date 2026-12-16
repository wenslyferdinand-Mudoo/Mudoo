# MUDOO — PLAN MAÎTRE DE PERFECTIONNEMENT (Niveau Expert Senior)

> **Source** : Audit complet en mode lecture seule (Juillet 2026) + `ARCHITECTURE_AUDIT_REPORT.md` + `REFACTORING_PLAN.md` + `CHECKLIST_PLAYSTORE.md` existants.
> **Règle d'or (RULES.md)** : ne jamais supprimer une fonctionnalité qui fonctionne, ne jamais dupliquer, ajouter uniquement ce qui manque réellement, code prêt production uniquement.
> **Statut global** : 🔴 En cours — 17/55 étapes terminées (~31%)

---

## 📋 COMMENT UTILISER CE PLAN (workflow obligatoire à chaque étape)

Pour **chaque étape** ci-dessous, suivre strictement cet ordre :

1. **Lire** le code concerné avant toute modification (jamais de modification à l'aveugle).
2. **Corriger** — modification minimale, ciblée, sans supprimer de fonctionnalité existante.
3. **Tester** :
   - `flutter analyze --no-fatal-infos` → doit retourner `No issues found!`
   - Si applicable : test unitaire/widget concerné dans `test/`
   - Si applicable : vérification manuelle sur device/émulateur
4. **Mettre à jour ce fichier** : cocher `[x]`, changer le statut `🔴 À faire` → `✅ Terminé`, ajouter la date.
5. **Sauvegarder dans les memories** (`create_memory`) : titre = nom de l'étape, contenu = ce qui a été fait, fichiers modifiés, résultat du test. Ne créer qu'une seule memory par étape (mettre à jour si elle existe déjà).
6. **Ne jamais passer à l'étape suivante** si le test de l'étape courante échoue.

**Légende statut** : 🔴 À faire · 🟡 En cours · ✅ Terminé · ⏸️ Bloqué (raison à documenter)

---

## PHASE 0 — RESTAURATION (fichiers qui fonctionnaient et ont été perdus/écrasés)

> Objectif : avant tout nettoyage, vérifier qu'aucune régression involontaire n'a eu lieu suite à un ancien reset/checkout Git, et restaurer si nécessaire.

- [x] **0.0** ✅ **Snapshot de sécurité** — Terminé 2026-07-14. Branche `backup-before-perfection` + tag `mudoo-pre-perfectionnement-v1` créés. `pubspec.lock.backup-pre-perfection` sauvegardé. ⚠️ `git status` révèle 20 fichiers modifiés non commités (main.dart, unified_audio_service.dart, database_service.dart, player_screen.dart, etc.) — à traiter en 0.1.
- [x] **0.1** ✅ 12 fichiers supprimés identifiés dans `lib/` depuis le début du dépôt (`git log --diff-filter=D`).
- [x] **0.2** ✅ Classification : `home_screen/library_screen/player_screen/profile_screen.dart` (+ variantes `_final`/`_optimized`) remplacés par `lib/ui/screens/*.dart` ; `lyrics_service.dart` et `playlist_service.dart` restaurés (voir 0.3) ; `main_new.dart` superseded par `lib/main.dart`. **0 perte réelle.**
- [x] **0.3** ✅ Commit `3e5fed1` confirmé : `lib/core/services/lyrics_service.dart` (466 lignes) et `lib/core/services/playlist_service.dart` (392 lignes) restaurés et présents actuellement.
- [x] **0.4** ✅ Aucune restauration nécessaire (0 perte réelle confirmée en 0.2/0.3).
- [x] **0.5** ✅ Liste finale : **Remplacés** = `home_screen.dart`, `home_screen_final.dart`, `home_screen_optimized.dart`, `library_screen.dart`, `library_screen_final.dart`, `library_screen_optimized.dart`, `player_screen.dart`, `player_screen_optimized.dart`, `profile_screen.dart`, `main_new.dart` (10). **Restaurés** = `lyrics_service.dart`, `playlist_service.dart` (2).

### 📌 Recommandations Phase 0
- Les doublons `_final`/`_optimized` déjà couverts par Phase 2 (nettoyage code mort) — pas d'action supplémentaire ici.
- `lyrics_service.dart` et `playlist_service.dart` existent maintenant en double emplacement (`lib/core/services/` ET `lib/features/.../services/`) — à trancher en Phase 2 (lequel est le SSOT actif).

---

## PHASE 1 — CORRECTIONS CRITIQUES (bugs mémoire & stabilité)

> Impact utilisateur direct, priorité absolue. Référence : Analyse 4 de l'audit.

- [x] **1.1** ✅ **BUG-1 CRITIQUE** — Terminé 2026-07-22. `addListener()` retiré de `build()` dans `lib/ui/widgets/common/music_player_widget.dart`. Listener déplacé dans `initState()` (méthode nommée `_onIsPlayingChanged`, référence stable), retiré proprement dans `dispose()`. Logique interne du callback conservée à l'identique. API publique et comportement UI inchangés. `flutter analyze --no-fatal-infos` : 0 issue. Aucun test existant ne couvrait ce widget (rien à exécuter).
- [ ] **1.2** 🔴 **BUG-2 MAJEUR** — Ajouter le `removeListener()` manquant dans `dispose()` de `lib/ui/widgets/common/mini_player_widget.dart` (listener posé ligne 39, jamais retiré).
- [ ] **1.3** 🔴 **BUG-3** — Vider explicitement ou supprimer proprement `lib/ui/screens/now_playing_screen.dart` (fichier vide de 2 octets, source de confusion avec `futurist_now_playing_screen.dart` qui est l'écran réellement actif).
- [ ] **1.4** 🔴 **BUG-6** — Corriger `forceUnload()` côté Kotlin (`GemmaInferenceService.kt`) pour éviter le risque ANR si appelé pendant une inférence active sur le thread principal (`runBlocking` sécurisé).
- [ ] **1.5** 🔴 **BUG-5** — Ajouter `@Volatile` sur `llm` et `downloadJob` dans les classes Kotlin Gemma concernées (`GemmaInferenceService.kt`, `GemmaModelManager.kt`).
- [ ] **1.6** 🔴 Ajouter un timeout anti-freeze sur `GemmaInferenceService.infer()` côté Dart (le service a déjà un `.timeout(_timeout)` dans `ai_enrichment_service.dart` — vérifier que **tous** les appelants l'utilisent, pas seulement celui-ci).
- [ ] **1.7** 🔴 **BUG-7 — Audio ne reprend pas après interruption** (reproduit sur device Samsung S9+, Android 10, 2026-12-06). Symptôme : la lecture s'arrête quand un son de notification/statut WhatsApp apparaît et **ne reprend pas automatiquement**. Cause identifiée dans `lib/services/unified_audio_service.dart::_initAudioSession` (l.180-195) : à la fin d'interruption, la condition `isPlaying.value` est déjà `false` puisque `pause()` a été appelé au `begin` → `play()` n'est jamais appelé. Correctif attendu : mémoriser `_wasPlayingBeforeInterruption` au `begin`, et au `end` reprendre si ce flag est vrai (et idéalement pour `duck` aussi, ou distinguer les types). Vérifier aussi `audio_player_service.dart` (même pattern, l.100) et le comportement `becomingNoisyEventStream`. Test manuel : lecture en cours → statut/notification WhatsApp → la lecture doit reprendre.

---

## PHASE 2 — CONSOLIDATION ARCHITECTURE (dette technique documentée)

> Référence : `ARCHITECTURE_AUDIT_REPORT.md` + `REFACTORING_PLAN.md` déjà écrits par l'équipe, jamais exécutés.

### 2.1 Service Audio — Unification (SSOT déjà = `UnifiedAudioService`)
- [ ] **2.1.1** 🔴 Vérifier (grep imports) qu'aucun code actif n'importe `audio_service.dart`, `audio_service_final.dart`, `audio_service_new.dart`, `mudoo_audio_service.dart`, `audio_player_service.dart`.
- [ ] **2.1.2** 🔴 Si confirmé orphelins à 100%, les déplacer dans un dossier `lib/_deprecated/` (jamais suppression directe sans validation utilisateur explicite) — ou proposer suppression à l'utilisateur avec la liste exacte.

### 2.2 Authentification — Unification
- [ ] **2.2.1** 🔴 Déterminer laquelle de `auth_service.dart` / `auth_service_final.dart` est réellement importée par les écrans de login actifs.
- [ ] **2.2.2** 🔴 Fusionner les améliorations de la version orpheline dans la version active si des différences fonctionnelles existent (lecture comparative des deux fichiers avant toute action).

### 2.3 MILESTONE 1 — Database Consolidation vers `MudooDatabase` (SQLite + FTS5)

> Cible validée : `MudooDatabase` (`lib/core/database/database_service.dart` + `database_schema.dart`) — schéma le plus complet (13 tables + FTS5 tracks/lyrics/playlists + triggers + index perf). **Ne pas confondre avec `services/database_service.dart` (classe `DatabaseService`, différente, legacy).**

**AUDIT (terminé)** — 3 bases SQLite concurrentes + Hive identifiées :
| Implémentation | Consommateurs | Décision |
|---|---|---|
| `MudooDatabase` ✅ | 13 fichiers (library_provider, artwork_repository features/, playlist_repository, track_dao, playlist_dao, ai_dj_service, analytics_service, audio_fingerprint_service, local_share_service, lyrics_service core/, media_scanner_service, playlist_service core/, recommendation_engine) | **Cible finale** |
| `SQLiteHelper` (core_engine/storage) | 6 fichiers restants (wrapped_analytics_engine, fingerprint_repository, metadata_enrichment_service, track_enrichment_repository, playback_workflow, background_maintenance_workflow) — ~~artwork_cleanup_service~~, ~~smart_playlist_engine~~, ~~lyrics_repository~~, ~~artwork_repository data/~~ migrés | À migrer vers `MudooDatabase` |
| `DatabaseService` (services/, legacy) | 10 fichiers (user_profile_service, recognition_queue_service, persistence_engine, language_correction_service, artwork_cleanup_service, enrichment_applier_service, cover_art_fetch_service, initialization_manager, language_detection_worker, language_repository) | À migrer vers `MudooDatabase` |
| `HiveDatabaseService` | 1 fichier (initialization_manager, init only) | À justifier ou supprimer |

**🔴 Duplications fonctionnelles critiques à trancher AVANT migration** :
- ~~Artwork : `features/metadata/repositories/artwork_repository.dart` (MudooDatabase) vs `data/repositories/artwork_repository.dart` (SQLiteHelper) — **2 implémentations concurrentes du même concept**.~~ **Résolu en 2.3.1.c** : store disque renommé `ArtworkFileStore`, résolveur migré sur `MudooDatabase`.
- Lyrics : `core/services/lyrics_service.dart` (MudooDatabase) vs `features/lyrics/lyrics_repository.dart` (SQLiteHelper).
- Playlists : `core/services/playlist_service.dart` (MudooDatabase + clés SharedPreferences `mudoo_playlists`) vs `features/playlist/repositories/playlist_repository.dart` (MudooDatabase, propre).
- `artwork_cleanup_service.dart` accédait **simultanément** à `SQLiteHelper` ET `DatabaseService().getDatabase()` — 2 bases dans le même fichier. **Partiellement résolu en 2.3.1.c** : `artwork_covers` désormais lu via `MudooDatabase` ; subsiste la source `tracks.album_art_path` via legacy `DatabaseService` (couvert par 2.3.3).

**Étapes de migration (ordre de risque croissant)** :
- [x] **2.3.1** ✅ Analyse complète des 3 duplications réalisée → voir `MILESTONE_1_DUPLICATIONS_ANALYSIS.md`. Validée par l'utilisateur. Ordre migration : Lyrics → Playlists → Artwork.
  - [x] **2.3.1.a** ✅ **Lyrics migré** : `features/lyrics/lyrics_repository.dart` utilise désormais `MudooDatabase` (au lieu de `SQLiteHelper`). Schéma étendu (`database_schema.dart`/`database_service.dart`, `MEDIA_LIBRARY_DB_VERSION` 2→3) : colonnes `lyrics.format`/`lyrics.is_user_edited` ajoutées, table `lyric_lines` créée, migration `_onUpgrade` v2→v3 pour les installs existantes. **Bug pré-existant corrigé** : `lyrics_fts` utilisait `content_rowid=track_id` (TEXT) au lieu de `id` (INTEGER) — invalide pour FTS5, aurait crashé au premier insert. Fix appliqué au schéma + triggers + `MudooDatabase.searchLyrics()`. `core/services/lyrics_service.dart` (orphelin, 0 consommateur) supprimé (`git rm`), sa logique FTS a été in fine réutilisée via le fix du schéma. `flutter analyze` : 0 issue. `test/lyrics_parse_test.dart` : 2/2 passent.
  - [x] **2.3.1.b** ✅ **Playlists migré** : couche Clean Architecture morte supprimée (`domain/usecases/playlist/get_playlists_use_case.dart`, `domain/repositories_interfaces/i_playlist_repository.dart`, `data/repositories/playlist_repository_impl.dart` — 0 instanciation confirmée, `base_use_case.dart` conservé car utilisé par playback/library use-cases). **Bug fonctionnel corrigé** : `providers/search_provider.dart` lisait les playlists via `core/services/playlist_service.dart` (store SharedPreferences `mudoo_playlists` jamais alimenté en pratique) au lieu du vrai store SQLite actif — la recherche de playlists était donc toujours vide. Remplacé par `features/playlist/repositories/playlist_repository.dart` (`MudooDatabase`). `core/services/playlist_service.dart` (0 consommateur restant, y compris ses méthodes smart-playlist jamais appelées) supprimé. `SmartPlaylistEngine` (`features/smart_playlist/smart_playlist_engine.dart`, seul reliquat `SQLiteHelper` du domaine playlists, actif via `providers/playlist_provider.dart`) migré vers `MudooDatabase` : colonnes adaptées (`song_id`/`timestamp` → `track_id`/`played_at`), règle `favorites` migrée de la table `favorites` (absente de `MudooDatabase`) vers `tracks.is_favorite`. Table `smart_playlists` ajoutée au schéma (`MEDIA_LIBRARY_DB_VERSION` 3→4, migration `_onUpgrade` v3→v4) pour la persistance des définitions. `flutter analyze` : 0 issue.
  - [x] **2.3.1.c** ✅ **Artwork migré** (2026-11-24) : ambiguïté de nom levée — l'ex-`features/metadata/repositories/artwork_repository.dart` (store disque : `saveArtwork` dédup MD5, dossier `mudoo_art/`) renommé **`ArtworkFileStore`** (`artwork_file_store.dart`, `git rm` de l'ancien) ; consommateurs mis à jour : `media_cache_manager.dart`, `features/metadata/services/cover_art_fetch_service.dart`. Le résolveur UI `data/repositories/artwork_repository.dart` (`ArtworkRepository`, singleton, 4 consommateurs : `track_artwork_widget`, `enrichment_applier_service`, `cover_prefetch_service`) migré de `SQLiteHelper` vers `MudooDatabase` : table `artwork_covers` déjà présente dans le schéma (v5), `ConflictAlgorithm.replace` ajouté sur les insert (équivalent du comportement `SQLiteHelper.insert`). **Bug pré-existant corrigé** : `artwork_covers` n'était jamais créée dans `SQLiteHelper._migrateV1toV2` → `saveCustomArtwork`/`removeCustomArtwork`/`repairAfterRescan` throwaient `SqliteException` (et `artwork_cleanup_service` loggait une erreur silencieuse à chaque run). **Aucune perte de données** : la table n'ayant jamais existé dans `mudoo.db`, il n'y avait rien à migrer (confirmé par `MUDOO_DATABASE_SSOT_AUDIT.md` §Artwork "SQLiteHelper has no artwork_covers"). `artwork_cleanup_service.dart` : source 1 (`artwork_covers`) basculée sur `MudooDatabase` — ne touche plus `SQLiteHelper` (sa source 2 `tracks.album_art_path` via legacy `DatabaseService` reste, traitée en 2.3.3). `dart analyze` sur les 5 fichiers touchés : 0 issue. `flutter analyze` global : 69 issues **identiques à la baseline HEAD** (pré-existantes, WIP migration e8ac1ff — aucune nouvelle).
- [ ] **2.3.2** 🔴 Migrer les consommateurs restants de `SQLiteHelper` vers `MudooDatabase` (ajout des tables manquantes dans `database_schema.dart` si besoin : `recognition_queue`, `enrichment_queue`, `wrapped_snapshots`, `dj_sessions`, `share_packages` — `smart_playlists` déjà ajoutée en 2.3.1.b, `artwork_covers` en v5). Restent : `wrapped_analytics_engine`, `fingerprint_repository`, `metadata_enrichment_service`, `track_enrichment_repository`, `playback_workflow`, `background_maintenance_workflow` (`lyrics_repository`, `smart_playlist_engine`, `artwork_repository data/` et la partie SQLiteHelper d'`artwork_cleanup_service` déjà migrés en 2.3.1.a/b/c).
- [ ] **2.3.3** 🔴 Migrer les 10 consommateurs de `DatabaseService` (services/) vers `MudooDatabase`, y compris la logique en stash (`getCurrentUser/upsertUser/setDbPreference/addFavorite` → à réimplémenter nativement en SQLite, PAS en SharedPreferences).
- [ ] **2.3.4** 🔴 Documenter/justifier `HiveDatabaseService` (usage réel ?) ou le supprimer si redondant.
- [ ] **2.3.5** 🔴 Vérifier que tous les Repositories n'utilisent plus que `MudooDatabase`.
- [ ] **2.3.6** 🔴 Supprimer `SQLiteHelper` et l'ancien `DatabaseService` (services/) uniquement après validation complète (2.3.1-2.3.5) et zéro régression.
- [ ] **2.3.7** 🔴 `flutter analyze` + tests + rapport final (fichiers modifiés/supprimés, risques, perf avant/après).

### 2.4 Widgets dupliqués
- [ ] **2.4.1** 🔴 Confirmer via grep que `widgets/mini_player.dart`, `mini_player_final.dart`, `mini_player_complete.dart`, `widgets/audio_card.dart`, `widgets/audio_card_final.dart` sont bien orphelins (0 import).
- [ ] **2.4.2** 🔴 Proposer leur archivage/suppression à l'utilisateur avec diff de fonctionnalités si des différences notables existent avec les versions actives dans `ui/widgets/common/`.

---

## PHASE 3 — FONCTIONNALITÉS PRÉSENTES MAIS INACTIVES

- [ ] **3.1** 🔴 **Égaliseur** — Décision produit à valider avec l'utilisateur : (A) brancher réellement `AndroidEqualizer` de `just_audio` sur `UnifiedAudioService`, ou (B) documenter clairement dans l'UI que l'égaliseur est visuel uniquement (persistance des préférences) en attendant l'implémentation DSP.
  - [ ] **3.1.a** 🔴 Si option A retenue : intégrer `AndroidEqualizer`/`AndroidLoudnessEnhancer` de `just_audio`, connecter `EqualizerService.bandGains` à l'effet réel, tester sur device.
- [ ] **3.2** 🔴 **Fingerprinting hors ligne** — Clarifier/documenter la dépendance réseau de `music_recognition_api.dart` (contradiction avec `RULES.md` "no external API required"). Rendre le mode offline explicite dans l'UI si l'API reste optionnelle.
- [ ] **3.3** 🔴 **Session Transfer** — Vérifier s'il existe un point d'entrée UI ; si absent, soit l'exposer dans les paramètres, soit documenter son statut expérimental.

---

## PHASE 4 — FIABILISATION SCAN & STOCKAGE

- [ ] **4.1** 🔴 Remplacer la construction de chemin fragile (`externalDir.parent.parent.parent.parent.path`) dans `lib/core/audio_discovery/discovery_engine.dart` par une méthode robuste et testée sur Android 11+ (scoped storage), en conservant `dart:io` mais avec détection de chemin plus sûre (ex: `path_provider` + validation d'existence avec fallback multiple).
- [ ] **4.2** 🔴 Ajouter un log/diagnostic visible si le scan retourne 0 fichier après une tentative complète (alerte utilisateur au lieu d'un échec silencieux).
- [ ] **4.3** 🔴 Tester le scan sur au moins une configuration Android 13/14 (manuel, ou demander confirmation à l'utilisateur qui possède le device).

---

## PHASE 5 — IA GEMMA : SÉCURISATION PRODUCTION

> Référence directe : `CHECKLIST_PLAYSTORE.md` section 4 (items ❌/⏳ restants).

- [ ] **5.1** 🔴 Remplir les checksums SHA-256 réels pour les modèles Gemma E2B et E4B (item 4.8/7.6).
- [ ] **5.2** 🔴 Ajouter un foreground service pour le téléchargement de modèle (anti-Doze Android 12+) (item 4.9/3.4).
- [ ] **5.3** 🔴 Réduire la redondance des 3 appels `checkCompatibility` dans la séquence de chargement (item 4.10 — non bloquant, optimisation).
- [ ] **5.4** 🔴 Ajouter une backpressure/queue limitée sur les appels d'inférence rapides depuis l'UI (risque identifié : "Absence backpressure sur inference queue").

---

## PHASE 6 — ACTIVATION DE LA VISION IA PRODUIT (`MUDOO_GEMMA_AI_VISION.md`)

> Fonctionnalités documentées mais non codées — à construire uniquement après stabilisation des phases 1-5.

- [ ] **6.1** 🔴 Brancher la recherche sémantique : relier `GemmaInferenceService` à `search_provider.dart` / `search_engine.dart`.
- [ ] **6.2** 🔴 Implémenter l'exécuteur d'action function-calling : parser `GemmaResponse.action` côté Dart et router vers les commandes réelles de `UnifiedAudioService` (play/pause/playlist/etc.).
- [ ] **6.3** 🔴 Playlists automatiques générées par IA (mix matin/soir/sport) en s'appuyant sur `SmartPlaylistEngine` existant + enrichissement Gemma.
- [ ] **6.4** 🔴 Créer l'écran dédié IA (diagnostic device, benchmark, modèles installés, progression téléchargement) tel que spécifié dans `MUDOO_GEMMA_AI_VISION.md`.

---

## PHASE 7 — QUALITÉ, TESTS ET VALIDATION FINALE

- [ ] **7.1** 🔴 `flutter analyze --no-fatal-infos` → 0 issue après chaque phase.
- [ ] **7.2** 🔴 Ajouter/compléter les tests dans `test/` pour chaque service corrigé (au minimum : `equalizer_service`, `unified_audio_service` listeners, `discovery_engine` scan).
- [ ] **7.3** 🔴 Revalider intégralement `CHECKLIST_PLAYSTORE.md` — repasser chaque item ⏳/❌ en ✅ un par un, avec preuve (test device ou justification).
- [ ] **7.4** 🔴 Politique de confidentialité + déclaration contenu IA générative pour la soumission Play Store (item 10.6/10.7).
- [ ] **7.5** 🔴 Tests sur devices réels : low-end (4 Go RAM), mid-range, Android 8/10/12/13/14.

---

## PHASE 8 — SÉCURITÉ CRYPTOGRAPHIQUE (LOCAL SHARE)

> Déclenché par une alerte Sentinel (secret cryptographique en dur, sévérité HIGH) sur `lib/core/services/local_share_service.dart`. Traité hors séquence des phases 1-7 vu la sévérité. Rapport complet : `SECURITY_LOCAL_SHARE_KEY_MANAGEMENT.md`.

- [x] **8.1** ✅ **Correctif appliqué**. Secret en dur (`mudoo_share_key_2024`) + chiffrement XOR/MD5 (plus faible qu'un simple AES non authentifié — aucune intégrité, clé dérivée par MD5) retirés de `local_share_service.dart`. Remplacés par :
  - `lib/core/security/secure_key_provider.dart` (nouveau) — secret injecté via `--dart-define=MUDOO_SHARE_SECRET`, jamais commité ; **fail-closed en release** (`StateError` si absent, via `kReleaseMode`) ; fallback debug-only structurellement inatteignable en release ; dérivation SHA-256 → clé AES-256 namespacée par salt.
  - **AES-256-GCM authentifié** (package `encrypt` déjà en dépendance, pas d'ajout) — format versionné `MUD2 + nonce(12 octets, CSPRNG) + ciphertext/tag(16 octets)`.
  - Rétrocompatibilité avec l'ancien format XOR **volontairement abandonnée** : `LocalShareService` a 0 consommateur actuel dans `lib/` (fonctionnalité UI non branchée), et la préserver aurait exigé de garder l'ancienne clé en dur — contradictoire avec le correctif.
  - Tests : `test/local_share_service_crypto_test.dart` (8/8 passés). `flutter analyze --no-fatal-infos` : 0 issue.
- [x] **8.2** ✅ **Audit de sécurité niveau production réalisé** (lecture seule, aucune modification, à la demande explicite de l'utilisateur). Vérification poussée jusqu'au **code source réel** des dépendances (`encrypt-5.0.3` : `AEADParameters` avec tag 128 bits confirmé dans `aes.dart` ; `SecureRandom` basé sur `Random.secure()` confirmé dans `secure_random.dart`) — pas seulement leur documentation.
  - **Résultat** : aucune faille cryptographique identifiée. AES-256-GCM correctement configuré (clé 256 bits, nonce 96 bits CSPRNG unique par appel, tag 128 bits vérifié empiriquement via test de falsification). Conforme OWASP MASVS/MSTG-CRYPTO-2/3/4/6 et NIST SP 800-38D.
  - **Android Keystore analysé et explicitement écarté** pour ce cas d'usage précis : une clé Keystore est non-exportable par design, incompatible avec le besoin fonctionnel de Local Share (déchiffrer sur un appareil B ce qui a été chiffré sur l'appareil A, sans serveur).
  - **Score attribué : 83/100 — Production Ready** (pas encore Enterprise Grade).
  - 4 améliorations réelles identifiées (aucune micro-optimisation) — **décision utilisateur : les 4 retenues, HKDF/PBKDF2/Argon2id/scrypt et Android Keystore explicitement refusés (aucun gain réel pour ce threat model, incompatibles avec le partage cross-device).**
    - [x] **8.2.a** ✅ `secure_key_provider.dart::_resolveRawSecret` — validation de longueur minimale (32 caractères) ajoutée sur `MUDOO_SHARE_SECRET` ; échec `StateError` en release si trop court (même traitement que secret absent) ; toléré avec warning hors release. Doc mise à jour recommandant `openssl rand -hex 32`.
    - [x] **8.2.b** ✅ Ajout de `LocalShareService.encryptForTesting`/`decryptForTesting` (`@visibleForTesting`, délèguent aux méthodes privées réelles) — nécessaire car `exportTrackToFile`/`importFromFile` exigent `MudooDatabase` (sqflite) + `path_provider` non mockables dans l'infra de test actuelle. Nouveau fichier `test/local_share_service_wire_format_test.dart` : teste directement le vrai code d'assemblage/parsing du format binaire (magic, nonce, tranchage).
    - [x] **8.2.c** ✅ Tests ajoutés dans le même fichier : magic absent/invalide, payload trop court/vide, troncature après le header (sans ciphertext/tag), tag GCM altéré, garbage aléatoire de longueur plausible — tous doivent lever une exception (`FormatException` ou échec d'authentification GCM), jamais retourner un texte corrompu silencieusement.
    - [x] **8.2.d** ✅ Procédure de vérification CI documentée dans `SECURITY_LOCAL_SHARE_KEY_MANAGEMENT.md` §5.1 (3 scénarios : sans secret, secret trop court, secret valide — avec mise en garde sur le fait que `LocalShareService` n'a pas encore de consommateur UI donc le crash ne se produit qu'au premier usage réel, pas au lancement). Aucun système CI existant dans le dépôt pour l'automatiser — documentation seule, comme demandé.
  - **Vérification finale** : `flutter analyze --no-fatal-infos` → 0 issue. `flutter test test/local_share_service_crypto_test.dart test/local_share_service_wire_format_test.dart` → **21/21 tests passés** (10 + 11 nouveaux).

---

## 📊 SUIVI GLOBAL

| Phase | Étapes | Terminées | Statut |
|---|---|---|---|
| 0 — Restauration | 6 | 6 | ✅ |
| 1 — Bugs critiques | 7 | 1 | 🟡 |
| 2 — Consolidation architecture | 16 | 4 | 🟡 |
| 3 — Fonctionnalités inactives | 4 | 0 | 🔴 |
| 4 — Fiabilisation scan | 3 | 0 | 🔴 |
| 5 — Sécurisation IA | 4 | 0 | 🔴 |
| 6 — Vision IA produit | 4 | 0 | 🔴 |
| 7 — Qualité & validation | 5 | 0 | 🔴 |
| 8 — Sécurité cryptographique | 6 | 6 | ✅ |
| **TOTAL** | **55** | **17** | 🔴 **~31%** |

> Comptage au niveau feuille : chaque case `[ ]`/`[x]` numérotée compte pour une étape, sous-étapes (`.a`, `.b`…) incluses. Les anciens totaux (47/14) ne comptaient pas les sous-étapes de façon uniforme — d'où l'écart apparent.

---

## 🗒️ JOURNAL DES ÉTAPES TERMINÉES

> Ajouter une ligne ici à chaque étape cochée, avec date + résumé + memory créée.

| Date | Étape | Résumé | Memory créée |
|---|---|---|---|
| 2026-07-14 | 0.0 | Snapshot sécurité : branche `backup-before-perfection` + tag `mudoo-pre-perfectionnement-v1` sur `5dba24c` + `pubspec.lock.backup-pre-perfection` | ✅ |
| 2026-07-14 | 0.0 (suite) | Analyse des 20 fichiers modifiés non commités (diff complet) → 18 sains commités (`f7a477f`), 2 mis en stash (`database_service.dart`, `lyrics_repository.dart`) en attente Milestone 1 Database Consolidation | ✅ |
| 2026-07-14 | 0.0 (vérif) | Confirmé : tag `mudoo-pre-perfectionnement-v1` et branche `backup-before-perfection` pointent bien sur `5dba24c` — réutilisés, rien recréé | ✅ |
| 2026-07-14 | 0.1→0.5 | 12 fichiers supprimés historiques analysés : 10 remplacés (écrans → `ui/screens/`), 2 restaurés (`lyrics_service.dart`, `playlist_service.dart` via commit `3e5fed1`). **0 perte réelle.** Phase 0 clôturée. | ✅ |
| 2026-07-22 | 8.1 | Correctif Sentinel HIGH : secret en dur + XOR/MD5 retirés de `local_share_service.dart`, remplacés par `secure_key_provider.dart` (secret via `--dart-define`, fail-closed release) + AES-256-GCM. Tests 8/8. `flutter analyze` 0 issue. | ✅ |
| 2026-07-22 | 8.2 | Audit sécurité niveau production (lecture seule) du correctif 8.1, vérifié jusqu'au code source des dépendances (`encrypt`, PointyCastle). Score 83/100 — Production Ready. 4 améliorations identifiées (8.2.a-d). | ✅ |
| 2026-07-22 | 8.2.a-d | Décision utilisateur : 4 améliorations retenues, HKDF/PBKDF2/Argon2id/scrypt et Android Keystore explicitement refusés (aucun gain réel). Implémenté : validation longueur min. secret (32 car., fail-closed release), `encryptForTesting`/`decryptForTesting` (`@visibleForTesting`), `test/local_share_service_wire_format_test.dart` (11 tests : round-trip, magic, troncature, tag altéré, garbage), doc CI §5.1 dans `SECURITY_LOCAL_SHARE_KEY_MANAGEMENT.md`. `flutter analyze` 0 issue, 21/21 tests passés. Phase 8 clôturée. | ✅ |
| 2026-07-22 | 1.1 | BUG-1 CRITIQUE corrigé — `lib/ui/widgets/common/music_player_widget.dart` : `addListener()` retiré de `build()` (fuite : un nouveau listener ajouté au singleton `UnifiedAudioService.instance.isPlaying` à chaque rebuild, jamais retiré). Listener unique déplacé dans `initState()` via méthode nommée `_onIsPlayingChanged`, retrait propre dans `dispose()`. Logique interne du callback et `mounted` check conservés à l'identique. API publique et rendu UI inchangés. `flutter analyze --no-fatal-infos` : 0 issue. Aucun test existant ne couvrait ce widget. | ✅ |
| 2026-07-22 | 2.3.1 | Audit des 3 duplications de base de données réalisé et validé → `MILESTONE_1_DUPLICATIONS_ANALYSIS.md`. Ordre de migration acté : Lyrics → Playlists → Artwork. | ✅ |
| 2026-07-22 | 2.3.1.a | **Lyrics migré** vers `MudooDatabase` : `features/lyrics/lyrics_repository.dart` (ex-`SQLiteHelper`). Schéma étendu (`MEDIA_LIBRARY_DB_VERSION` 2→3, colonnes `lyrics.format`/`is_user_edited`, table `lyric_lines`). Bug pré-existant corrigé : `lyrics_fts.content_rowid` pointait sur `track_id` (TEXT) au lieu de `id` (INTEGER). `core/services/lyrics_service.dart` (orphelin) supprimé. `flutter analyze` 0 issue, `test/lyrics_parse_test.dart` 2/2. | ✅ |
| 2026-07-22 | 2.3.1.b | **Playlists migré** : couche Clean Architecture morte supprimée (usecase/interface/impl playlist, 0 instanciation). Bug corrigé : `providers/search_provider.dart` lisait via SharedPreferences `mudoo_playlists` jamais alimenté → recherche playlists toujours vide ; remplacé par `features/playlist/repositories/playlist_repository.dart`. `core/services/playlist_service.dart` supprimé. `SmartPlaylistEngine` migré vers `MudooDatabase` (`song_id`/`timestamp` → `track_id`/`played_at`, règle `favorites` via `tracks.is_favorite`). Table `smart_playlists` ajoutée (`MEDIA_LIBRARY_DB_VERSION` 3→4). `flutter analyze` 0 issue. | ✅ |
| 2026-11-24 | 2.3.1.c | **Artwork migré** : store disque renommé `ArtworkFileStore` (`artwork_file_store.dart`), résolveur `data/repositories/artwork_repository.dart` migré `SQLiteHelper` → `MudooDatabase` (`artwork_covers` déjà en schéma v5, `ConflictAlgorithm.replace` sur insert). Bug corrigé : `artwork_covers` jamais créée dans `SQLiteHelper` → écritures covers custom en échec silencieux. `artwork_cleanup_service` : lecture `artwork_covers` basculée sur `MudooDatabase`. `dart analyze` fichiers touchés : 0 issue ; `flutter analyze` global = baseline HEAD (69 issues pré-existantes WIP). | ✅ |

---

*Ce plan est un document vivant. Il doit être mis à jour à chaque session de travail sur Mudoo, jamais réécrit de zéro.*
