# MUDOO — Journal central des audits et améliorations

> Journal append-only. Ne pas supprimer les anciennes entrées. Toute rectification doit être datée et expliquer la correction.

## Convention obligatoire d'une entrée

Chaque entrée doit contenir :
- Date/heure UTC ;
- type : audit / correction / revue / CI / sécurité / release / décision ;
- auteur affiché GitHub et agent/outillage ayant assisté ;
- validateur humain et autorisation applicable ;
- dépôt, branche, SHA base et SHA HEAD ;
- PR/issue liées ;
- périmètre et fichiers concernés ;
- constats confirmés, points corrects, défauts/anomalies et hypothèses ;
- tests exécutés et résultats exacts ;
- liens CI/logs/artefacts ;
- statut global et risques résiduels ;
- prochaine action et approbation requise.

Un statut PASS/FAIL doit être lié à une preuve. Si les logs ne sont pas disponibles, inscrire NON VÉRIFIÉ et conserver le lien du run.

---

# Entrée MUDOO-LOG-0001 — Initialisation de la mémoire centrale

**Date :** 2026-12-11  
**Type :** documentation / inventaire GitHub / gouvernance  
**Dépôt :** `wenslyferdinand-Mudoo/Mudoo` (privé)  
**Branche documentaire :** `docs/mudoo-project-memory-2026-12-11`  
**Base visée :** `main` ; SHA rapporté comme base des PR consultées : `844487ef8e9de981b1d03a7ab37f37fb329ec25a`  
**Auteur/acteur :** assistant ChatGPT via le connecteur GitHub ; les métadonnées du commit GitHub font foi pour l'auteur de commit affiché.  
**Demandeur / autorisation :** propriétaire du projet, qui a demandé la création d'une mémoire persistante GitHub.  
**Validation humaine finale :** en attente ; PR documentaire à examiner.  
**Modifications applicatives :** aucune.  
**Modifications de `main` :** aucune.

## A. Sources utilisées

1. README.md lu sur `main`, blob SHA `5d41be37aa6de176d44e4e5b47aa8afe0d5281ce`.
2. Issue #121 relue en direct sur GitHub.
3. Issue #13 relue en direct sur GitHub.
4. Issue #18 relue en direct sur GitHub.
5. PR #126, #127, #129, #148, #149 et #150 relues en direct (métadonnées, diff disponible et SHA).
6. Runs GitHub Actions associés aux SHA des PR, événements `pull_request` et `push`.
7. Dossier fourni `MUDOO_Dossier_de_reference.md`.
8. Audit fourni `MUDOO_Audit_Complet_2026-12-06.md`.
9. Plan fourni `MUDOO_PLAN_COMPLEMENTAIRE_PRODUCTION.md`.
10. Contexte utilisateur du projet et autorisations antérieures consignées dans la conversation.

## B. Points confirmés et correctement documentés

- Dépôt principal privé, branche par défaut `main`.
- README : Flutter/Dart, Kotlin Android, SQLite/sqflite, Firebase, Gemma local via MediaPipe, Riverpod et quatre langues ht/fr/en/es.
- README désigne `UnifiedAudioService` comme singleton audio SSOT.
- Issue #121 fixe une gouvernance séquentielle et interdit tout merge/approbation/release sans décision explicite.
- Issue #13 est toujours ouverte ; issue #18 est ouverte.
- Les six PR #126/#127/#129/#148/#149/#150 sont ouvertes, Draft et non fusionnées au moment de l'inventaire.
- Les six PR rapportent le même base SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`.
- Les HEAD et périmètres des PR sont inscrits dans la mémoire principale.
- Plusieurs runs Actions consultés sont en échec ; les logs sont incomplets ou indisponibles pour plusieurs jobs.
- Les paramètres Firebase, données locales, moteur audio, main et releases demeurent protégés par les règles de gouvernance.

## C. Problèmes et divergences détectés

1. **CI globalement non verte sur les SHA consultés.** Plusieurs runs PR/push terminent en failure. Les causes exactes ne sont pas toutes établies.
2. **Logs manquants.** Plusieurs appels de téléchargement des logs ont retourné 404 `BlobNotFound`. Ne pas inventer la cause.
3. **PR #129 — diagnostic d'environnement.** Un log consulté montre `./gradlew: No such file or directory` puis `flutter: command not found` dans le job de diagnostic. Le run global échoue ; les jobs de tests Firebase Rules sont verts, mais QA/régression échouent. Le défaut d'environnement ne doit pas être confondu avec un défaut de code.
4. **Gouvernance désynchronisée.** Issue #121 déclare #127 comme priorité active, alors que six PR Draft sont actuellement ouvertes. Une décision du propriétaire est requise pour clarifier l'ordre effectif ; ne pas changer l'issue sans autorisation.
5. **Persistance ambiguë.** Issue #13 décrit DatabaseService/`mudoo.db`, tandis que les documents d'audit parlent aussi de MudooDatabase/`mudoo_library.db`. Aucune migration ou bascule n'est autorisée avant inventaire et décision.
6. **Sécurité Firebase.** PR #129 non fusionnée ; tests Emulator/two-account et comparaison avec les règles de production restent à revalider. Aucun déploiement n'a été effectué dans cette intervention.
7. **Release readiness.** L'audit du 6 décembre concluait NO-GO ; signature production et tests terrain ne sont pas établis par l'inventaire actuel.

## D. Éléments positifs / ce qui est correct

- La création de la mémoire est isolée dans une branche documentaire ; `main` n'a pas été modifiée.
- L'inventaire a utilisé les métadonnées GitHub courantes pour les PR, issues et runs au lieu de supposer que les instantanés précédents étaient toujours exacts.
- Les PR consultées restent Draft et non fusionnées.
- Les contraintes de non-déploiement, non-migration, non-suppression et non-publication sont conservées.
- Les informations historiques sont étiquetées comme historiques et les causes CI inconnues ne sont pas inventées.

## E. Tests et validations

| Contrôle | Résultat | Preuve / limite |
|---|---|---|
| Lecture README et métadonnées repo | PASS | GitHub, README blob SHA ci-dessus |
| Lecture issue #121, #13, #18 | PASS | appels GitHub effectués |
| Lecture PR #126/#127/#129/#148/#149/#150 | PASS | HEAD, base, Draft, état, diff/métadonnées |
| Inventaire des runs PR/push | PARTIEL / FAIL | plusieurs runs failure ; détail par PR dans la mémoire |
| Téléchargement logs #126/#127/#148/#149/#150 | NON VÉRIFIÉ | plusieurs 404 BlobNotFound |
| Diagnostic log PR #129 | FAIL | `./gradlew` absent et `flutter` non trouvé dans le job consulté |
| Flutter Analyze local | NON EXÉCUTÉ | aucune exécution locale dans cette intervention |
| Flutter tests locaux | NON EXÉCUTÉS | aucune exécution locale dans cette intervention |
| Build Android Debug/Release | NON EXÉCUTÉ | aucune compilation dans cette intervention |
| Test physique | NON EXÉCUTÉ | aucune campagne appareil dans cette intervention |

## F. Résultat

**STATUT : PARTIEL — mémoire initiale créée en préparation, revue PR et validation humaine encore nécessaires.**

Cette entrée ne déclare pas MUDOO prêt pour la production, ne valide aucune PR applicative et ne donne aucune autorisation de merge.

## G. Actions suivantes

1. Relire la PR documentaire et vérifier que les deux fichiers sont complets.
2. Obtenir la validation du propriétaire avant tout merge de cette PR.
3. Après validation, conserver cette mémoire comme référence et l'actualiser à chaque audit/amélioration.
4. Clarifier la priorité active et la coexistence des PR Draft avant de commencer un nouveau chantier applicatif.
5. Pour les échecs CI, récupérer les logs réels et corriger uniquement après identification de la cause.

---

# Modèle d'entrée à recopier pour chaque nouvel audit ou amélioration

## MUDOO-LOG-XXXX — [Titre court]

- **Date UTC :**
- **Type :**
- **Auteur GitHub / acteur :**
- **Agent / outil :**
- **Validateur humain :**
- **Autorisation / périmètre :**
- **Dépôt :**
- **Branche :**
- **Base SHA :**
- **HEAD SHA :**
- **PR / Issue :**
- **Fichiers concernés :**

### 1. CONTEXTE
Objectif, périmètre et environnement.

### 2. ÉTAT INITIAL
Branche, SHA, PR, checks, état local et protections.

### 3. DIAGNOSTIC
- Confirmé :
- Correct / conforme :
- Défauts confirmés :
- Risques / hypothèses :
- Informations non vérifiées :

### 4. ACTIONS
Modifications exactes, fichiers, commits et justification.

### 5. SÉCURITÉ ET RISQUES
Vulnérabilités, régressions possibles, données et rollback.

### 6. TESTS ET VALIDATION
Commandes, logs, tests, builds, CI, appareils. Indiquer explicitement ce qui n'a pas été exécuté.

### 7. RÉSULTAT
RÉUSSI / ÉCHEC / PARTIEL / BLOQUÉ / NON VÉRIFIÉ.

### 8. RISQUES RÉSIDUELS
Problèmes encore ouverts et preuves manquantes.

### 9. ACTIONS SUIVANTES
Tâches, priorité, critères d'acceptation.

### 10. AUTORISATION
Opérations autorisées, interdites et décisions attendues.

### Commentaire GitHub requis
Après l'entrée, publier un résumé dans l'issue #121 avec les liens vers le journal, la PR, les commits et les runs. Publier aussi dans la PR concernée lorsque l'entrée contient une revue spécifique à cette PR.


---

# Entrée MUDOO-LOG-0002 — Résultat CI initial de la PR documentaire #151

**Date :** 2026-12-11  
**Type :** CI / validation documentaire  
**Auteur/acteur :** assistant ChatGPT via le connecteur GitHub ; l'auteur de commit/commentaire affiché par GitHub fait foi.  
**Validateur humain :** en attente.  
**Dépôt :** `wenslyferdinand-Mudoo/Mudoo`  
**Branche :** `docs/mudoo-project-memory-2026-12-11`  
**Base SHA :** `844487ef8e9de981b1d03a7ab37f37fb329ec25a`  
**HEAD SHA :** `b2d64f457b79f33a28920afa5eb68a34d8afdd78`  
**PR :** [#151](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/151)  
**Fichiers :** `docs/MUDOO_PROJECT_MEMORY.md`, `docs/MUDOO_AUDIT_LOG.md`.

## 1. Contexte
Vérifier la PR documentaire après création des deux fichiers de mémoire centrale et journal.

## 2. État initial
PR #151 ouverte, Draft, non fusionnée ; deux fichiers ajoutés ; HEAD ci-dessus.

## 3. Diagnostic
- **Correct :** la PR est isolée sur une branche documentaire, `main` n'a pas été modifiée.
- **Défaut confirmé :** le check GitHub Actions Repository Structure Guard termine en échec.
- **Non vérifié :** cause de l'échec, car les logs du job ne sont pas accessibles (404 `BlobNotFound`) et les étapes détaillées ne sont pas disponibles.
- **Aucune hypothèse n'est présentée comme cause.**

## 4. Actions
Aucune correction du workflow ou des documents après le résultat CI. L'anomalie est enregistrée pour diagnostic.

## 5. Sécurité et risques
Aucun changement de permissions, de secret, de code applicatif, de données ou de configuration Firebase. Ne pas modifier la guard ou sa allowlist sans preuve de la cause.

## 6. Tests et validation
| Contrôle | Résultat | Preuve |
|---|---|---|
| Relecture PR et HEAD | PASS | PR #151 |
| Lecture des deux fichiers sur la branche | PASS | fetch GitHub après création |
| Repository Structure Guard | FAIL | [run 48733572141](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733572141) |
| Logs du job | NON VÉRIFIÉ | job 149808430195, 404 BlobNotFound |
| Flutter Analyze / tests / build Android | NON EXÉCUTÉS | PR documentaire |
| Test physique | NON EXÉCUTÉ | hors périmètre |

## 7. Résultat
**PARTIEL / BLOQUÉ** — la mémoire et le journal existent sur la branche et la PR est ouverte, mais le check obligatoire échoue sans cause récupérable.

## 8. Risques résiduels
La PR ne doit pas être considérée comme validée. Une cause de guard inconnue ne doit pas être contournée.

## 9. Actions suivantes
1. Récupérer les logs complets ou reproduire le Repository Structure Guard.
2. Si une correction est justifiée, la limiter à la cause démontrée et la tracer dans une nouvelle entrée.
3. Faire relire la mémoire par le propriétaire.

## 10. Autorisation
Aucune autorisation de merge, modification du workflow, changement de règles du dépôt ou modification de `main` n'est accordée par cette entrée.


---

# Entrée MUDOO-LOG-0003 — Runs CI supplémentaires de la PR #151

**Date :** 2026-12-11  
**Type :** CI / suivi de PR documentaire  
**Auteur/acteur :** assistant ChatGPT via connecteur GitHub ; métadonnées GitHub faisant foi.  
**Dépôt :** `wenslyferdinand-Mudoo/Mudoo`  
**Branche :** `docs/mudoo-project-memory-2026-12-11`  
**SHA testé :** `e2b3ac2ac1c7e578e8c2e7dfe5a78d1382d86fb9`  
**PR :** [#151](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/151)

## Résultats observés
- [Repository Guard PR run 48733672923](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733672923) : FAILURE.
- [QA push run 48733671354](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733671354) : FAILURE.
- [PR Intelligence push run 48733669719](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733669719) : FAILURE.
- Job Repository Structure Guard ID `149808770097` : log 404 `BlobNotFound`.
- Les runs push ne renvoient aucun job détaillé dans l'API consultée.

## Diagnostic
**FAIL confirmé pour les trois runs ; cause exacte NON VÉRIFIÉE.** Aucun lien causal n'est établi entre le contenu documentaire et ces échecs. Aucun changement de workflow, de règle ou de allowlist n'est tenté.

## Actions
Mise à jour du présent journal et de la mémoire pour conserver les nouveaux identifiants de runs. Cette mise à jour documentaire peut déclencher de nouveaux workflows ; les checks du nouveau HEAD restent à examiner.

## Résultat
**PARTIEL / BLOQUÉ** — documentation présente, validation CI encore en échec sans logs exploitables. PR maintenue Draft.

## Autorisation
Aucune autorisation de merge, de modification de workflows, de changement des paramètres Actions ou de modification de `main`.

---

# Entrée MUDOO-LOG-0004 — Audit technique approfondi du code (lecture seule)

**Date :** 2026-12-11 17:05 UTC  
**Type :** audit / revue de code / architecture / sécurité  
**Dépôt :** `wenslyferdinand-Mudoo/Mudoo` (privé)  
**Branche auditée :** `main` locale  
**SHA de base `origin/main` :** `844487ef8e9de981b1d03a7ab37f37fb329ec25a`  
**SHA HEAD audité :** `6db1a0d48e0ea16c4f3fd6524ac49eea247d5d8a` (commit squash local, PR [#152](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/152) ouverte, non fusionnée au moment de l'audit)  
**Demandeur :** propriétaire du projet (« audit ultra approfondi de l'app, enregistré dans la mémoire »).  
**Agent/outillage :** Devin (Cognition), audit statique par lecture de fichiers, grep et inventaire ; aucune exécution de build, test ou analyse dynamique.  
**Validation humaine finale :** en attente.  
**Modifications applicatives :** aucune (audit strictement en lecture seule ; le présent fichier est la seule écriture).  
**PR/issue liées :** #152 (contenu audité), #13 (persistance SSOT — toujours ouverte), #121 (gouvernance).

## 1. Méthode et limites

Audit statique exhaustif par domaine : inventaire quantitatif, lecture des points d'entrée, traçage des imports pour distinguer code vivant et code mort, inspection des services audio, des deux piles SQLite, de la couche crypto, du code natif Kotlin et des workflows CI. **Aucun test, `flutter analyze`, build ou exécution n'a été réalisé** — toutes les conclusions ci-dessous sont des constats statiques ; les éléments non vérifiables dynamiquement sont marqués NON VÉRIFIÉ.

## 2. Inventaire quantitatif

| Indicateur | Valeur |
|---|---|
| Fichiers Dart (`lib/`) | 325 |
| Lignes Dart + Kotlin (`lib/` + `android/.../player`) | ~91 594 |
| Fichiers Kotlin natifs | 7 (~1 320 lignes) |
| Fichiers de test (`test/`) | 22 |
| Workflows GitHub Actions | 5 (`qa_pipeline`, `release`, `repo_guard`, `pr_intelligence`, `sqlite-regression`) |
| Fichiers `.md` de rapports à la racine | ~20 (README, audits, plans, checklists) |
| Plateformes cibles | android, ios, web, windows, macos, linux |
| `print()` dans `lib/` | 44 occurrences |
| `debugPrint()` dans `lib/` | 31 occurrences |
| TODO/FIXME/HACK explicites | 1 seulement |
| Fichiers Dart > 800 lignes | 20 |
| Dépendances commentées/désactivées dans `pubspec.yaml` | ~15 packages |

## 3. Architecture et gestion d'état

### 3.1 Points confirmés

- **Point d'entrée unique réel :** `lib/main.dart` → `InitializationManager().initialize()` → `ProviderScope` (Riverpod) avec `MudooOrchestrator` + `StateEngine` (framework `core_engine` maison, event-driven).
- **Service audio vivant unique :** `UnifiedAudioService` (`lib/services/unified_audio_service.dart`, 962 lignes) est le SSOT de fait — ~20 importateurs confirmés (`main.dart`, `audio_provider.dart`, `intent_handler_service.dart`, `mini_player_widget.dart`, écrans player/now-playing, `audio_event_bridge.dart`, repositories).
- `UnifiedAudioService` implémente `BaseAudioHandler` (audio_service) et encapsule `just_audio.AudioPlayer` — architecture UI → Riverpod → service → just_audio, conforme à la documentation README.

### 3.2 Défauts / anomalies confirmés

1. **Double système de state management.** `provider` ET `flutter_riverpod` sont tous deux des dépendances actives ; `lib/providers/` utilise Riverpod. La coexistence n'est pas justifiée par un besoin fonctionnel identifié — dette d'architecture.
2. **`lib/futurist_main.dart` est un second entrypoint complet** (MaterialApp + navigation propres) qui importe `services/audio_service.dart` → `audio_service_final.dart`, une chaîne audio parallèle à `UnifiedAudioService`. Hors `main()`, ce code n'est jamais exécuté : ~710 lignes + widgets associés = code mort de fait.
3. **`lib/widgets/` (9 fichiers, ~4 500 lignes : `mini_player*.dart` ×3, `mudoo_widgets.dart` 1 267 l., `audio_card*.dart`, `futurist_widgets.dart`, `debug_console_widget.dart`)** n'est importé que par `futurist_main.dart` et 3 écrans (`equalizer_screen`, `equalizer_tab`, `widget_settings_screen`). Les 3 variantes de mini-player (`mini_player.dart`, `mini_player_complete.dart`, `mini_player_final.dart`) sont des doublons historiques du widget vivant `lib/ui/widgets/common/mini_player_widget.dart`.
4. **Services audio morts confirmés** (aucun importateur trouvé dans `lib/` ni `test/`) : `audio_player_service.dart` (684 l.), `mudoo_audio_service.dart` (736 l.), `audio_service_new.dart`, `audio_player_handler.dart` (classe `AudioPlayerHandler extends BaseAudioHandler` dupliquant le rôle de `UnifiedAudioService`), `persistence_engine.dart`. `audio_service_final.dart` n'est atteint que via la chaîne morte `audio_service.dart` → `futurist_main.dart`/`lib/widgets/`.
5. **Duplication de couches données** : `lib/domain/` (entities, usecases, repositories_interfaces), `lib/data/repositories/` (impls), `lib/data/local/db/` (dao + migrations), `lib/core/database/` (MudooDatabase), `lib/core_engine/storage/` (sqlite_helper), `lib/features/*/repositories` — 5+ emplacements pour la persistance. Cohérent avec le constat de la PR mémoire : l'architecture visée n'est qu'à moitié migrée.

## 4. Pipeline audio

### 4.1 Points corrects

- Interruption audio gérée dans `UnifiedAudioService::_initAudioSession` et `AudioPlayerService` : le correctif BUG-7 (commit `dae31f9`, dans le SHA audité) mémorise `_wasPlayingBeforeInterruption` + `_interruptionActive` au `begin` et reprend au `end` pour les types `pause`/`duck` — correctif ciblé et commenté.
- `GemmaInferenceService.kt` : `Mutex` + `Semaphore(1)` + `withTimeout(30s)` + `@Volatile llm` — l'inférence native est correctement sérialisée.
- `audio_session` correctement configuré (interruptionEventStream, becomingNoisyEventStream mentionné dans le plan BUG-7).

### 4.2 Défauts / risques

1. **`unified_audio_service.dart` fait 962 lignes** et concentre session audio, file de lecture, égaliseur, notifications, intelligence d'écoute — candidat au découpage (readme dit « SSOT » mais le fichier reste un god-object).
2. **`audio_player_service.dart` (mort) contient le même pattern d'interruption** — le correctif BUG-7 y a été dupliqué, ce qui démontre le coût de la duplication : deux implémentations à maintenir pour un service inutilisé.
3. **Égaliseur** : `equalizer_widgets.dart` (754 l.) côté UI ; `EqualizerService` côté core. `equalizer_flutter` et `audio_waveforms` sont commentés dans pubspec pour incompatibilité AGP — l'égaliseur repose sur une implémentation custom non vérifiée dynamiquement (NON VÉRIFIÉ).
4. **`becomingNoisyEventStream`** : le plan BUG-7 demande de vérifier ce flux ; le correctif audité ne montre pas de gestion dédiée dans le diff — point à valider sur device (NON VÉRIFIÉ).

## 5. Persistance SQLite — sujet critique (issue #13)

### 5.1 Confirmé

- **DEUX bases SQLite coexistent au runtime** :
  - `MudooDatabase` (`lib/core/database/database_service.dart`, 806 l.) → `mudoo_library.db` — cible SSOT, PRAGMA WAL/synchronous/foreign_keys corrects, migrations `onUpgrade` avec `PRAGMA table_info` défensif.
  - `DatabaseService` legacy (`lib/services/database_service.dart`, 1 051 l., `@Deprecated`, `mudoo.db`, version 1) — **toujours initialisée au démarrage** : `InitializationManager` étape 5 (`initialization_manager.dart` l.72-75) appelle `DatabaseService().initialize()`.
- Conséquence : double écriture/lecture potentielle, risque de divergence de données tant que la migration SSOT n'est pas terminée — exactement le risque documenté par l'issue #13, **confirmé dans le code**.
- `HiveDatabaseService` est aussi initialisée (étape 4) — troisième magasin (Hive boxes : tracks/settings/playlists via `AppConfig`) en plus de SQLite et SharedPreferences (`PlayHistoryService`, `user_settings_service`).
- `pubspec.lock.backup-pre-perfection` (1 710 lignes) est **commité** à la racine — artefact de sauvegarde versionné par erreur.

### 5.2 Points corrects

- Le legacy `DatabaseService.initialize()` préserve désormais les données en cas d'échec d'ouverture (ne supprime plus la base — correctif PR #123 mergée).
- `MudooDatabase` expose `setDatabaseForTesting` pour l'injection en test.
- `lib/data/local/db/` (dao/migrations) existe pour la nouvelle couche — migration en cours, pas terminée.

## 6. Sécurité et cryptographie

### 6.1 Points corrects (confirmés)

- `SecureKeyProvider` (`lib/core/security/`) : secret de partage injecté par `--dart-define=MUDOO_SHARE_SECRET`, **fail-closed en release** si absent, plus de secret en dur dans les sources — vulnérabilité Sentinel corrigée proprement, avec documentation dédiée (`SECURITY_LOCAL_SHARE_KEY_MANAGEMENT.md`).
- `LocalShareService` : chiffrement AES-GCM (`aes_gcm_encryptor.dart`), checksums SHA-256, format `.mudoo` + QR — tests dédiés présents (`local_share_service_crypto_test`, `wire_format_test`).
- `usesCleartextTraffic="false"` dans AndroidManifest ; permissions ForegroundService typées (`mediaPlayback`, `dataSync`) pour Android 14+.
- `google-services.json` tracké (normal pour Firebase, fichier non sensible par design) ; `key.properties.example` seul versionné — pas de keystore ni secret en clair détecté.
- `Env.apiBaseUrl` pointe vers `api.mudoo.app` — endpoints `data/remote/` existent mais **aucun service métier ne les appelle** (grep : seuls les fichiers gemma/enrichment matchent le motif, aucun `ApiClient()` réel côté features) — backend apparemment non implémenté, surface morte.

### 6.2 Défauts / risques

1. **Vérification SHA-256 des modèles Gemma désactivée de fait** : `GemmaModelManager.kt` — `expectedSha256 = ""` pour E2B et E4B, et `isChecksumValid()` retourne `true` si le hash attendu est vide (l. ~226). Un modèle téléchargé depuis une URL fournie par l'appelant n'est donc **pas intègre-vérifié**. De plus, aucune URL de téléchargement n'est câblée côté Dart (aucun appelant de `startDownload` avec une vraie URL trouvé) — fonctionnalité incomplète à double titre.
2. **`RECORD_AUDIO` + `BLUETOOTH_SCAN`** demandés dans le manifest — à justifier (fingerprinting audio l. `audio_fingerprinting_service.dart` ; à vérifier que les permissions runtime sont effectivement demandées).
3. `requestLegacyExternalStorage="true"` — nécessaire pour anciennes API mais à revalider pour Play Store (targetSdk récent).
4. 44 `print()` subsistent dans `lib/` — fuite potentielle de logs en release si non filtrés (le `Logger` maison existe ; ces print sont des restes).

## 7. Code natif Android/Kotlin

- `MainActivity` : minimal (FlutterFragmentActivity pour audio_service) — propre.
- `GemmaModelManager.kt` (552 l.) : download avec reprise HTTP 206/Range, verrou `downloadLock`, `@Volatile downloadJob`, annulation coroutine, suppression `.part` — durci récemment (commit audité). **Mais** : checksum inopérant (cf. §6.2.1), et `performDownload` utilise `HttpURLConnection` — vérifier que les URLs sont HTTPS (NON VÉRIFIÉ, aucun appelant).
- `GemmaChannel`/`GemmaCompatibilityChecker`/`GemmaInferenceService` : pont MethodChannel propre, inférence sur `Dispatchers.IO`, timeout 30 s.
- `MudooBootReceiver` + `MudooWidgetProvider` (home_widget) présents.
- **Revue iOS non effectuée** (pas de GoogleService-Info.plist trouvé — Firebase iOS probablement non configuré ; NON VÉRIFIÉ).

## 8. UI

- Écrans monolithiques : `futurist_now_playing_screen.dart` **2 960 lignes**, `profile_screen.dart` 2 114, `settings_screen.dart` 2 008, `home_screen.dart` 1 740, `library_screen.dart` 1 428 — au-delà du seuil de maintenabilité.
- `app_localizations.dart` (1 422 l.) + `app_localizations_generated.dart` (963 l.) — double fichier de localisation (généré + manuel ?) à clarifier.
- 4 langues déclarées dans README (ht/fr/en/es) ; `futurist_main.dart` n'en déclare que 3 — incohérence du code mort.
- `lib/ui/theme/app_theme.dart` 983 lignes — theme centralisé, correct.

## 9. Tests et CI

- **22 fichiers de test** concentrés sur services/migration/crypto (~9 dans `test/services`, 2 migration, crypto, smart_playlist, providers, widgets) — **couverture UI quasi nulle** hors `widget_test.dart` ; les écrans de 2 000-3 000 lignes n'ont aucun test dédié.
- `flutter analyze` / `flutter test` : NON VÉRIFIÉ (non exécutés dans cet audit).
- CI : 5 workflows. `qa_pipeline` (analyze + tests sur Flutter 3.41.0) et `sqlite-regression` sont les gates réels ; `pr_intelligence` explicitement non-bloquant ; `repo_guard` bloque artefacts agents/sous-modules/fichiers sensibles — garde-fou pertinent. Les runs récents rapportés dans les LOG-0002/0003 étaient en échec — cohérent avec la PR #152 encore `REVIEW_REQUIRED` + check `sqlite-open-failure` IN_PROGRESS au moment de la rédaction.

## 10. Dette technique synthétisée (priorisée)

| Priorité | Constat | Preuve |
|---|---|---|
| **P0** | Deux bases SQLite live (`mudoo.db` legacy initialisée + `mudoo_library.db`) — divergence de données possible | `initialization_manager.dart` étape 5 ; `services/database_service.dart` @Deprecated encore appelé |
| **P0** | Checksum SHA-256 des modèles Gemma inopérant (`expectedSha256` vide → `return true`) | `GemmaModelManager.kt` ~l.226-233 |
| **P1** | ~5 000+ lignes de code mort audio/UI (`futurist_main`, `lib/widgets/`, 5 services audio non importés) | grep imports : aucun importateur |
| **P1** | Double state management Provider + Riverpod | `pubspec.yaml`, `lib/providers/` |
| **P1** | Backend `api.mudoo.app` / `ApiClient` / `Endpoints` sans appelant métier | `lib/data/remote/` |
| **P2** | God-objects UI (écrans 1 400-3 000 l.) et service audio 962 l. | wc -l |
| **P2** | `pubspec.lock.backup-pre-perfection` versionné ; ~15 deps commentées | racine, `pubspec.yaml` |
| **P2** | 44 `print()` résiduels ; couverture test UI quasi nulle | grep |
| **P3** | ~20 rapports `.md` à la racine — proposer `docs/` (mais `repo_guard` impose une allowlist stricte : toute migration de fichier racine doit mettre à jour `repo_guard.yml`) | `.github/workflows/repo_guard.yml` |

## 11. Éléments positifs confirmés

- Architecture audio unique et réellement utilisée (`UnifiedAudioService`) avec handlers audio_service corrects.
- Durcissement récent de qualité : BUG-7 corrigé proprement, `GemmaModelManager` thread-safe, `SecureKeyProvider` fail-closed, legacy DB préservé à l'ouverture.
- Garde-fous CI réels (repo_guard, sqlite-regression) et convention de journal d'audit append-only respectée.
- PRAGMA SQLite corrects (WAL, foreign_keys) sur la base cible.

## 12. Tests et validations de cet audit

- Inventaire : `find`/`wc -l`/`grep` sur `lib/`, `android/`, `test/`, `.github/` — exécutés, résultats ci-dessus.
- Traçage d'imports : grep des chemins relatifs pour chaque service candidat — exécuté.
- `flutter analyze`, `flutter test`, build : **NON EXÉCUTÉS** — tout verdict de compilation/tests reste NON VÉRIFIÉ.
- Audit strictement statique ; aucune modification de code, aucun merge, aucun déploiement.

## 13. Résultat

**AUDIT TERMINÉ — APP EN ÉTAT « FONCTIONNELLE MAIS DETTE LOURDE »** : le cœur (audio, persistance cible, crypto de partage, Gemma natif) est sain et récemment durci, mais cohabite avec ~5 000 lignes de code mort, une double pile de persistance encore active au démarrage, un backend mort et une couverture de tests concentrée hors UI. Le chemin critique reste la fin de la migration SSOT (issue #13) avant toute release.

## 14. Actions suivantes proposées (aucune exécutée)

1. Finaliser la bascule SSOT : ne plus initialiser `services/database_service.dart` (étape 5 de `InitializationManager`) après inventaire des données `mudoo.db` à migrer — **décision humaine requise, cf. issue #13**.
2. Renseigner `expectedSha256` réels pour E2B/E4B ou supprimer le chemin de téléchargement tant qu'aucune URL n'est câblée.
3. Supprimer le code mort (`futurist_main.dart`, `lib/widgets/` legacy, services audio non importés) dans une PR dédiée — vérifier d'abord `equalizer_screen`/`widget_settings_screen` qui importent `lib/widgets/`.
4. Trancher Provider vs Riverpod ; faire de Riverpod l'unique standard.
5. Remplacer les 44 `print()` par `Logger` ; ajouter `.gitignore` pour `pubspec.lock.backup-*`.
6. Étendre les tests aux écrans critiques (player, library, settings).

## 15. Autorisation

Audit réalisé à la demande du propriétaire. Aucune autorisation de merge, de suppression de code, de migration de base, de modification de `main`, de workflow ou de déploiement n'est déduite de cette entrée. La PR #152 reste soumise à revue humaine et aux règles de protection (historique linéaire, PR obligatoire).

---

# Entrée MUDOO-LOG-0005 — Consolidation #162 : corrections D1/D2, fix UI cœur, validation S9+

**Date :** 2026-12-18  
**Type :** correction de défauts + validation appareil + revue  
**Agent / outil :** Devin (Cognition)  
**Validateur humain :** en attente (PR #162 Draft)  
**Dépôt :** wenslyferdinand-Mudoo/Mudoo  
**Branche :** `integration/p0-pr128-pr160-consolidation`  
**PR :** #162 (Draft, base `main`, `MERGEABLE`, `REVIEW_REQUIRED`)  
**HEAD final :** `cddf138d5bb3adb575965c057b6babf5aad53033`

## 1. CONTEXTE
Suite de la consolidation #128+#160 → #162 (commit `8074bf6`) et de l'audit final READ-ONLY qui avait conclu **NEEDS CHANGES** avec deux défauts : D1 (cascade SQLite REPLACE sur `playlists`) et D2 (SHA-256 Gemma inopérant). Mission : corriger uniquement D1 et D2, puis valider sur appareil réel.

## 2. ÉTAT INITIAL
- Base : `8074bf65d2b051b88250911fd757c91f78ab9ac5` puis `7a5b475` (fix UI intermédiaire).
- Worktree `mudoo-consolidation` propre ; PR #162 Draft, 0 review.

## 3. DIAGNOSTIC
- **D1 confirmé** : régénération de smart playlist — `playlist_tracks` insérés AVANT la ligne parente `playlists`, puis `ConflictAlgorithm.replace` → DELETE implicite + cascade FK vidait les membres fraîchement insérés. Bug FK-787 réel détecté par les nouveaux tests à la première régénération (insertion membres avant parent).
- **D2 confirmé** : `GemmaModelManager.kt` `if (expected.isBlank()) return true` + `expectedSha256=""` → vérification d'intégrité no-op ; promotion écrasait le modèle précédent sans filet.

## 4. ACTIONS
- `playlist_service.dart` : parent `playlists` upserté EN PREMIER (insert si absent / update sinon, `date_created` préservé), membres remplacés ensuite, le tout dans UNE transaction. REPLACE supprimé.
- `playlist_repository.dart`, `track_dao.dart`, `playlist_dao.dart` : délégation aux upserts non destructifs de `MudooDatabase`.
- `GemmaModelManager.kt` : helpers déplacés en `companion object` (testables JVM) — `isValidSha256Hex` (64 hex strict), `verifyFileChecksum` **fail-closed** (vide/malformé/incorrect → false), `computeSha256Hex`, `promoteModelFile` atomique avec `.bak` et restauration de l'ancien modèle en cas d'échec. SHA-256 vérifié sur le `.part` AVANT promotion ; `.part` conservé pour reprise si incomplet, supprimé si checksum invalide.
- `gemma_model_manager.dart` : docstring corrigé.
- `build.gradle.kts` : `testImplementation junit:4.13.2`.
- NOUVEAU `GemmaModelManagerIntegrityTest.kt` (8 tests JVM) ; `mudoo_database_ffi_test.dart` +208 l. (groupe "Smart playlist regeneration" : membres préservés, id stable, obsolètes supprimés, rollback, repository non destructif).
- `futurist_now_playing_screen.dart` : `activeColor` du cœur favori → `Colors.red` (commit `7a5b475`, validé visuellement sur S9+).
- Commits : `7a5b475` (UI), `cddf138` (D1+D2, +498/−104, 9 fichiers).

## 5. SÉCURITÉ ET RISQUES
- Vérification échoue désormais FERMÉE : aucune empreinte inventée. `expectedSha256` reste vide (pas de hash officiel publié par Google) → les modèles se chargent mais ne sont JAMAIS comptés comme vérifiés ; promotion loggée en `Log.w`.
- REPLACE conservé uniquement sur la pivot `playlist_tracks` (enfant, rien ne la référence) et `settings` (pas de FK enfants) — sûr.
- `media_index.dart` (DB dérivée séparée) : REPLACE hors scope.

## 6. TESTS ET VALIDATION
- Local (Flutter 3.41.0) : `flutter test` **193/193 PASS** ; analyze 9 infos / 0 erreur.
- JVM : `GemmaModelManagerIntegrityTest` **8/8 PASS** (Gradle `:app:testDebugUnitTest`).
- CI sur `cddf138` (Flutter 3.41.4, lockfile enforcé) : runs 50329959838 (push) + 50329967322 (pull_request) **SUCCESS** — Analyze, suite complète+FFI, Build Release APK ; Maestro et Firebase Distribution correctement skippés. `pr_intelligence` : échec 0 s pré-existant repo-wide.
- Appareil : debug build installée sur **Samsung Galaxy S9+ (SM-G965U, Android 10)** en update (données préservées) — **cœur favori rouge confirmé visuellement par l'utilisateur**.
- NON EXÉCUTÉ : recette audio/playlists/Gemma complète sur appareil.

## 7. RÉSULTAT
**RÉUSSI** — D1 et D2 corrigés, CI verte réelle, validation UI sur appareil.

## 8. RISQUES RÉSIDUELS
- `expectedSha256` E2B/E4B toujours à pinner depuis un artefact de confiance (décision humaine).
- Recette fonctionnelle complète S9+ (audio background, playlists, Gemma réel) restante.
- Environnements protégés GitHub (`firebase-app-distribution`, `mudoo-production-release`) non vérifiés.
- Disque C: quasi plein (~10 Go libres après purge de caches) ; pagefile Windows monté à 15,5 Go.

## 9. ACTIONS SUIVANTES
1. Revue humaine de PR #162 (candidate au merge à la place de #128).
2. Pinner les SHA-256 réels des modèles après téléchargement depuis la source officielle.
3. Recette complète S9+ sur la branche.
4. Vérifier les environnements protégés et leurs secrets.

## 10. AUTORISATION
Corrections autorisées par le mandat D1+D2 et poussées sur la branche consolidée. Aucun merge, aucune fermeture de PR (#128/#160 conservées), aucune modification de `main`, aucun déploiement, aucun secret touché. L'app existante n'a pas été désinstallée (données S9+ préservées sur refus explicite de l'utilisateur).

### Références
- PR : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/162
- Commits : `8074bf6` (consolidation), `7a5b475` (cœur rouge), `cddf138` (D1+D2)
- Runs CI : 50329959838, 50329967322 — SUCCESS
- Sauvegarde WIP : `fix/sqlite-ssot-audit` → `881ad39d33a9587ee4dcf4e7d65f41f83221825f`

---

# MUDOO-LOG-0006 — 2026-12-18 — Durcissement P0 complet : Gemma fail-closed + DAO schéma réel (branche fix/p0-162-d1-d2-hardening)

## 1. CONTEXTE
Mandat technique P0 : traiter en profondeur D1 (DAO SQLite vs schéma réel) et D2 (chaîne Gemma fail-closed) sur une **branche corrective dédiée** créée depuis `cddf138`, sans toucher `main` ni fusionner la PR #162.

## 2. ÉTAT INITIAL ET SHA
- Base : `cddf138` (HEAD PR #162, CI verte).
- **Nouveau SHA : `2f710a8`** sur `fix/p0-162-d1-d2-hardening` — poussé, CI verte complète (run `50380381102`).
- Environnement local changé : Flutter **3.47.9** (exige Gradle ≥ 8.14) vs wrapper projet 8.11.1 / CI 3.41.4 → builds locaux passés avec `-PskipDependencyChecks` / `--android-skip-build-dependency-validation` ; lockfile/analysis_options/gradle.properties restaurés (bruit env, non commités).

## 3. DIAGNOSTIC
- **D2a** : `performDownload` promouvait le modèle avec un simple `Log.w` quand `expectedSha256` vide — promotion possible sans intégrité.
- **D2b** : `GemmaChannel.loadModel` passait le chemin à `LlmInference` sans aucune vérification SHA-256.
- **D1a** : `TrackDao._toRow`/`PlaylistDao._toRow` écrivaient des colonnes inexistantes (`album_art_path`, `cover_url`, `is_system`, `created_at`) et omettaient les NOT NULL (`file_hash`, `type`, `date_added`) → **chaque écriture DAO échouait et était absorbée par try/catch**.
- **D1b** : `refreshSmartPlaylist` écrivait `type.name` (`dailyMix`, `recentlyPlayed`…) en violation du CHECK `type IN ('manual','smart','favorites','recently_played','recently_added','most_played','discover')` → toutes les régénérations sauf favorites/manual échouaient.
- **D1c** : `upsertTrack`/`upsertPlaylist` réécrivaient `date_added`/`date_created` à chaque update.

## 4. MODIFICATIONS (11 fichiers, +632/−67)
- `GemmaModelManager.kt` : refus de téléchargement sans empreinte valide (`SecurityException`, `.part` conservé) ; mismatch → `.part` supprimé ; `promoteModelFile(temp,dest,sha)` transactionnelle (vérif payload → `.bak` → move → **re-vérif in-place** → backup retiré uniquement si modèle vérifié) ; `recoverInterruptedPromotion` pour crash entre renames ; `deleteModel` nettoie `.bak` ; `verifyFileChecksum` rejette illisible/inhachable.
- `GemmaChannel.kt` : gate d'intégrité avant `LlmInference` → `INTEGRITY_CHECK_FAILED`.
- `database_service.dart` : upserts préservent `date_added`/`date_created`.
- `playlist_service.dart` : mapping `SmartPlaylistType` → valeurs CHECK.
- `track_dao.dart`/`playlist_dao.dart` : réécriture alignée schéma (file_hash via règle MD5 du scanner : bytes sinon path:size:mtime), erreurs **rethrown**.
- `build.gradle.kts` : `testOptions.unitTests.isReturnDefaultValues` (Log not mocked).
- `qa_pipeline.yml` : trigger push ajouté sur la branche corrective.

## 5. SÉCURITÉ ET RISQUES
- **Fail-closed total** : aucun modèle non vérifié ne peut être téléchargé-promu ni chargé. Avec `expectedSha256=""`, Gemma est REFUSÉ au runtime jusqu'à pinning approuvé — volontaire (jamais d'empreinte inventée).
- Gemma reste non câblée dans `MainActivity` (câblage + alignement `protobuf-javalite` = chantier #163 à rebaser sur ce socle) ; le Release vert reste partiellement un artefact du tree-shaking tant que `LlmInference` est inatteignable.

## 6. TESTS ET VALIDATION
- `flutter analyze` : 0 erreur (2 warnings pré-existants).
- `flutter test` : **201/201** (dont 7 nouveaux : DAO×5, rollback réel, mapping CHECK).
- FFI : rollback de `refreshSmartPlaylist` **prouvé dans le vrai parcours** via trigger `RAISE(ABORT)` injecté ; NOT NULL `file_hash` et FK `playlist_tracks` confirmés observables (codes 2067/787).
- JUnit `GemmaModelManagerIntegrityTest` : **14/14** (SHA correct/incorrect/vide/malformé, fichier absent/corrompu/inhachable, refus de promotion, restauration backup, récupération post-crash, gate de chargement).
- CI `50380381102` sur `2f710a8` : Analyze ✓, Tests+FFI ✓, **Release APK (R8) ✓**, Maestro/Distribution skippés.
- S9+ : APK debug installé en **update** (signature identique, aucune donnée perdue) ; `run-as` confirme favoris (`isFavorite:true`), play counts, bibliothèque et SharedPreferences intacts ; lancement sans crash.
- NON VÉRIFIÉ : recette manuelle complète (régénération smart playlist à l'écran, lecture hors-ligne).

## 7. RÉSULTAT
**RÉUSSI** — tous les critères de fin remplis ; PR #162 description actualisée, toujours draft/non fusionnée.

## 8. RISQUES RÉSIDUELS
- `expectedSha256` E2B/E4B à pinner (bloquant voulu, décision humaine requise).
- REPLACE résiduels sur `mudoo.db` legacy (`services/database_service.dart` ×4) — hors scope, à traiter dans la migration SSOT #13.
- `pr_intelligence.yml` : échec 0 s pré-existant repo-wide.
- `main` local reste 1 commit en avance non poussé (`6db1a0d` ≈ contenu #152).

## 9. ACTIONS SUIVANTES
1. Revue humaine → merge #162, puis intégrer `fix/p0-162-d1-d2-hardening`.
2. Rebaser #163 sur le nouveau socle : câblage Gemma + alignement protobuf-javalite (cause racine R8, pas de `-dontwarn`).
3. Pinner les SHA-256 réels depuis l'artefact officiel validé.
4. Recette manuelle complète S9+.

## 10. AUTORISATION
Branche dédiée uniquement ; aucune modification de `main`, aucun merge/fermeture de PR, aucun déploiement, aucune suppression de données S9+ (update debug, signature conservée).

### Références
- Branche : `fix/p0-162-d1-d2-hardening` → `2f710a8`
- PR : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/162
- Run CI : 50380381102 — SUCCESS

# MUDOO-LOG-0007 — 2026-12-19 — Audit exact-SHA, CI et synchronisation des PR

## 1. ACTEUR / AUTORISATION
- Acteur technique : assistant OpenAI GPT-6 via outils GitHub/Notion connectés.
- Validateur humain : propriétaire du projet ; revue humaine indépendante non encore effectuée.
- Mandat : poursuivre la stabilisation étape par étape, préserver les fonctionnalités déjà validées, garder les PR en Draft lorsqu'elles le sont, ne rien fusionner.
- Périmètre réellement modifié : workflow CI sur la branche `ci/manual-android-debug-apk`, base cible de #166, descriptions PR et documentation de suivi. Aucun code applicatif métier, aucune base utilisateur, aucun secret ni Firebase Rules touchés.

## 2. BASELINE ET PREUVES
- `main` confirmé inchangé : `844487ef8e9de981b1d03a7ab37f37fb329ec25a`.
- PR #162 HEAD `f75d8822ab3092de7ec38be8751d938d6ade21c8` :
  - Flutter Analyze : 9 informations, 0 warning, 0 erreur.
  - Flutter/Widget/SQLite FFI : 195/195 réussis sur le run #50424808837.
  - Release APK CI-only : succès ; Repository Guard : succès.
  - Maestro et Firebase App Distribution : skipped.
  - La description de la PR rapporte un update Galaxy S9+ préservant les données ; aucune nouvelle recette physique n'a été effectuée pendant ce log.
- PR #164 HEAD `86d8038307ef63c24f0211be69e8325cf621ad97` : Analyze réussi (9 infos), tests 201/201, build Release réussi. Base PR enregistrée `cddf138`, parent actuel #162 `f75d8822`, `mergeable=false`.
- PR #163 HEAD `061f0edaf4ba4a2bf39d97f26b25c562c6e548de` : Analyze/tests Flutter/FFI réussis ; Release échoue R8/Protobuf ; base PR enregistrée `8074bf6`, parent actuel #162 `f75d8822`, `mergeable=false`.
- PR #166 HEAD `fa2e56780e62fde37d42c46ab5199e47d9566f1d` : Repository Guard réussi. Base retargeted de main vers #162 ; GitHub raw API rapporte `mergeable=true`, `mergeable_state=clean`. Merge ref simulée `8896de36c2941ba6f5497e0529cc3e454d947daa`. Aucun rebase ni merge exécuté.
- PR #167 HEAD `74168b0a31e22fc394ebb66a3fd55d1ad879ccf1` : Repository Guard réussi ; 0 fichier modifié ; UI non commencée.
- PR #169 HEAD `eb0b10399a27e0fdc6e8ccb8b390f2e843f531ee` : Guard réussi ; matrice C échoue (97 problèmes, 71 erreurs, 81 tests passés/54 échoués). Blob localisation identique à #162 : `6949b6f1415833715658829693df23c8ffacfa0d`.

## 3. CI #168 — CORRECTIONS ET PREUVE DU PARSER
Commits sur `ci/manual-android-debug-apk` :
- `12e02b4f2a4846999aa9f8185f2620edd5fcccde` : résumé shell corrigé ; syntaxe PIPESTATUS corrigée.
- `32391d9935875ab1e0d5242f9f16d37e3b0bac0b` : compteurs parsés imprimés dans les logs.
- `b86e05dd0503a87632c9d1e90ca15a7ee6448eb7` : ajout de #162 comme baseline de QA.
- `71924e56c3b1ef8f17c0372ed22abba6bf429e40` : ajout de la merge ref simulée #166/#162 à la matrice.
Preuve parser sur le job #162 du run #50439029620 :
`195 tests passed`, `passed=195 failed=0 status=reported`, `errors=0 issues=9 exit=0`.
Run #50439474224 lancé sur le HEAD `71924e56`, matrice main/C/#162/merge-ref #166 ; en attente au dernier contrôle. Le job APK reste skipped/désactivé.

## 4. SYNCHRONISATION DES SUIVIS
- Fiches Notion #166–#169 créées ; fiches #162–#164 actualisées.
- Registre central mis à jour avec snapshot du 19 décembre et règle permanente de synchronisation des checklists.
- Descriptions GitHub #162/#163/#164/#168/#169 enrichies avec les résultats exact-SHA et les blocages.
- #166 retargeted vers #162 sans rebase, commit de merge ou merge de PR.
- #169 identifiée comme redondante avec #162 ; elle reste ouverte Draft en attente d'une décision de fermeture.

## 5. ÉCHECS ET LIMITES
- Run #50437940624 sur l'ancien HEAD #168 `12e02b4` : main 110 problèmes/84 erreurs ; C 97 problèmes/71 erreurs ; tests 81 passés/54 échoués sur chaque.
- Ces résultats ne doivent pas être réutilisés pour le HEAD #168 plus récent.
- La merge ref #166/#162 n'a pas encore été validée par Analyze/tests au dernier relevé.
- Les PR #163/#164 doivent être réalignées sur le parent #162 courant et revalidées.
- Les IDs stables, migration additive, préservation des relations, tests SQLite FFI spécifiques à A et recette S9+ restent ouverts.
- UI #167 non commencée ; aucun gradient/glow/orbe/lecteur modifié.

## 6. DÉCISIONS ET PROCHAINES ACTIONS
1. Attendre le run #50439474224 ; vérifier les compteurs des quatre références, surtout `refs/pull/166/merge`.
2. Si la merge ref #166 passe, poursuivre l'audit P0 A sans supprimer les comportements existants ; commencer par les appelants d'effacement et les identifiants, puis conception de migration additive/backup/tests FFI.
3. Revoir le diff #163/#164 contre le parent #162 actuel ; réaligner avec preuve, corriger R8/Protobuf sans contourner minification.
4. Maintenir #169 redondante et ne pas la fusionner séparément ; demander décision avant fermeture.
5. Maintenir #167 différée jusqu'à stabilisation P0 ; cartographier les tokens/composants avant toute retouche visuelle.
6. Aucune fusion, rebase, migration, suppression, release ou distribution sans autorisation adaptée.

## 7. ÉTAT FINAL DE L'INTERVENTION
- Aucun merge effectué ; main inchangé.
- Aucun rebase exécuté ; #166 seulement retargeted comme PR empilée sur #162.
- Aucune donnée utilisateur modifiée, supprimée ou réinitialisée.
- Aucun APK distribué, aucun test physique revendiqué.
- Les PR restent Draft lorsqu'elles l'étaient ; #162 conserve son état non-Draft préexistant.

# MUDOO-LOG-0008 — 2026-12-19 — Backup DB legacy et préparation APK diagnostic

## 1. ACTEUR / AUTORISATION
- Acteur technique : assistant OpenAI GPT-6 via GitHub/Notion connectés.
- Mandat : poursuivre l'ordre P0 sans fusion, préserver les comportements validés, mettre à jour les checklists après les changements.
- PR concernées : #166 (scanner/data safety), #168 (CI QA/diagnostic), #151 (mémoire projet).
- Aucun accès aux données utilisateur, aucune suppression/reset réel, aucun merge ou déploiement.

## 2. PR #166 — SAUVEGARDE DE LA BASE LEGACY
- HEAD A courant : `ecdbda5b8aaa544537eb38b7c0a3e027c7595f77`.
- Base PR : #162, SHA `f75d8822ab3092de7ec38be8751d938d6ade21c8`.
- `resetDatabase()` conserve sa signature mais renomme la base legacy et ses sidecars `-wal` / `-shm` vers un backup horodaté. Si un renommage échoue, rollback best-effort des fichiers déjà déplacés ; aucune suppression. Si la réouverture échoue, la sauvegarde reste conservée et l'erreur est propagée.
- Test ajouté dans `test/services/database_service_recovery_test.dart` : vérifie les octets de la DB, WAL et SHM après échec simulé de réouverture.
- Le test est passé dans les 196 tests de la merge ref #166/#162.
- `clearListeningHistory()` reste protégée par confirmation dans Settings ; `clearAllData()` n'a pas de callsite observé dans Settings. Aucun effacement exécuté.

## 3. MERGE REF #166/#162 — PREUVE EXACT-SHA
- Merge ref : `4a287d5b8a635026905ef8f8719ccec7e51fbdce`.
- Parents vérifiés : base #162 `f75d8822` + HEAD A `ecdbda5b`.
- Run #50440855087, job #155636509550 : Analyze réussi (9 informations, 0 warning, 0 erreur) ; tests 196/196 réussis ; exit codes Analyze/Test = 0.
- Le job de build APK diagnostic #155637074720 a démarré après le succès de cette validation ; statut encore en cours au dernier contrôle.

## 4. APK DIAGNOSTIC — IDENTITÉ ET FIREBASE
- Debug : `applicationIdSuffix = ".diag"` → package attendu `com.mudoo.player.diag`, label `Mudoo Diagnostic`.
- Manifest utilise `@string/app_name`; la variante Release conserve `Mudoo`.
- Le `google-services.json` existant a été déplacé sans changement de contenu (blob SHA conservé) vers `android/app/src/release/google-services.json`. Le root config a été retiré ; Debug n'a pas de client Firebase et utilise `MissingGoogleServicesStrategy.IGNORE`.
- Release conserve le client enregistré `com.mudoo.player`. Aucun client Firebase `.diag` n'a été créé et aucune configuration n'a été fabriquée.
- Runtime Debug sans Firebase reste à valider sur appareil ; si Firebase est nécessaire, enregistrer un vrai client `com.mudoo.player.diag`.
- Le workflow #168 exécute les tâches Google Services Release/Debug, construit Release comme non-régression, puis Debug .diag ; vérifie package/label avec aapt et téléverse uniquement le Debug APK + métadonnées.
- Une tentative antérieure de build Debug sur l'ancienne merge ref 31cbe2 a échoué avec le message Gradle `25.0.5.1` sans stacktrace ; cause non établie. Le workflow courant ajoute stacktrace/verbose.

## 5. CI #168
- HEAD workflow : `df16e38e69d40ea1cc70142907facadef15bb80a`.
- Run #50440855087 : #162 exact SHA 195 tests réussis ; merge ref #166 196 tests réussis. Build job #155637074720 en cours.
- Les jobs main et C étaient encore en cours au dernier contrôle ; le workflow global n'est pas déclaré vert.
- Le job APK dépend de la réussite du job de validation merge ref ; il ne construit pas si Analyze/tests échouent.

## 6. LIMITES ET PROCHAINES ACTIONS
1. Terminer le build diagnostic ; inspecter la prévalidation Firebase, le Release build, le Debug build, l'identité réelle package/label et l'artefact.
2. Si l'APK est valide, recette manuelle scanner sur Galaxy S9+ avec l'app `Mudoo Diagnostic` installée à côté de `Mudoo` ; ne pas désinstaller l'app existante, ne pas effacer/modifier ses données, ne pas supprimer de fichiers audio.
3. L'app diagnostic a un sandbox/DB séparé ; elle ne prouve pas la migration des favoris/playlists existants.
4. A3/A4 (IDs stables/migration) restent gelés jusqu'à la preuve scanner sur appareil ; préserver les relations et réaliser ensuite des tests SQLite FFI réels.
5. UI #167 reste différée ; l'orbe, le lecteur et les tokens de marque ne sont pas modifiés.
6. Aucun merge, aucun rebase, aucun déploiement, aucune distribution, aucun test physique revendiqué.

## 7. ÉTAT FINAL
- #166 reste Draft ; #168 reste Draft ; #151 reste Draft.
- `main` inchangé.
- Aucun reset ou effacement exécuté ; aucune donnée utilisateur modifiée.
- Aucun APK distribué ou installé automatiquement.

# MUDOO-LOG-0009 — 2026-12-19 — JDK 21, signature CI et validation APK gated

## 1. CONTEXTE ET AUTORISATION
- Suite autorisée du plan de stabilisation Mudoo.
- PR #166 (scanner/data safety), #168 (workflow CI), #151 (mémoire projet).
- Règles maintenues : aucun merge, aucun changement sur main, aucune donnée utilisateur touchée, aucune suppression/reset réel, aucune installation automatique.

## 2. VALIDATION P0 #166
- HEAD A : `ecdbda5b8aaa544537eb38b7c0a3e027c7595f77`.
- Base #162 : `f75d8822ab3092de7ec38be8751d938d6ade21c8`.
- Merge ref : `4a287d5b8a635026905ef8f8719ccec7e51fbdce`, parents vérifiés #162 + A.
- Run #50441655004, job #155639144548 : Analyze 9 infos/0 warning/0 erreur ; 196/196 tests ; exit codes = 0.
- Le test backup DB/WAL/SHM passe. `resetDatabase()` renomme DB et sidecars en backup horodaté ; aucune suppression ; erreur de réouverture propagée en gardant le backup.

## 3. DIAGNOSTIC BUILD ANDROID — CAUSES ET CORRECTIONS
- Premier échec : le runner fournissait Java `25.0.5.1`, rejeté par `org.jetbrains.kotlin.com.intellij.util.lang.JavaVersion.parse`.
- Correctif CI : Temurin JDK 21 épinglé avant Flutter/Gradle.
- Deuxième échec : la garde du projet exigeait `MUDOO_ALLOW_DEBUG_RELEASE_SIGNING=true` pour une validation Release CI non distribuée.
- Correctif CI : variable définie au niveau du seul job `build-diagnostic-apk`. Le Release APK n'est pas uploadé ni distribué ; seul le Debug .diag est prévu en artefact.
- Run #50441655004, job #155639550514 : JDK21, Java runtime, Flutter setup et pub get réussis ; prévalidation Firebase Release/Debug encore en cours au dernier contrôle. Aucun APK produit à ce stade.
- Ne pas présenter les tâches Google Services ni les builds Release/Debug comme validés tant que le job ne les a pas terminés.

## 4. FIREBASE ET IDENTITÉ DIAGNOSTIC
- `google-services.json` déplacé sans modification vers `android/app/src/release/google-services.json`, root config retiré.
- Release conserve le client Firebase `com.mudoo.player`.
- Debug `.diag` sans client Firebase ; `MissingGoogleServicesStrategy.IGNORE` est configuré. Aucun client Firebase diag fabriqué ou enregistré.
- Debug attendu : package `com.mudoo.player.diag`, label `Mudoo Diagnostic`. Release conserve label `Mudoo`.
- Le workflow doit vérifier les tâches Google Services Release/Debug, construire Release CI-only, construire Debug, puis vérifier package/label via aapt.
- Runtime Debug sans Firebase et scanner sur Galaxy S9+ restent non vérifiés.

## 5. WORKFLOW #168 — ÉTAT COURANT
- HEAD workflow : `ac52d5e3a3575805143b97321bd0b85502447ef8`.
- Repository Structure Guard #50441655015 : succès.
- Manual QA #50441655004 :
  - #162 : 195 tests, succès.
  - merge ref #166 : 196 tests, succès.
  - main et C : encore en cours au dernier contrôle.
  - build diagnostic #155639550514 : prévalidation Google Services en cours.
- Le job APK dépend du succès Analyze/tests de la merge ref ; il n'est pas lancé si cette validation échoue.

## 6. PROCHAINES ACTIONS
1. Terminer #155639550514 et vérifier Firebase Release/Debug, build Release CI-only, Debug .diag, aapt package/label, artefact.
2. Terminer les jobs main et C ; ne pas déclarer le workflow global vert avant leurs résultats.
3. Si APK validé, recette manuelle scanner sur Galaxy S9+ en installant Mudoo Diagnostic à côté de Mudoo ; ne pas désinstaller l'app existante, ne pas toucher aux données ni supprimer de fichiers audio.
4. L'app diagnostic a un sandbox/DB séparé ; elle ne prouve pas la migration des favoris/playlists existants.
5. A3/A4 (IDs stables/migration) restent gelés jusqu'à preuve scanner sur appareil ; ensuite tests SQLite FFI réels et conservation des relations.
6. UI #167 reste différée ; préserver l'orbe, le lecteur et les tokens de marque.

## 7. ÉTAT FINAL
- #166, #168 et #151 restent Draft.
- main inchangé ; aucune fusion/rebase/déploiement.
- Aucun APK distribué ou installé automatiquement.
- Aucun reset/effacement exécuté ; aucune donnée utilisateur modifiée.


---

## MUDOO-LOG-0010 — Audit indépendant read-only — 2026-12-23

Périmètre : GitHub Mudoo + Mudoo-Web, Notion (registre global, centre PR, fiches #127 et #159–#169, audit global), inspection statique des branches et lecture des journaux Actions.

Gouvernance : aucune modification de code, aucun changement sur main, aucune fusion, aucune migration, aucune suppression de données, aucun secret consulté ou affiché. La seule écriture de cette intervention est cet ajout documentaire sur la branche docs/mudoo-project-memory-2026-12-11.

### 1. Gouvernance et divergence des priorités

- GitHub retourne 41 PR ouvertes au 2026-12-23, et non 37.
- Le registre global Notion et l'issue GitHub #121 (https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/121) placent #127 comme priorité active et maintiennent l'issue #13 (https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/13) suspendue.
- Le centre de contrôle Notion conserve une ancienne séquence #162 → #166. Elle diverge de la gouvernance plus récente. Décision recommandée : suivre #127 comme priorité active et ne pas fusionner #162/#166 avant arbitrage explicite.
- Le journal Notion signale une ancienne preuve #127 sur SHA 2d10...; le HEAD GitHub actuel est 5a5f1ce742065b1c061ea778b723d7808f017936. L'ancienne preuve est OBSOLÈTE.
- Le centre Notion indiquait 35 PR ouvertes; la recherche GitHub actuelle en trouve 41. Les PR #170–#172 ne figurent pas dans l'ancien snapshot du centre.
- #165 et #169 sont fermées sans fusion.

### 2. Graphe d'ascendance vérifié

| Relation | Résultat Git réel | Décision |
|---|---|---|
| #126 → #128 | #126 est ancêtre de #128 | #126 est déjà inclus dans la lignée #128 |
| #128 → #162 | #128 est ancêtre de #162 | Ne pas fusionner #128 séparément si #162 est retenue |
| #162 → #164 → #170 | Ascendance directe vérifiée à chaque étape | Chaîne cohérente, sous réserve de l'arbitrage #127/#162 |
| #171 → #172 | Ascendance directe vérifiée | #172 dépend de #171 |
| #170 actuel → #171 | #171 repose sur l'ancien SHA de base d35f..., pas sur le HEAD actuel #170 e1d55... | Rebaser #171 |
| #162 actuel → #166 | Divergence : #166 n'est pas descendant du HEAD #162 f75d... malgré sa base déclarée | Rebaser #166 |
| #162 actuel → #163 | #163 repose sur l'ancien SHA #162 8074...; divergence avec le HEAD actuel | Rebaser ou abandonner |
| #162 actuel → #167 | Divergence et 0 fichier modifié | Aucun contenu UI intégrable en l'état |
| #127 actuel → #160 | #160 repose sur l'ancien SHA #127 b113...; divergence avec le HEAD actuel | Rebaser ou porter les seuls changements retenus |
| #127 actuel → #143 | #143 repose sur un ancien SHA de la lignée #127 a857...; divergence actuelle | Rebaser |
| #124 actuel → #130/#131 | Les deux branches partent de l'ancien SHA #124 c731...; divergence avec #124 actuel cc4a... | Rebaser |
| #124 → #134 | Ascendance directe vérifiée | Test FTS5 rattachable à #124 après validation |
| #129 → #135 | Ascendance directe vérifiée | Test Android rattachable à #129; exécution actuellement bloquée |
| #139 / #158 | Deux branches indépendantes depuis main; chevauchement sur unified_audio_service.dart | Choisir une seule implémentation |
| #144 / #145 | Même ensemble de 3 fichiers modifiés | Doublon probable; comparer le patch |
| #153 / #152 | Branches indépendantes et larges; chevauchements DB, scanner et audio | Ne pas fusionner comme snapshots complets |

### 3. Résultats CI vérifiables

| Vérification | SHA | Run / étape | Résultat et statut |
|---|---|---|---|
| Analyse baseline main | 844487ef8e9de981b1d03a7ab37f37fb329ec25a | [#47924167710](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924167710), job Flutter Analyze (main baseline) | Exit 1; 84 erreurs, 16 avertissements, 10 informations — ÉCHEC |
| Tests main | 844487ef8e9de981b1d03a7ab37f37fb329ec25a | Aucun run exact confirmé | NON VÉRIFIÉ; les 54 échecs allégués ne sont pas reproduits |
| #127 analyse | 5a5f1ce742065b1c061ea778b723d7808f017936 | [#51207274757](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51207274757) | Exit 0; 14 informations, aucune erreur — VALIDÉ |
| #127 tests | 5a5f1ce742065b1c061ea778b723d7808f017936 | [#51207274757](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51207274757) | 194 tests affichés, mais pipeline sans set -o pipefail; code de sortie réel non démontré — NON VÉRIFIÉ |
| #127 Release CI | 5a5f1ce742065b1c061ea778b723d7808f017936 | [#51207274757](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51207274757) | Build CI réussi, signature Debug; artefact non distribuable — VALIDÉ (build CI uniquement) |
| #153 validation | a7d48d79c6b3bafa4a68175d2d9e34cf2e12c204 | [#51433824364](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51433824364) | 187 tests passés, 29 informations, build Debug réussi — VALIDÉ (CI) |
| #159 analyse/tests | eaebbe8c6601189941226107090086584bf3830e | [#50056934350](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50056934350) | 110 diagnostics; 81 tests passés, 54 échoués — ÉCHEC |
| #162 validation | f75d8822ab3092de7ec38be8751d938d6ade21c8 | [#50424808837](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50424808837) | 195 tests passés, 9 informations, build Release CI réussi — VALIDÉ (CI uniquement) |
| #163 Release | 061f0edaf4ba4a2bf39d97f26b25c562c6e548de | [#50185112746](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50185112746) | 216 tests passés; Release échoue à minifyReleaseWithR8 (classes protobuf manquantes) — ÉCHEC |
| #164 validation | 00cd481a5f418f1a69e7fea1874d754699eee176 | [#50659883630](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50659883630) | 216 tests passés, 9 informations, Release CI 131,4 MB — VALIDÉ (CI uniquement) |
| #166 HEAD | ecdbda5b8aaa544537eb38b7c0a3e027c7595f77 | [#50440747756](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50440747756) | Run HEAD en échec — ÉCHEC |
| #166 merge ref | 4a287d5b8a635026905ef8f8719ccec7e51fbdce | [#51316458999](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51316458999) | 196 tests affichés, analyse 9 informations, Release 131,4 MB; parents du merge ref non récupérés — NON VÉRIFIÉ comme preuve de fusion |
| APK diagnostic | Même run #51316458999 | Étape Verify diagnostic APK, ABI, merged manifest and checksum | Échec : ABI native non ARM64 inattendue; upload ignoré — ÉCHEC |
| #168 HEAD | a0ce7e88d567b6bca62e1ac2175b387209800d9d | [#51316496724](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51316496724) | Run HEAD en échec — ÉCHEC |
| #170 | e1d55ffedce9d106b81eee9e4aefdd6ac5a0a60b | [#50861621951](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50861621951) | 216 tests passés, build Release CI réussi — VALIDÉ (CI) |
| #171 | 9c758853143adc943765cabde0c98b75e3f3fa24 | [#50861639834](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50861639834) | 216 tests passés, build Release CI réussi — VALIDÉ (CI sur son SHA, base obsolète) |
| #172 | e9279a59f4ac98aaaa883f712b43b7809d6a3c0a | [#51199517961](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51199517961) | 218 tests passés, 9 informations, Release CI 137,2 MB — VALIDÉ (CI uniquement) |
| #129 règles Firebase | ba7e5ccd319412d83c5547700bfb487b41398c26 | [#47924167710](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924167710) | Job Emulator en succès; 15 cas it() dans la source, résumé numérique absent du journal récupéré — NON VÉRIFIÉ |
| #135 FTS5 Android | b1de47b3d1d9f5a4c4e2d02237bc54f847ee7825 | [#47924374996](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924374996), job 146995637973 | Émulateur introuvable / délai de démarrage; test Android non exécuté — BLOQUÉ |
| Mudoo-Web QA | 6f5eb9b47e4e7f9afc0ab961a4a908070e14ba36 | [#51504405354](https://github.com/wenslyferdinand-Mudoo/Mudoo-Web/actions/runs/51504405354), job 159189232718 | Run en échec; téléchargement du journal retourne 404 BlobNotFound — cause NON VÉRIFIÉE |
| Mudoo-Web Repository Guard | Même SHA | [#51504405508](https://github.com/wenslyferdinand-Mudoo/Mudoo-Web/actions/runs/51504405508), job 159183090375 | Run en échec; journal 404 BlobNotFound — cause NON VÉRIFIÉE |

### 4. Constats de code à traiter

| ID | Sévérité | Preuve statique | Impact / décision |
|---|---|---|---|
| DB-01 | Critique | database_service.dart et sqlite_helper.dart ouvrent chacun mudoo.db dans des répertoires différents; core/database/database_service.dart utilise mudoo_library.db; media_index.dart utilise mudoo_media_index.db | Quatre bases SQLite distinctes; pas de migration unifiée démontrée |
| DB-02 | Majeur | MudooDatabase possède un constructeur privé et un verrou _databaseOpening; les services legacy n'ont pas de verrou équivalent | L'affirmation « MudooDatabase.internal public et course » est incorrecte pour le core actuel; le risque de course demeure dans les services legacy |
| DB-03 | Critique | Dans #162, TrackDao._toRow et PlaylistDao._toRow ne correspondent pas au schéma; erreurs capturées et non propagées | Écritures DAO susceptibles d'échouer silencieusement; la branche #153 corrige une partie du mapping |
| DB-04 | Critique | #153 MediaLibraryService._persistScanResults lance la persistance sans attendre, puis nettoie des lignes; TrackDao.insertAll capture les erreurs | Nettoyage potentiellement exécuté après insertion échouée ou scan partiel |
| DB-05 | Critique | #153 _dedupePersisted supprime les doublons sans remapper les FK; schéma avec ON DELETE CASCADE | Perte possible de liens de playlists, historique et paroles lors d'une canonicalisation |
| DB-06 | Majeur | AudioTrack.generateId(path) dérive l'ID du chemin; canonicalisation changeant le chemin peut changer l'ID | Stabilité réelle sur appareil non démontrée; aucun mapping de migration des références observé |
| PL-01 | Critique | #153 Playlist.toMap() omet tracks; PlaylistService._persist() utilise toMap(); fromMap() reconstruit une liste vide sans cette clé | Ajout de titre non persistant malgré le sélecteur fonctionnel |
| PL-02 | Majeur | PlaylistsScreen tuiles onTap vides; écran absent de la navigation principale | Détail des playlists inaccessible |
| ST-01 | Critique | #153/#162 : main.dart et InitializationManager n'initialisent pas AppEventService / PersistenceEngine; PersistenceEngine.initialize() marque _initialized=true si le service événementiel n'est pas prêt | Le compteur PlayHistoryService.totalPlayCount n'a pas de writer de lecture branché sur le chemin de démarrage observé |
| ST-02 | Majeur | #153 ProfileScreen contient des métriques codées en dur; #172 ajoute un provider analytique, mais totalPlays lit toujours PlayHistoryService | Les valeurs de profil ne prouvent pas une statistique réelle; le streak peut être réel sur #172 mais le total de lectures reste dépendant du writer |
| AU-01 | Majeur | #139 sérialise les interruptions et suit les subscriptions; #158 a des appels async non sérialisés et des subscriptions non conservées | Préférer une seule implémentation; #139 est la meilleure base statique, mais tests runtime requis |
| AU-02 | Majeur | UnifiedAudioService affecte le nouveau currentTrack avant que durée/position soient réinitialisées par le player | Durée périmée possible lors d'un changement rapide de piste |
| MD-01 | Majeur | metadata_service.dart sur main utilise TBPM comme bitrate pour estimer une durée; PR #141 supprime cette estimation incorrecte | Garder la durée inconnue si TLEN/durée fiable absente; ajouter tests de tags |
| REL-01 | Critique | android/app/build.gradle.kts signe Release avec la configuration Debug si secrets de signature absents; release.yml déclenché par tag v* | Interdire toute release distribuée tant que la signature de production et l'approbation ne sont pas garanties |
| REL-02 | Majeur | Le manifeste déclare plusieurs permissions sensibles; manifeste fusionné trouvé dans le run diagnostic, mais providers/authorities non audités en détail | Audit Play Store et validation API/permissions encore requis |
| SEC-01 | Majeur | PR #129 touche 29 fichiers et ne se limite pas aux règles; règles Firestore testées en Emulator, aucun déploiement effectué | Séparer les règles du refactoring DB/CI; vérifier les validations de champs et l'intégrité des compteurs client |
| UI-01 | Mineur | PR #153 a 70 fichiers/62 commits; PR #167 affiche 0 fichier modifié | L'audit complet U1–U17, Semantics et cibles 48 dp n'est pas exécuté |

### 5. Questions appareil

- La mémoire projet rapporte le build 8297678 installé et 952 titres, mais aucun SHA d'APK, versionCode, versionName ou checksum ne relie ce numéro à un artefact GitHub. Build installé : NON VÉRIFIÉ.
- Le rapport physique 62/76 avec 14 échecs n'a pas été rejoué pendant cet audit.
- La série de 12 jours mentionnée dans la mémoire n'est pas une preuve de statistique réelle sur #153 : le ProfileScreen de cette branche contient une valeur codée en dur.
- Le message « Application non installée » n'est pas expliqué par le seul échec ABI du run #51316458999; aucun adb install, INSTALL_FAILED_* ou journal Package Manager n'a été récupéré.
- Les identifiants changés après canonicalisation n'ont pas été comptés sur l'appareil.

### 6. Plan priorisé

- P0 : conserver #127 comme seule priorité active; corriger le gate de tests (pipefail), valider le writer d'écoute et vérifier l'incrémentation sur appareil avec sauvegarde des données.
- P0 : suspendre toute suppression automatique de doublons tant que scan complet, transaction, remappage FK, sauvegarde et rollback ne sont pas garantis.
- P0 : corriger la sérialisation des morceaux de playlist et rendre l'écran/detail réellement navigables.
- P0 : bloquer toute release publique signée Debug; mettre en place la signature Release et une approbation protégée.
- P1 : réconcilier #162/#164/#166 avec la priorité #127; rebaser #166, #163, #171 et les branches issues d'anciens SHA.
- P1 : consolider #139/#158 en une seule machine d'interruptions et ajouter les tests de cycle de vie.
- P1 : corriger la durée TLEN/TBPM et réinitialiser position/durée au changement de piste.
- P2 : exécuter Emulator Suite avec résumé de tests, Android FTS5 sur émulateur fonctionnel, tests DAO réels sqflite_common_ffi, migrations/FK/alias.
- P2 : auditer les permissions Android, le manifeste fusionné et l'accessibilité U1–U17.
- P3 : fonctionnalités WhatsApp audio et mini-player après stabilisation P0/P1.

### 7. État final et arrêt

Résultat global : PARTIEL. Audit statique et collecte CI effectués; plusieurs preuves CI valides; plusieurs gates échouent ou restent non vérifiables. Aucun correctif de code, aucune migration, aucune suppression, aucune fusion, aucun déploiement ni test physique n'a été effectué.

STOP : aucun correctif ne démarre sans validation explicite. Les seules modifications autorisées dans cette intervention sont les ajouts documentaires append-only.


## MUDOO-LOG-0011 — Rectification indépendante des preuves et revalidation — 2026-12-23

**Mode :** audit READ-ONLY. Aucun fichier applicatif, workflow, secret, règle Firebase, donnée utilisateur ou branche `main` n'a été modifié. Cette entrée est un ajout append-only destiné à rectifier les références et statuts ci-dessous. Aucun correctif ni merge n'est autorisé par cette entrée.

### 1. Rectifications de preuve

1. **Baseline main — référence corrigée.** Le run exact est [#51295850855](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51295850855), SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`, job `Validate main (analyze + tests)` #158480452214. Le journal indique Analyze : **84 erreurs, 110 problèmes, exit 1** ; tests : **81 réussis, 54 échoués, exit 1**. Les getters de localisation manquants sont visibles dans `lib/widgets/multi_select_toolbar.dart:130,139,147`. Le run #47924167710 correspond aux tests Firestore de #129, pas à l'analyse de main. Le build Release de main n'a pas été exécuté dans cette matrice : **NON EXÉCUTÉ**.
2. **#168 — deux runs à ne pas confondre.** Le run manuel [#51316458999](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51316458999), HEAD `a0ce7e88d567b6bca62e1ac2175b387209800d9d`, valide les commandes Analyze/tests du merge ref `4a287d5b8a635026905ef8f8719ccec7e51fbdce`, puis échoue au contrôle ABI du Diagnostic APK. Le run #51316496724 est un autre run en échec dont les jobs/logs ne sont pas disponibles. Le job du merge ref vérifie le SHA du commit, mais ne journalise pas les deux SHA parents : selon la règle de preuve, le résultat de tests sur ce merge ref reste **NON VÉRIFIÉ** tant que les parents ne sont pas établis.
3. **Statistiques — correction concernant #172.** Sur le SHA `e9279a59f4ac98aaaa883f712b43b7809d6a3c0a`, `lib/services/unified_audio_service.dart` dans `_setupPlayerListeners` appelle `PlayHistoryService().recordPlayById(pendingTrackId)` lorsque just_audio confirme `playing == true` et qu'un identifiant est en attente. #172 possède donc un writer direct pour le compteur de lectures. Ce mécanisme diffère de #127, qui enregistre une session après accumulation d'écoute (seuil minimal d'une seconde). Il n'y a pas de recette physique ni de preuve d'exécution sur le téléphone. Ne pas affirmer que le writer #172 est absent.
4. **Playlists — portée de la revue.** Le parcours UI vérifié présente des callbacks vides et le menu « Add to Playlist » se limite à fermer le menu. En revanche, l'affirmation précise selon laquelle `Playlist.toMap()` omet `tracks` n'a pas été revalidée dans ce contre-audit avec un fichier et des lignes identifiés : la conserver **NON VÉRIFIÉE** jusqu'à vérification du modèle exact et de son appelant.
5. **#153 — persistance du scan.** Sur `a7d48d79c6b3bafa4a68175d2d9e34cf2e12c204`, `lib/services/media_library_service.dart` lance `unawaited(_persistScanResults(scanned))`, puis `_persistScanResults` insère et supprime les lignes absentes/non canoniques. `lib/data/local/db/dao/track_dao.dart` intercepte les erreurs de `insertAll` et ne les propage pas. Le nettoyage peut donc continuer après une insertion partiellement échouée. `_dedupePersisted` supprime les lignes perdantes sans remappage explicite des relations ; le commentaire affirmant que les références restent intactes n'est pas une preuve de remappage. **Risque P0 — ne pas fusionner #153 avant correction et tests de scan partiel, transaction, FK et rollback.**
6. **Gemma — sauvegarde et blocage fail-closed.** #164 contient bien le mécanisme de backup/rollback Kotlin. Toutefois, `GemmaModelManager.kt:33,38` configure `expectedSha256 = ""` pour E2B et E4B ; le code refuse volontairement téléchargement/promotion/chargement sans empreinte approuvée. `GEMMA.md` indique que l'identité, les URL et les SHA-256 des artefacts restent non vérifiés. Aucun modèle approuvé ni aucune inférence réelle ne sont validés.
7. **#127 — gate de tests.** `.github/workflows/qa_pipeline.yml` sur `5a5f1ce742065b1c061ea778b723d7808f017936` exécute `flutter test ... | tee flutter-test.log` sans `set -o pipefail`. Les 194 tests affichés ne donnent donc pas le code de sortie réel de Flutter : tests **NON VÉRIFIÉS**. Analyze (14 informations, 0 erreur) et build Release CI-only ont des steps réussis. Le bootstrap #127, lui, attache bien `AudioEventBridge` depuis `AppEventService.initialize()`.
8. **#151 documentation.** Le HEAD de la branche documentaire avant cet ajout est `7578487e681c7260983bdae9f91870e783449be8`. Les runs #51514202772 et #51514204418 sont en échec avec jobs/logs indisponibles ; cause **NON VÉRIFIÉE**. Le présent ajout ne change pas ces workflows.

### 2. Checklist de preuve — état exact au 2026-12-23

| Vérification | Statut | SHA | Run / étape | Résultat lu |
|---|---|---|---|---|
| Main Analyze | ÉCHEC | `844487ef8e9de981b1d03a7ab37f37fb329ec25a` | [#51295850855](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51295850855), job 158480452214, steps 6/8 | 84 erreurs, 110 problèmes, exit 1 |
| Main Flutter tests | ÉCHEC | même SHA | même run/job, steps 6/8 | 81 réussis, 54 échoués, exit 1 |
| Main Release build | NON EXÉCUTÉ | même SHA | Aucun build main dans cette matrice | Ne pas conclure « build échoue » sans build réel |
| #127 Analyze | VALIDÉ | `5a5f1ce742065b1c061ea778b723d7808f017936` | [#51207274757](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51207274757), step Analyze | 14 informations, 0 erreur, exit 0 |
| #127 Flutter tests | NON VÉRIFIÉ | même SHA | même run, step Run full Flutter test suite | 194 affichés ; absence de pipefail |
| #127 Release CI-only | VALIDÉ | même SHA | même run, Build Release APK | Step réussi ; signature Debug non distribuable |
| #162 Analyze + tests | VALIDÉ | `f75d8822ab3092de7ec38be8751d938d6ade21c8` | [#51295850855](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51295850855), job 158480454316, steps 6/8 | 9 informations, 0 erreur ; 195 tests, exit 0 |
| #164 Analyze + tests + Release CI | VALIDÉ | `00cd481a5f418f1a69e7fea1874d754699eee176` | [#50659883630](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50659883630) | 9 informations ; 216 tests ; pipefail ; Release CI réussi |
| #153 Analyze + tests + Debug | VALIDÉ | `a7d48d79c6b3bafa4a68175d2d9e34cf2e12c204` | [#51433824364](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51433824364) | 29 informations ; 187 tests ; Debug réussi ; régression SQLite 7 tests |
| #153 sécurité de persistance du scan | ÉCHEC | même SHA | Revue statique : MediaLibraryService / TrackDao | Insertion asynchrone non attendue, erreurs absorbées, nettoyage destructif |
| #164 SHA Gemma approuvés | ÉCHEC | même SHA | `GemmaModelManager.kt:33,38` | SHA vides ; téléchargement/chargement fail-closed |
| #166 merge-ref tests | NON VÉRIFIÉ | `4a287d5b8a635026905ef8f8719ccec7e51fbdce` | [#51316458999](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51316458999), job 158528676145 | 196 tests affichés, 9 informations ; deux parents non vérifiés |
| #168 Diagnostic ABI | ÉCHEC | `a0ce7e88d567b6bca62e1ac2175b387209800d9d` | [#51316458999](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51316458999), build job, step Verify diagnostic APK/ABI/manifest/checksum | ABI natifs non-ARM64 détectés ; artifact non uploadé |
| #129 Flutter tests | VALIDÉ | `ba7e5ccd319412d83c5547700bfb487b41398c26` | [#47924167643](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924167643), Flutter Tests | 192 tests ; pipefail ; exit 0 |
| #129 analyse PR | NON EXÉCUTÉ | même SHA | [#47924168022](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924168022) | Diagnostic Android échoué ; gate d'analyse PR non produit |
| #129 Firestore Emulator | NON VÉRIFIÉ | même SHA | [#47924167710](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924167710) | Job réussi ; résumé numérique absent du log récupéré |
| #170 tests + Release CI | VALIDÉ | `e1d55ffedce9d106b81eee9e4aefdd6ac5a0a60b` | [#50861621951](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50861621951) | 216 tests ; 9 informations ; Android JVM et Release CI réussis |
| #171 tests + Release CI | VALIDÉ | `9c758853143adc943765cabde0c98b75e3f3fa24` | [#50861639834](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50861639834) | 216 tests ; 9 informations ; Release CI réussi ; base en retard d'un commit sur #170 |
| #172 tests + Release CI | VALIDÉ | `e9279a59f4ac98aaaa883f712b43b7809d6a3c0a` | [#51199517961](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51199517961) | 218 tests ; 9 informations ; Android JVM et Release CI réussis |
| Mudoo-Web QA / Repository Guard | ÉCHEC | main Web `e489...` | [QA](https://github.com/wenslyferdinand-Mudoo/Mudoo-Web/actions) / [Repository Guard](https://github.com/wenslyferdinand-Mudoo/Mudoo-Web/actions) | Logs BlobNotFound ; cause NON VÉRIFIÉE |
| Build installé sur Galaxy S9+ | NON VÉRIFIÉ | SHA APK absent | Aucun artifact/versionCode/versionName relié au téléphone | Version et provenance inconnues |
| Recette physique / compteurs scan | NON EXÉCUTÉ | SHA APK absent | Rapport antérieur seulement | 62/76 et 952 morceaux rapportés ; valeurs des trois compteurs absentes |
| Playlist.toMap omet tracks | NON VÉRIFIÉ | — | Fichier modèle et lignes non établis dans ce contre-audit | Ne pas traiter comme défaut confirmé |
| UI U1–U17 / Semantics / 48 dp | NON EXÉCUTÉ | — | Aucun référentiel U1–U17 retrouvé | Audit complet restant |

### 3. Matrice de dépendances et gouvernance

- Inventaire GitHub : **41 PR ouvertes** : #124, #125, #126, #127, #128, #129, #130, #131, #132, #133, #134, #135, #137, #139, #140, #141, #142, #143, #144, #145, #146, #147, #148, #149, #150, #151, #152, #153, #158, #159, #160, #161, #162, #163, #164, #166, #167, #168, #170, #171, #172. #165 et #169 sont fermées. Le registre Notion ne contient pas encore les fiches #170–#172 et ne répertorie pas #165.
- #128 (48/48 fichiers) et #160 (8/8) sont inclus dans le périmètre de fichiers de #162 ; #159 (6/6) est également repris. Ne pas fusionner ces branches séparément.
- #127 et #162 sont divergentes, pas une chaîne parent-enfant : comparaison GitHub 124 commits en avance / 62 en retard, base commune `5ecf70...`, 29 fichiers en commun. Issue #121 maintient #127 comme priorité active ; le centre Notion conserve une ancienne séquence #162. Décision propriétaire requise.
- #164 est enfant direct de #162 (12 commits d'avance, 0 de retard). #170 est enfant direct de #164 (7/0). #171 repose sur une ancienne base #170 et a un commit de retard sur le HEAD #170 actuel. #172 est enfant direct de #171 et descendant de #164 ; il est en retard d'un commit sur #170 actuel. Rebaser et retester avant toute fusion.
- #153 : 70 fichiers / 62 commits ; recouvrements : 38 fichiers avec #162, 23 avec #127, 6 avec #164, 4 avec #166. Branche concurrente à haut risque ; ne pas fusionner en bloc.
- #166 cible #162 mais sa branche source diverge de la base. Le merge ref de test ne remplace pas une preuve des deux parents.
- #129 → #135 et #124 → #134 sont des lignées directes. #130/#131 reposent sur un ancien SHA #124 ; #143 repose sur un ancien SHA #127. #139/#158 et #144/#145 sont des alternatives qui se chevauchent : ne pas fusionner les deux implémentations.
- #167 n'a aucun fichier modifié ; aucune implémentation UI plate ne peut être déclarée livrée.
- Le centre de contrôle Notion affiche encore un ancien total de 35 PR ouvertes ; le relevé GitHub est de 41. Les numéros et SHA doivent être réconciliés avant la prochaine décision de merge.

### 4. Décision et arrêt

**NO-GO merge / NO-GO production.** Priorités : corriger les gates et le socle main ; décider formellement #127 vs #162 ; bloquer la suppression scanner de #153 ; garantir la stabilité des IDs ; conserver les sauvegardes SQLite/Gemma ; configurer les SHA-256 officiels Gemma ; corriger la signature Release ; choisir un seul writer de statistiques ; rétablir playlists et tests physiques.

Aucune migration, suppression, fusion, publication, distribution APK ou modification de `main` n'a été effectuée. STOP jusqu'à validation explicite du propriétaire.


# MUDOO-LOG-0012 — Rapport intégral d'audit indépendant — 23 décembre 2026

**Nature :** audit technique indépendant, gouvernance, CI/CD, sécurité et continuité.
**Mode :** READ-ONLY sur le code et les données. Cette entrée est un ajout documentaire append-only.
**Décision :** NO-GO MERGE / NO-GO PRODUCTION.
**Périmètre de preuve :** seuls les SHA, runs, fichiers et constats expressément listés ci-dessous sont établis. Une validation CI n'est pas une validation physique.

## 1. Résumé exécutif

Le dépôt Android compte 41 PR ouvertes à la date de vérification. La branche main échoue actuellement à l'analyse statique et aux tests sur le SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`. Plusieurs branches candidates obtiennent des résultats CI favorables sur leurs SHA exacts, notamment #162, #164, #170, #171 et #172. Ces résultats ne suffisent pas à autoriser leur fusion : la divergence #127/#162, les bases périmées, les preuves de merge-ref incomplètes et les risques de persistance doivent être résolus.

Le risque le plus élevé concerne #153 : persistance asynchrone des résultats de scan, erreurs d'insertion absorbées, puis nettoyage de lignes potentiellement absentes/non canoniques et suppression de doublons sans remappage explicite des références relationnelles. Ne pas fusionner cette branche avant correction et tests transactionnels.

La branche #164 contient un mécanisme de backup/rollback Gemma, mais les SHA-256 attendus des modèles sont vides ; le mécanisme fail-closed bloque correctement le chargement tant que les empreintes officielles ne sont pas établies.

La compilation du Diagnostic APK échoue au contrôle ABI dans le run #51316458999. L'APK courant n'est pas publié. Le manifest fusionné et la cause d'installation sur Galaxy S9+ restent NON VÉRIFIÉS.

Le rapport de recette antérieur (62/76 et 952 morceaux) est une observation historique et n'a pas été reproduit pendant cet audit. L'APK et son SHA exacts ne sont pas reliés au téléphone.

## 2. État initial et références exactes

| Élément | SHA |
|---|---|
| main | `844487ef8e9de981b1d03a7ab37f37fb329ec25a` |
| #127 | `5a5f1ce742065b1c061ea778b723d7808f017936` |
| #162 | `f75d8822ab3092de7ec38be8751d938d6ade21c8` |
| #153 | `a7d48d79c6b3bafa4a68175d2d9e34cf2e12c204` |
| #164 | `00cd481a5f418f1a69e7fea1874d754699eee176` |
| #166 | `ecdbda5b8aaa544537eb38b7c0a3e027c7595f77` |
| #168 | `a0ce7e88d567b6bca62e1ac2175b387209800d9d` |
| #170 | `e1d55ffedce9d106b81eee9e4aefdd6ac5a0a60b` |
| #171 | `9c758853143adc943765cabde0c98b75e3f3fa24` |
| #172 | `e9279a59f4ac98aaaa883f712b43b7809d6a3c0a` |

Inventaire GitHub : 41 PR ouvertes : #124, #125, #126, #127, #128, #129, #130, #131, #132, #133, #134, #135, #137, #139, #140, #141, #142, #143, #144, #145, #146, #147, #148, #149, #150, #151, #152, #153, #158, #159, #160, #161, #162, #163, #164, #166, #167, #168, #170, #171, #172. #165 et #169 sont fermées.

## 3. CI et preuves

| Contrôle | SHA | Run | Résultat et statut |
|---|---|---|---|
| main Analyze | 844487ef | [#51295850855](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51295850855) | 84 erreurs, 110 problèmes, exit 1 — ÉCHEC |
| main Flutter tests | 844487ef | #51295850855 | 81 réussis, 54 échoués, exit 1 — ÉCHEC |
| main Release build | 844487ef | Aucun run de build établi | NON EXÉCUTÉ |
| #127 Analyze | 5a5f1ce7 | [#51207274757](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51207274757) | 14 informations, 0 erreur, exit 0 — VALIDÉ |
| #127 tests | 5a5f1ce7 | #51207274757 | 194 affichés ; pipeline `flutter test | tee` sans `pipefail` — NON VÉRIFIÉ |
| #127 Release CI-only | 5a5f1ce7 | #51207274757 | Step Release réussi ; signature Debug non distribuable — VALIDÉ pour CI uniquement |
| #162 Analyze + tests | f75d8822 | #51295850855 | 9 informations, 0 erreur ; 195 tests, exit 0 — VALIDÉ |
| #164 Analyze + tests + Release CI | 00cd481a | [#50659883630](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50659883630) | 9 informations ; 216 tests ; pipefail ; Release CI réussi — VALIDÉ |
| #153 Analyze + tests + Debug | a7d48d79 | [#51433824364](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51433824364) | 29 informations ; 187 tests ; Debug réussi ; régression SQLite 7 tests — VALIDÉ pour CI, branche non fusionnable |
| #166 merge ref | 4a287d5b | [#51316458999](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51316458999) | Analyze 9 informations, 196 tests affichés ; deux parents non établis — NON VÉRIFIÉ selon la règle stricte |
| #168 Diagnostic ABI | a0ce7e88 | #51316458999 | Contrôle ABI échoué ; artifact non uploadé — ÉCHEC |
| #129 tests | ba7e5ccd | [#47924167643](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924167643) | 192 tests, pipefail, exit 0 — VALIDÉ |
| #129 analyse PR | ba7e5ccd | [#47924168022](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924168022) | Gate d'analyse PR non produit — NON EXÉCUTÉ |
| #129 Firestore Emulator | ba7e5ccd | [#47924167710](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47924167710) | Job réussi, résumé numérique absent du log exploitable — NON VÉRIFIÉ |
| #170 tests + Release CI | e1d55ffe | [#50861621951](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50861621951) | 216 tests ; 9 informations ; JVM et Release CI réussis — VALIDÉ |
| #171 tests + Release CI | 9c758853 | [#50861639834](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50861639834) | 216 tests ; 9 informations ; Release CI réussi — VALIDÉ, base en retard d'un commit sur #170 actuel |
| #172 tests + Release CI | e9279a59 | [#51199517961](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51199517961) | 218 tests ; 9 informations ; JVM et Release CI réussis — VALIDÉ |
| Repository Guard de l'ajout documentaire | 287c4783 | [#51517164246](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/51517164246) | 9 étapes réussies ; contrôle structure uniquement — VALIDÉ pour le contrôle documentaire |

Correction de référence : le run #47924167710 correspond aux tests Firestore de #129 et non à l'analyse de main. Le run manuel #51316458999 est distinct du run #51316496724 ; les jobs/logs de ce dernier n'ont pas été récupérés.

## 4. Matrice des PR et décisions de gouvernance

- #127 et #162 sont divergentes : 124 commits en avance / 62 en retard, base commune `5ecf70...`, 29 fichiers communs. Issue #121 conserve #127 comme priorité active ; arbitrage propriétaire obligatoire.
- #128 (48/48 fichiers), #159 (6/6) et #160 (8/8) sont repris dans le périmètre de fichiers de #162 ; ne pas les fusionner séparément.
- #164 est enfant direct de #162 ; #170 est enfant direct de #164.
- #171 repose sur une ancienne base #170 et est en retard d'un commit sur le HEAD #170 actuel.
- #172 est enfant de #171 et descendant de #164, mais en retard d'un commit sur #170 actuel.
- #153 : 70 fichiers / 62 commits ; 38 fichiers communs avec #162, 23 avec #127, 6 avec #164 et 4 avec #166. Branche à risque élevé, pas de fusion en bloc.
- #166 cible #162 mais diverge ; la merge ref testée ne remplace pas une preuve des deux parents.
- #129 → #135 et #124 → #134 sont des lignées directes.
- #130/#131 reposent sur un ancien SHA #124 ; #143 sur un ancien SHA #127.
- #139/#158 et #144/#145 sont des alternatives qui se chevauchent ; ne pas intégrer simultanément les deux variantes.
- #167 ne contient aucun fichier modifié ; aucune implémentation UI ne peut être considérée livrée.
- Le centre Notion avait un total historique de 35 PR ouvertes, contre 41 dans l'inventaire GitHub ; divergence de gouvernance à maintenir visible.

Ordre de consolidation conditionnel : (1) arbitrage #127/#162 ; (2) socle CI et persistance ; (3) #164 ; (4) #170 ; (5) rebase #172 ; (6) rebase et preuves complètes #166 ; (7) #129 séparément ; (8) #153 seulement après sécurisation ; (9) arbitrage des variantes audio/UI. Aucun merge autorisé par ce rapport.

## 5. Diagnostic technique et registre des risques

| ID | Sévérité | Fichier / preuve | Impact | Correctif proposé | Effort | Statut |
|---|---|---|---|---|---|---|
| A01 | Critique | main, run #51295850855 ; getters manquants dans `lib/widgets/multi_select_toolbar.dart:130,139,147` | Socle main non vert | Corriger Analyze et tests puis rerun sur SHA exact | XL | ÉCHEC |
| A02 | Critique | `android/app/build.gradle.kts:54` | Release configuré avec clé Debug | Configurer keystore et secrets Release, vérifier artifact signé | M | ÉCHEC |
| A03 | Critique | #153 : `lib/services/media_library_service.dart`, `lib/data/local/db/dao/track_dao.dart` | Scan partiel/insertion échouée peut être suivi d'un nettoyage destructeur | Transaction, propagation d'erreurs, distinguer scan complet/partiel, rollback | XL | ÉCHEC |
| A04 | Critique | `audio_track.dart:90-91`, `music_scanner_service.dart:362-449` | Identifiants fondés sur chemin/hash potentiellement instables après canonicalisation | ID stable et remappage transactionnel des références | XL | NON VÉRIFIÉ |
| A05 | Majeur | `main_screen.dart:32-35`, `playlists_screen.dart:445,579`, `futurist_now_playing_screen.dart:2392-2396` | Navigation playlists et « Add to Playlist » incomplets | Connecter les routes/actions et tester persistance | L | ÉCHEC |
| A06 | Majeur | `metadata_service.dart:73-83` | TBPM ne représente pas la durée audio ; métadonnée TLEN absente | Lire TLEN si présent, utiliser durée moteur comme source runtime | M | ÉCHEC |
| A07 | Majeur | #164 `GemmaModelManager.kt:33,38` | SHA-256 attendu vide ; téléchargement/promotion/chargement fail-closed | Établir URL, provenance et SHA-256 officiels approuvés | M | ÉCHEC |
| A08 | Majeur | #127 `AppEventService:50-61`, #172 `UnifiedAudioService:224-236` | Sémantiques concurrentes de l'écoute | Définir un seul événement canonique et dédupliquer | L | NON VÉRIFIÉ |
| A09 | Majeur | Run #51316458999, gate ABI | APK Diagnostic non produit | Corriger filtrage ABI et vérifier APK final | M | ÉCHEC |
| A10 | Majeur | `AndroidManifest.xml:6-45` | Permissions/providers/authorities fusionnés non audités complètement | Extraire manifest fusionné, contrôler permissions et authorities | M | NON EXÉCUTÉ |
| A11 | Majeur | Mudoo-Web QA + Repository Guard | Cause CI inconnue, logs BlobNotFound | Récupérer les logs complets et première étape rouge | M | NON VÉRIFIÉ |
| A12 | Mineur | #167, aucun fichier modifié | UI plate non livrée | Définir périmètre et preuves visuelles/tests | M | NON EXÉCUTÉ |

### 5.1 Scanner et persistance — risque critique #153

Constats statiques sur le SHA #153 :
- `MediaLibraryService` déclenche `unawaited(_persistScanResults(scanned))`.
- La persistance insère les nouveaux résultats puis supprime les lignes absentes/non canoniques.
- `TrackDao.insertAll` intercepte les erreurs sans les propager.
- Le nettoyage peut donc continuer après une insertion partiellement échouée.
- `_dedupePersisted` supprime des IDs perdants sans remappage explicite des relations playlist/historique/paroles.
- Une cascade FK pourrait supprimer des relations dépendantes.

Ce risque doit être corrigé avant merge. Tests de sortie : scan complet, scan partiel, permission refusée, insertion interrompue, transaction rollback, FK/cascade, IDs stables, playlists/favoris/historique/paroles préservés.

### 5.2 Playlists

Les parcours UI inspectés présentent des callbacks vides ; le menu « Add to Playlist » ferme le menu sans preuve d'ajout effectif. La persistance complète doit être testée de bout en bout. L'affirmation précise selon laquelle `Playlist.toMap()` omet `tracks` n'a pas été revalidée avec fichier et lignes exacts : NON VÉRIFIÉE, ne pas la présenter comme cause établie.

### 5.3 Statistiques d'écoute

Correction importante : sur #172, `lib/services/unified_audio_service.dart` appelle `PlayHistoryService().recordPlayById(pendingTrackId)` après confirmation `playing == true` lorsqu'un identifiant est en attente. Le writer direct existe donc. #127 enregistre une session après accumulation d'écoute (seuil minimal d'une seconde). Les deux sémantiques sont différentes. Le comportement réel du compteur sur le téléphone n'a pas été testé.

### 5.4 Gemma

#164 contient un mécanisme de sauvegarde et rollback. Les SHA-256 E2B/E4B sont toutefois vides (`expectedSha256 = ""`) ; le mécanisme fail-closed empêche téléchargement, promotion ou chargement sans empreinte approuvée. Ne pas supprimer ni affaiblir cette protection. Aucune inférence réelle ni validation de modèle n'est établie.

### 5.5 Audio, durée et Android

- La valeur TBPM ne doit pas être utilisée comme durée ; TLEN est la métadonnée de durée ID3 pertinente lorsqu'elle est disponible.
- #127 attache `AudioEventBridge` pendant `AppEventService.initialize()`.
- #172 enregistre une lecture après confirmation du démarrage du player.
- Les interruptions audio, la durée périmée au changement de piste et la recette Bluetooth ne sont pas validées physiquement dans cet audit.
- Package Diagnostic : suffixe `.diag`, soit `com.mudoo.player.diag`.
- `targetSdk` observé : 36 ; `minSdk` dépend de `flutter.minSdkVersion`, valeur numérique non établie.
- Configuration Debug ignore l'absence de Google Services ; configuration Release dédiée.
- Manifest fusionné, providers/authorities, taille et ABI de l'artifact final non entièrement validés.
- L'ancien artifact Diagnostic documenté était d'environ 247,9 MiB et contenait trois familles ABI ; cette observation est liée à un ancien SHA et ne décrit pas l'artifact courant.
- Cause de « application non installée » sur Galaxy S9+ : NON VÉRIFIÉE.

## 6. Mudoo-Web

Les workflows « Mudoo Web QA Pipeline » et « Mudoo Repository Guard » sont en échec dans le contexte étudié. La récupération des logs retourne BlobNotFound ; la cause réelle et la première étape rouge restent NON VÉRIFIÉES. Aucun correctif ne doit être engagé avant récupération des journaux complets.

## 7. Recette physique et questions ouvertes

Le rapport historique fourni mentionne 62 validations sur 76 et 952 morceaux sur l'application normale. Ce rapport n'a pas été reproduit pendant cet audit.

Questions non tranchées :
1. Build installé : version affichée dans Réglages > À propos, artifact source, SHA, versionCode/versionName — NON VÉRIFIÉ.
2. Cause exacte de l'installation refusée : manifest fusionné, providers/authorities, espace, conflit package — NON VÉRIFIÉ.
3. Compteur « Écoutes » historiquement à 197 le 17/12 : progression réelle et writer sur appareil — NON VÉRIFIÉ.
4. Identifiants après canonicalisation : comparer les diagnostics de scan avant/après sur appareil — NON EXÉCUTÉ.
5. Valeurs exactes des trois compteurs du rapport Mudoo Diagnostic — NON VÉRIFIÉ.
6. Recette Galaxy S9+ Android 10 / One UI 2.5 — NON EXÉCUTÉ dans cet audit.

## 8. Liste des vérifications non exécutées ou non vérifiées

- Release build main.
- Tests #127 dont le pipeline masque potentiellement le code de sortie.
- Tests du merge ref #166 avec les deux parents établis.
- Cause du second run #51316496724.
- Manifest fusionné et authorities des providers.
- Installation du Diagnostic APK et provenance de l'APK installé.
- Tests physiques Galaxy S9+.
- Migration SQLite, schémas complets et cohérence SQLite/Hive/SharedPreferences.
- Tests FTS5 sur Android réel.
- Tests migration/FK/cascade/REPLACE et rollback.
- Audit complet secrets/dépendances/règles Firestore.
- Résumé chiffré des tests Firestore Emulator.
- Tests interruptions audio, Bluetooth et durée au changement de piste.
- U1–U17, Semantics, zones tactiles 48 dp, localisation et tests golden.
- Diagnostic Mudoo-Web après récupération de logs.
- SHA-256 officiels et inférence Gemma.
- Démonstration des IDs stables après canonicalisation.
- Compteurs réels sur téléphone.

## 9. Plan d'action priorisé

**P0 — sécurité, intégrité, reproductibilité**
1. Corriger Analyze/tests main et exiger des gates avec codes de sortie fiables.
2. Arbitrer officiellement #127 vs #162 en tenant compte de l'issue #121.
3. Bloquer les suppressions du scanner #153 après scan incomplet ou insertion échouée.
4. Définir une identité stable des morceaux et remapper les relations de façon atomique.
5. Configurer une signature Release distincte de Debug.
6. Préserver le fail-closed Gemma et obtenir des empreintes officielles vérifiables.
7. Refaire les preuves de merge-ref avec les deux parents identifiés.

**P1 — fonctionnalités essentielles**
1. Finaliser playlists et persistance.
2. Définir un seul writer et une sémantique canonique de statistiques.
3. Corriger les métadonnées de durée et le cycle de vie audio.
4. Corriger le build Diagnostic et vérifier ABI/manifest.
5. Traiter l'issue #13 après inventaire/migration SQLite non destructive et plan de rollback.

**P2 — qualité**
1. Reprendre U1–U17 à partir d'une liste officielle.
2. Auditer permissions, localisation, Semantics, 48 dp et golden tests.
3. Exécuter la recette physique complète sur Galaxy S9+.
4. Vérifier les règles Firestore avec Emulator Suite et résultats chiffrés.

**P3 — évolutions**
1. Smart Mix et recommandations.
2. Finitions UI et nouvelles fonctions après stabilisation.

## 10. Décision, limites et autorisation

**Décision : NO-GO MERGE / NO-GO PRODUCTION.**

Aucun changement de code, main, PR, règles Firebase, secret, migration, suppression de données, publication ou distribution APK n'a été effectué. L'unique écriture autorisée par cette mission est documentaire et append-only.

Le présent rapport ne vaut pas autorisation de fusion ou de correction. Toute migration, opération destructive, merge, déploiement, publication ou distribution exige une approbation explicite du propriétaire.

**Fin du rapport MUDOO-LOG-0012 — 23 décembre 2026.**


---

## MUDOO-LOG-0013 — Décisions de consolidation et correction du workflow ABI — 24 décembre 2026

### 1. Décisions du propriétaire

- **#162 est la base de consolidation retenue.** Cette décision remplace les anciennes priorités contradictoires consignées dans les audits précédents.
- **#127 reste en pause.** Seul l'accumulateur de sessions sera réexaminé ultérieurement comme extraction isolée ; aucun rebase ou merge de #127.
- **#153 ne doit pas être fusionnée telle quelle.** Toute reprise est limitée à une extraction UI indépendante, sans code scanner, DAO, persistance, schéma, modèles de données ni workflow.
- Aucune fusion, aucune désinstallation, aucune migration ou suppression de données et aucune publication/distribution APK n'est autorisée.

### 2. État des PR ajoutées à la matrice

| PR | HEAD actuel | Relation à #162 / dépendances | CI observable sur le HEAD | Décision |
|---|---|---|---|---|
| #126 | 5ecf70bb1c69cc9eba5c9580de5353bce4cf6e4c | Ancêtre de #162 ; compare #162 ← #126 : 0 commits en avance, 124 en retard côté #126 | Repository Guard #45238229654 success ; QA push #45257439495 et runs antérieurs failure ; PR Intelligence failure | Historique intégré dans la lignée #162 ; ne pas fusionner séparément ; preuve QA ancienne à ne pas réutiliser |
| #152 | 97119250f731be75b92fd06608c17689b19ecc28 | Divergente : 3 commits propres et 131 commits de retard par rapport à #162 ; 60 fichiers | Repository Guard #49721155200 success ; SQLite preservation #49721155304 success ; QA push #49721151611 failure ; PR Intelligence #49721152900 failure | Ne pas fusionner ; isoler uniquement des changements précis après revue et tests sur #162 |
| #170 | e1d55ffedce9d106b81eee9e4aefdd6ac5a0a60b | Branche empilée après le suivi #164 ; 5 fichiers directs (Gemma shared FlutterEngine, Kotlin/plugin, ProGuard, workflow) | QA push #50861621951 success ; QA PR #50861635120 success ; 216 tests rapportés, 9 infos | Conserver comme étape dépendante après #162/#164 ; nouvelle preuve nécessaire après réalignement |
| #171 | 9c758853143adc943765cabde0c98b75e3f3fa24 | Base d35f2468... située 1 commit derrière le HEAD #170 e1d55ffe... ; 3 fichiers directs (workflow, ProGuard, roadmap) | QA push #50861639834 success ; PR Intelligence push en échec ; aucun run QA pull_request retourné | Rebaser sur le HEAD #170 retenu avant validation finale ; documentation seule ne valide pas les changements hérités |
| #172 | e9279a59f4ac98aaaa883f712b43b7809d6a3c0a | Enfant direct de #171 ; 16 commits au-delà de #171 ; 8 fichiers directs (initialization, analytics, profile, tests, workflow) | QA PR #51199517961 success ; 218 tests rapportés, 9 infos ; PR Intelligence push #51199507895 failure | Garder après #171 ; auditer le wiring d'initialisation et l'unicité du writer statistique avant toute intégration |

### 3. #168 — correction ciblée du SDK Android

- HEAD avant correction : a0ce7e88d567b6bca62e1ac2175b387209800d9d.
- Fichier modifié : .github/workflows/manual_flutter_qa_apk.yml.
- Nouveau commit : 43309fac793bb1e199249a5310c79faf5c593179.
- Le contrôle conserve la validation arm64-v8a exclusive, aapt dump badging, l'extraction du manifest fusionné, l'inventaire des providers/authorities/permissions, la taille et le SHA-256.
- Correction : priorité à ANDROID_HOME/ANDROID_SDK_ROOT, puis fallback sur le chemin Android SDK at ... retourné par flutter doctor -v ; vérification du dossier et de build-tools ; export des deux variables dans GITHUB_ENV pour la suite du job.
- Repository Guard #51519621155 : success.
- Run Manual Flutter QA pull_request #51519621185 : en cours au moment de cet enregistrement. Le run push #51519616839 est cancelled ; il ne constitue pas un échec de build ABI. Aucun APK, SHA-256 ou manifest fusionné n'est encore validé sur ce nouveau HEAD.

### 4. #153 — plan d'extraction UI seulement

La revue du diff confirme que MediaLibraryService._persistScanResults() supprime des lignes absentes du résultat de scan, et que _dedupePersisted() supprime les doublons via dao.deleteById ; les erreurs sont absorbées par catch (_) {}. Le scan n'est pas explicitement distingué comme complet ou partiel et TrackDao.insertAll() absorbe aussi ses erreurs. Le risque de cascade dépend des FK réelles, mais le comportement de suppression est établi.

Plan d'extraction recommandé, sans reprendre la branche #153 en bloc :

1. Créer une branche de travail depuis le HEAD #162, après confirmation du SHA exact.
2. Faire une sélection fichier/hunk par fichier/hunk ; ne pas cherry-pick les commits globaux de #153.
3. Candidats de présentation à réévaluer : lib/ui/widgets/common/playing_indicator.dart (nouveau composant), empty_state_widget.dart, section_header_widget.dart, equalizer_widgets.dart, equalizer_tab.dart et changements de style strictement isolés.
4. Les écrans home_screen.dart, library_screen.dart, futurist_now_playing_screen.dart, profile_screen.dart, settings_screen.dart, main_screen.dart, splash_screen.dart, ainsi que mini_player_widget.dart, music_player_widget.dart et quick_actions_widget.dart, contiennent des changements mêlant présentation, état, navigation ou comportement. Ils ne sont pas « UI-only » par défaut : chaque hunk devra être séparé des appels providers/services, callbacks, chargements de données et changements de contrat.
5. Interdire dans cette extraction tout changement à MediaLibraryService, MusicScannerService, TrackDao, PlaylistDao, MudooDatabase, DatabaseService, PersistenceEngine, modèles, migrations, FK/cascade, identifiants et historique.
6. Ajouter des tests widget/golden et interactions sur #162, puis Analyze, tests Flutter, builds Debug/Release CI-only et revue du diff exact. Vérifier que les callbacks et les états vides conservent le comportement existant.

### 5. Séquence de consolidation proposée

#162 (base) → #164 (suivi D1/D2/backup, si toujours nécessaire et validé) → #170 → réalignement de #171 → #172. Réévaluer séparément #126/#152 comme historique ou sources de commits ciblés ; maintenir #127 en pause ; traiter #153 uniquement par extraction UI.

**Statut global : NO-GO MERGE / NO-GO PRODUCTION.** Les statuts CI cités ne remplacent ni l'audit du SHA final, ni la revue indépendante, ni la recette physique. Aucun merge ou changement de données n'a été effectué.


### Addendum MUDOO-LOG-0013-A — robust parsing du chemin Flutter SDK

- Une seconde revue du fallback a identifié que la sortie usuelle de flutter doctor -v préfixe le chemin par une puce. Le premier motif sed ne couvrait pas explicitement ce préfixe.
- Correction complémentaire portée sur la même branche #168 : commit ab40dc0b66b8d14efadf9a3f96a498687dadda2b.
- Le parsing utilise désormais awk pour rechercher la sous-chaîne exacte « Android SDK at » indépendamment du préfixe de présentation, puis conserve les contrôles du répertoire SDK et de build-tools.
- Le run PR #168 #51520120557 est en attente ; le run push #51520116397 est cancelled par la concurrence des événements push/pull_request sur le même SHA. Le run précédent #51519621185 est toujours en cours au dernier relevé ; aucun résultat ABI/artifact n'est encore disponible.
- Le commit initial de correction #168 43309fac est donc supersédé pour l'évaluation du fallback par ab40dc0. Les résultats de build restent NON VÉRIFIÉS jusqu'à la fin du nouveau run et à l'inspection de l'artefact.


### Addendum MUDOO-LOG-0013-B — sélection correcte de l'outil de badging

- Revue statique supplémentaire : le contrôle utilisait aapt2 ou aapt selon un tri de chemins, puis appelait dump badging. Cette sous-commande est fournie par aapt ; l'interface de dump de aapt2 est différente.
- Correction ciblée sur la branche #168 : sélectionner explicitement le binaire aapt pour l'inspection package/label. Commit : de4685ee267dded809a29dd00e4a2a68c6d85373.
- Le HEAD actuel à valider pour l'ensemble du contrôle SDK/ABI/badging est de4685ee267dded809a29dd00e4a2a68c6d85373.
- Cette correction est statique et non encore validée par un run terminé. APK, taille, SHA-256, ABI et manifest fusionné restent NON VÉRIFIÉS.


### Addendum MUDOO-LOG-0013-C — confirmation des cascades SQLite de #153

Inspection directe de database_schema.dart sur le HEAD #153 a7d48d79c6b3bafa4a68175d2d9e34cf2e12c204 confirme :
- playlist_tracks.track_id REFERENCES tracks(id) ON DELETE CASCADE ;
- listening_history.track_id REFERENCES tracks(id) ON DELETE CASCADE ;
- lyrics.track_id REFERENCES tracks(id) ON DELETE CASCADE.

La suppression de tracks par TrackDao.deleteById peut donc effectivement supprimer ces relations dépendantes lorsque les clés étrangères sont actives. Le risque n'est plus seulement théorique au niveau du schéma : les clauses CASCADE sont présentes. La perte effective dépend toutefois de l'activation runtime de foreign_keys sur la connexion concernée, à vérifier séparément. Le comportement de suppression automatique dans _persistScanResults et _dedupePersisted est établi. #153 reste bloquée.


### Addendum MUDOO-LOG-0013-D — foreign_keys activées sur la connexion #153

La vérification runtime statique complémentaire confirme que DatabaseService._onConfigure() exécute PRAGMA foreign_keys = ON sur la connexion mudoo_library.db utilisée par TrackDao. Les trois relations ON DELETE CASCADE de playlist_tracks, listening_history et lyrics sont donc actives sur ce chemin de connexion. La suppression d'un track via TrackDao.deleteById entraîne effectivement la suppression des lignes dépendantes correspondantes. Le risque de perte des liens playlist, historique et paroles est confirmé, pas seulement conditionnel. Aucune suppression réelle n'a été exécutée pendant l'audit.


### Addendum MUDOO-LOG-0013-E — statut CI #168 sur le HEAD final courant

- HEAD #168 : de4685ee267dded809a29dd00e4a2a68c6d85373.
- Repository Guard run #51520256258 : success.
- Manual Flutter QA run #51520256274 : in_progress.
- Dans ce run, validation de la branche #162 (SHA f75d8822...) : success ; validation de la merge ref synthétique #162 + #166 (SHA 4a287d5b...) : success.
- Job Build isolated diagnostic APK : in_progress ; au dernier relevé, Setup JDK 21, Java verification, Flutter setup et flutter pub get sont success ; étape Verify Firebase variant configuration est encore en cours. La compilation Release, la compilation Debug ARM64, la vérification ABI/manifest/SHA et l'upload artifact ne sont pas encore exécutés.
- Le commit cible de build 4a287d5b8a635026905ef8f8719ccec7e51fbdce porte le message « Merge ecdbda5... into f75d8822... » : l'APK attendu représente le merge de test #162 + #166, pas le seul HEAD #162. Aucun merge réel n'a eu lieu.
- Aucun APK ou manifest fusionné n'est disponible à remettre au propriétaire à ce stade. Statut du livrable APK : NON VÉRIFIÉ / EN COURS.


### Addendum MUDOO-LOG-0013-F — CI de la mise à jour documentaire

Sur le commit documentaire 03c08a205efad5008ddc98040eb210741a6829a5 :
- Repository Guard #51520642227 : success (9 étapes).
- QA Pipeline #51520634138 : failure ; fetch_workflow_run_jobs retourne une liste vide.
- PR Intelligence #51520632572 : failure ; fetch_workflow_run_jobs retourne une liste vide.
- Étapes/logs et causes des deux échecs : NON VÉRIFIÉS. Le commit ne contient que la mise à jour append-only du journal d'audit ; aucune correction de workflow ou code applicatif n'a été tentée.


### MUDOO-LOG-0014 — Décisions statistiques, redondance ProGuard et stratégie UI — 24 décembre 2026

#### Gouvernance confirmée
- #162 demeure la base de consolidation.
- #127 reste en pause ; aucune fusion ni désinstallation.
- #153 ne sera pas fusionnée telle quelle ; aucune logique de persistance ne doit entrer dans les PR UI à créer.

#### Statistiques : séparation des métriques
- Décision recommandée/acceptée pour la matrice : #172 fournit le writer canonique du compteur « Écoutes » via `PlayHistoryService.recordPlayById(pendingTrackId)`, déclenché lorsque le flux d'état du lecteur confirme `playing == true`.
- Le code place l'ID dans `_pendingHistoryTrackId` avant `player.play()`; il ne l'enregistre qu'après confirmation du démarrage effectif, puis efface le pending ID. C'est une mesure d'événement/démarrage, pas une durée écoutée.
- L'accumulateur de sessions #127 est réservé à une extraction ultérieure pour le temps réellement écouté. Ne pas faire de cet accumulateur un second writer de play count.
- Conditions avant consolidation : tests pour événements répétés, reprise, changement rapide de piste, erreur de chargement, interruption audio et reprise ; idempotence/absence de double comptage à démontrer. Le code actuel utilise `unawaited(recordPlayById)`, donc le comportement d'erreur/retry doit aussi être évalué.

#### #170 / #171 : titres, chevauchement et règles R8
- Les métadonnées GitHub actuelles ne montrent PAS un titre identique : #170 « [Draft] fix(android): register Gemma on shared FlutterEngine » ; #171 « [Draft] docs(android): establish Web-to-Android parity roadmap ». Le constat de titres identiques n'est donc pas confirmé à la lecture actuelle de GitHub.
- Le chevauchement est réel sur `android/app/proguard-rules.pro`. Le blob à la base #170 (#164 HEAD 00cd481a) et à la base #171 (d35f2468) est identique `fdde3db...` et ne contient pas les règles Protobuf. Les HEAD #170 et #171 partagent ensuite le même blob `13e523a...` avec les cinq règles Protobuf. Ainsi #171 réintroduit le même bloc -dontwarn que #170 dans sa branche basée sur une base plus ancienne. **Le changement ProGuard de #171 est redondant ; #171 entière ne l'est pas**, car sa roadmap parity et ses diagnostics dependencyInsight sont des apports distincts.
- Les cinq nouvelles règles sont ciblées sur des symboles Protobuf exacts : `Internal$ProtoMethodMayReturnNull`, `Internal$ProtoNonnullApi`, `ProtoField`, `ProtoPresenceBits`, `ProtoPresenceCheckedField`. Aucune nouvelle règle globale `-dontwarn **` n'est introduite.
- Nuance : une règle wildcard préexistante `-dontwarn com.ryanheise.just_audio.**` demeure dans le fichier ; elle n'est pas introduite par le bloc Protobuf. Son périmètre mérite une revue séparée, sans la modifier dans cette intervention.
- Action de consolidation recommandée : réaligner #171 sur le HEAD #170 retenu et retirer du diff tout changement ProGuard déjà hérité. Conserver sa roadmap et le diagnostic de dépendances s'ils passent les contrôles. Aucune modification de branche effectuée.

#### #153 : nouveau découpage UI proposé
Créer trois PR neuves indépendantes, chacune depuis le HEAD #162 courant au moment de la création :
1. UI Lecteur / Now Playing : composants de présentation et layout uniquement.
2. UI Accueil : sections, cartes, empty states et présentation uniquement.
3. UI Bibliothèque : navigation/présentation des catégories, lignes et états visuels uniquement.

#153 sert de référence visuelle et de catalogue de composants, pas de source à cherry-pick. Chaque PR doit être petite, draft, limitée à un écran, avec widget/golden tests et tests d'interaction. Exclure strictement MediaLibraryService, scanner, DAO, SQLite, modèles de persistance, playlists, historique, lyrics, identifiants, providers qui écrivent les données et migrations. Les callbacks peuvent uniquement appeler des contrats/services existants inchangés ; toute nouvelle logique métier est hors périmètre.

#### #168 — artefact Diagnostic
- HEAD #168 : `de4685ee267dded809a29dd00e4a2a68c6d85373`.
- Run PR #51520256274 : toujours `in_progress` au dernier relevé.
- Job Release regression check : `in_progress`; build Diagnostic ARM64, inspection ABI/manifest/SHA et upload restent en attente.
- Les artefacts actuellement présents dans ce run sont uniquement les logs QA ; aucun artefact APK n'est listé. Taille APK, SHA-256 APK, ABI observée et manifest fusionné : NON DISPONIBLES / NON VÉRIFIÉS.
- Le build vise la merge ref de validation #162 + #166 (SHA `4a287d5b8a635026905ef8f8719ccec7e51fbdce`), sans merge GitHub réel.
- Aucun APK n'est remis tant que l'artefact et ses preuves n'ont pas été inspectés.

Aucune fusion, désinstallation, migration, suppression ou publication n'a été effectuée.


### MUDOO-LOG-0015 — File UI/fonctionnelle et reprise du Diagnostic ARM64 — 24 décembre 2026

#### Décisions de planification confirmées
Ordre de réalisation à partir de #162, sans fusion automatique :
0. **PR Socle UI** : thème unique (fusion contrôlée de app_theme/mudoo_theme), tokens plats, composants partagés (cartes, mini-lecteur, navigation, pochettes unies avec initiales). Aucune logique ni modification de données.
1. **PR UI Lecteur** : écran Now Playing, présentation et interactions de présentation.
2. **PR UI Accueil** : sections, cartes, empty states, présentation.
3. **PR UI Bibliothèque** : catégories, navigation et présentation.
4. **PR Playlists** : navigation vers PlaylistScreen et PlaylistDetailScreen ; connecter « Add to Playlist » à playlistProvider ; un seul chemin de persistance ; tests d'ajout, affichage et persistance après redémarrage.
5. **PR nettoyage des titres** : fonction pure, déterministe et testée ; aucune écriture de données ou migration implicite.
6. **PR durée réellement écoutée** : #141 comme référence ; priorité aux métadonnées ID3 TLEN, puis durée du moteur audio comme source de repli/validation selon disponibilité ; ne pas confondre durée totale de piste et durée réellement écoutée. L'accumulateur de sessions de #127 reste en pause jusqu'à cette PR.
7. **Tests statistiques #172** : non-duplication lors d'une reprise après pause, changement rapide de piste et erreur de lecture ; ajouter aussi tests d'événements d'état répétés et de confirmation de démarrage. #172 reste le writer canonique du compteur « Écoutes » (démarrage confirmé, pas durée).

Toutes les PR UI partent du HEAD #162 actuel au moment de leur création et excluent persistance/DAO/SQLite/migrations. Pour Playlists, un seul writer de persistance doit être retenu ; aucun double chemin callback/provider/DAO.

#### Diagnostic #168 — cause de l'échec et correction
- Run #51520256274 terminé en échec à l'étape « Verify diagnostic APK, ABI, merged manifest and checksum ».
- Le build Release de contrôle et le build Debug Diagnostic ont tous deux réussi. Le contrôle a trouvé dans l'APK Debug : arm64-v8a, armeabi-v7a et x86_64.
- Cause démontrée par le log : `--target-platform android-arm64` limite la cible Flutter mais n'a pas empêché la présence de bibliothèques JNI multi-ABI fournies par les AARs `datastore_shared_counter` et `llm_inference_engine_jni`. Les deux bibliothèques apparaissaient pour armeabi-v7a et x86_64 en plus d'arm64-v8a.
- Taille du premier APK non validé : 186428904 octets. Pas de SHA-256 ni de manifest inspecté : l'étape s'est arrêtée avant ces opérations.
- Correction CI-only ajoutée après le build Release : étape « Restrict diagnostic APK native libraries to ARM64 » qui insère des exclusions JNI pour armeabi-v7a, x86 et x86_64 dans le workspace de build, sans modifier le fichier Gradle versionné ni le comportement des builds de production. Puis rebuild Debug ARM64 et contrôle ABI strict.
- Commit workflow : `ebabbf310bd42e0eb5ef1c059a3959662f1cae5`.
- Run PR #51581048541 : queued au dernier relevé.
- Aucun APK validé n'est encore disponible. Prochaine validation requise : ABI exclusivement arm64-v8a, manifest fusionné inspecté, taille, SHA-256, artefact APK uploadé et téléchargement vérifié.

Aucune fusion, désinstallation, migration, suppression de données ou publication n'a été effectuée.


### MUDOO-LOG-0015 — File UI/produit et correction finale du diagnostic ARM64 — 24 décembre 2026

#### File de développement validée (sans création ni fusion de PR)
Base de toutes les nouvelles PR : HEAD #162 au moment de leur création. Les PR UI ne touchent aucune donnée ni logique de persistance.

0. **PR socle UI — préalable obligatoire**
   - Unifier `app_theme` et `mudoo_theme` en un thème unique ; supprimer les divergences après inventaire des usages.
   - Tokens plats et cohérents (couleurs, typographie, espacements, rayons, élévations) ; pas de surfaces décoratives/ombres/shapes non voulues.
   - Composants partagés : cartes, mini-lecteur, navigation, pochettes unies avec initiales.
   - Aucun changement de modèles, providers de données, services, DAO, SQLite, stockage, ni persistance.
   - Tests thème/widgets/goldens et vérification des écrans existants avant les PR écran.

1. PR UI Lecteur / Now Playing — depuis #162 après PR socle.
2. PR UI Accueil — depuis #162 après PR socle.
3. PR UI Bibliothèque — depuis #162 après PR socle.
4. PR Playlists — navigation vers `PlaylistsScreen` et `PlaylistDetailScreen`, branchement de « Add to Playlist » sur `playlistProvider`, un seul chemin canonique de persistance, tests ajout/affichage/redémarrage. Auditer le provider et les writers existants avant toute modification pour éviter les doublons. Cette PR n'est pas soumise à l'interdiction de logique métier des PR UI, mais ne doit pas créer de second writer.
5. PR nettoyage des titres — fonction pure isolée + tests unitaires (idempotence, Unicode, ponctuation, espaces, accents, extensions et cas limites), sans écriture de données implicite.
6. PR durée réelle — #141 : lire d'abord les métadonnées ID3 TLEN quand valides, puis fallback sur la durée fournie par le moteur audio ; ne jamais traiter TBPM comme une durée. Tests priorité/absence/valeur invalide/valeurs contradictoires.
7. #172 — ajouter des tests de non-duplication du compteur d'écoutes : reprise après pause (pas un nouveau démarrage si la même session continue), changement rapide de piste (un événement par piste effectivement démarrée), erreur de lecture (aucun événement si le démarrage n'est pas confirmé). Compléter avec interruption/reprise et répétition d'émissions d'état. #172 reste le writer canonique proposé de « Écoutes » ; accumulateur #127 réservé au temps réellement écouté plus tard.

#### #168 — diagnostic du run précédent et correction
- Run #51520256274 terminé en échec au contrôle ABI, après succès des builds Release et Debug.
- Le log prouve que le APK debug diagnostic contenait des libs natives arm64-v8a, armeabi-v7a et x86_64. Le contrôle a correctement refusé le livrable car la contrainte est ARM64 exclusivement.
- Taille intermédiaire du APK debug non validé : 186,428,904 octets. Pas de SHA de livraison, manifest fusionné exploitable ou artifact APK uploadé.
- Cause technique identifiée : les patterns Gradle JNI exclusions précédents omettaient le préfixe glob récursif attendu.
- Correction appliquée sur la branche #168 : `.github/workflows/manual_flutter_qa_apk.yml`, patterns remplacés par `**/lib/armeabi-v7a/**`, `**/lib/x86/**`, `**/lib/x86_64/**`.
- Commit : `dde7f3ae4205bdb91a530da2496b8ed3516110e6`.
- Nouveau run PR #168 : #51581116594, queued au moment de l'enregistrement. Aucun APK validé disponible à cet instant.
- À vérifier sur le nouveau run : présence exclusive de `lib/arm64-v8a/`, package/label Diagnostic, manifest fusionné (providers, authorities, permissions), taille, SHA-256 et upload. Si les patterns ne filtrent pas les libs apportées par les plugins, arrêter et corriger au niveau de la configuration ABI de la variante Debug plutôt que d'assouplir le contrôle.
- Aucune installation, désinstallation ou distribution effectuée.

Aucune fusion ni opération destructive n'a été effectuée.


#### MUDOO-LOG-0015 — état actualisé du run #51581048541
Au dernier relevé, les quatre jobs de validation (main, fix/l10n, intégration #162, merge ref #166) sont en cours. Le job build-diagnostic dépend de la réussite de la validation merge ref #166 et n'a donc pas encore démarré. Aucun nouvel APK, SHA, manifest ou artefact n'est disponible.

### Addendum MUDOO-LOG-0015-A — nouveau run #168 démarré
Après le commit workflow `dde7f3ae4205bdb91a530da2496b8ed3516110e6`, le run PR #168 `51581116594` a quitté l'état queued et est `in_progress`. Les jobs QA préalables sont encore en cours ; aucun job build Diagnostic ni artefact n'est encore disponible au dernier relevé. Le résultat du filtre JNI corrigé reste NON VÉRIFIÉ.


### MUDOO-LOG-0015 — File UI, Playlists, nettoyage titres et durée audio — 24 décembre 2026

#### Priorité P0 — artefact Diagnostic #168
- Le run #51520256274 a terminé en échec après build Debug réussi. Le contrôle ABI a trouvé des bibliothèques natives arm64-v8a, armeabi-v7a et x86_64 dans app-debug.apk ; il a correctement refusé l'APK multi-ABI. Exemples exacts : lib/armeabi-v7a/libdatastore_shared_counter.so et lib/armeabi-v7a/libllm_inference_engine_jni.so.
- Le chemin SDK et aapt fonctionnent. Le défaut se situe dans le filtrage ABI : l'exclusion JNI CI précédente n'a pas supprimé toutes les architectures.
- Correction sur la branche ci/manual-android-debug-apk : commit 69d67928ac967594ebc9c738e32e876e7f263889. Après le build Release de régression, le workflow modifie temporairement android/app/build.gradle.kts dans le runner pour appliquer abiFilters.clear() puis abiFilters += "arm64-v8a" uniquement au build Diagnostic. Cette mutation n'est pas commitée dans le dépôt et n'affecte pas le build Release antérieur.
- Nouveau run PR #51581188711 (run 45) en attente/validation des jobs préalables au dernier contrôle. Aucun artefact APK encore listé. Ne pas distribuer tant que le job Diagnostic ne réussit pas et que l'APK/manifest/SHA ne sont pas inspectés.
- Run précédent #51520256274 : build Release success, build Debug success, étape ABI/manifest/checksum failure, upload skipped. Les métadonnées de l'APK intermédiaire n'ont pas été conservées en artefact ; taille observée dans les logs : 186,428,904 octets, mais cette taille ne qualifie pas un artefact approuvé.

#### File de travail validée — ordre strict
0. **PR socle UI (préalable obligatoire)** : unifier app_theme / mudoo_theme en thème unique ; tokens plats ; composants partagés pour cartes, mini-lecteur, navigation et pochettes unies avec initiales. Aucun changement de données, persistance, modèle, DAO ou provider d'écriture.
1. **PR UI Lecteur** : écran Now Playing, présentation et composants visuels seulement.
2. **PR UI Accueil** : sections, cartes, états vides et composition visuelle seulement.
3. **PR UI Bibliothèque** : navigation, catégories, lignes et états visuels seulement.
4. **PR Playlists** : navigation vers PlaylistScreen / PlaylistDetailScreen ; brancher « Add to Playlist » sur playlistProvider ; un seul chemin de persistance canonique ; tests d'ajout, affichage et persistance après redémarrage. Avant implémentation, vérifier les callbacks existants et l'API réelle du provider pour éviter un second writer.
5. **PR nettoyage des titres** : fonction pure, sans effet de bord ni accès DB/UI ; tests unitaires couvrant espaces, ponctuation, casse, accents, caractères Unicode et chaînes vides ; préserver le titre source.
6. **PR durée réelle (#141)** : durée TLEN en premier si disponible et valide, sinon durée fournie par le moteur audio ; ne pas utiliser TBPM comme durée. Séparer durée du morceau et temps réellement écouté. Tests métadonnées absentes/invalides et fallback moteur.
7. **PR statistiques #172** : garder recordPlayById à la confirmation du démarrage comme writer canonique du compteur « Écoutes » ; ajouter tests non-duplication : reprise après pause (pas de nouveau comptage si même session), changement rapide de piste (une écoute par démarrage confirmé), erreur de lecture (aucune écoute si démarrage non confirmé). Le comportement exact pause/resume doit être spécifié par le contrat du compteur avant test. L'accumulateur #127 reste réservé au temps réellement écouté ultérieurement.

#### Règles de découpage
- Chaque PR neuve part du HEAD #162 actualisé au moment de sa création, en Draft, avec périmètre limité et checklist de preuve.
- #153 est une référence visuelle uniquement ; ne pas cherry-pick sa logique.
- Les PR UI n'introduisent aucune logique de persistance ni de données.
- Ordre d'exécution : priorité absolue à la livraison vérifiée de l'APK Diagnostic ; ensuite PR socle, puis UI écran par écran, puis Playlists, nettoyage titres, durée réelle et tests statistiques.
- Aucune fusion, désinstallation, migration ou suppression de données autorisée.


### MUDOO-LOG-0015 — File UI/Playlists/Stats et priorité artefact Diagnostic — 24 décembre 2026

#### File de développement approuvée (aucune PR créée)
Base commune de toutes les PR UI : HEAD #162 au moment de la création. Toutes les PR restent Draft, petites, isolées, sans fusion implicite.

0. **PR socle UI** — thème unique fusionnant app_theme et mudoo_theme ; tokens plats ; composants partagés (cartes, mini-lecteur, navigation, pochettes unies avec initiales). Aucun accès/écriture de données et aucun changement de persistance.
1. **PR UI Lecteur / Now Playing** — présentation seulement.
2. **PR UI Accueil** — présentation seulement.
3. **PR UI Bibliothèque** — catégories, lignes, navigation et états visuels seulement.
4. **PR Playlists** — navigation vers PlaylistScreen / PlaylistDetailScreen ; brancher « Add to Playlist » sur playlistProvider ; un seul chemin canonique de persistance ; tests ajout, affichage et persistance après redémarrage. Cette PR n'est pas une PR UI pure : elle doit être séparée des PR UI et dépendre de contrats/persistance préalablement audités ; ne pas ajouter un deuxième writer.
5. **PR nettoyage des titres** — fonction pure déterministe + tests unitaires, sans mutation du stockage ni changement des IDs historiques.
6. **PR durée réelle** — #141 : durée d'écoute réelle à partir de TLEN si fiable/disponible, puis durée mesurée par le moteur audio comme source de vérité runtime ; ne pas confondre TLEN (métadonnée de durée de piste) avec durée réellement écoutée. À isoler de « Écoutes ».
7. **Tests statistiques #172** — writer canonique « Écoutes » déclenché après confirmation playing == true. Ajouter tests de non-duplication : reprise après pause ne doit pas incrémenter à nouveau sans nouveau démarrage comptabilisable selon contrat ; changement rapide de piste ; erreur de lecture avant confirmation playing ; événements répétés/stream state répétés. Ajouter également test interruption/reprise et échec de recordPlayById (appel actuel unawaited) pour préciser retry/idempotence. #127 reste en pause pour futur accumulateur de durée, pas un second writer d'écoutes.

Ordre/dépendances recommandés : 0 → 1/2/3 (parallélisables après socle) ; Playlists séparée après audit du playlistProvider et du chemin de persistance existant ; nettoyage titres indépendant ; durée réelle après définition du contrat #141 ; tests #172 avant consolidation stats. Chaque PR depuis HEAD #162 réactualisé, sauf dépendance explicite documentée. Aucune PR n'a été créée dans cette intervention.

#### #168 — diagnostic du run échoué et nouveau run
- Run #51520256274 terminé FAILURE. Les builds Release et Debug ont réussi. L'échec réel du contrôle ABI est causé par le fait que la configuration de base dans la merge ref #162 + #166 contient `abiFilters += listOf("arm64-v8a", "armeabi-v7a")`, alors que le gate exige ARM64 exclusivement.
- Le log prouve la compilation Debug : `build/app/outputs/flutter-apk/app-debug.apk`, 186,428,904 octets. Ce fichier est resté dans le runner éphémère ; il n'a pas été uploadé et ne peut pas être livré. La présence dans le log ne constitue pas un artefact téléchargeable ni une validation ABI/manifest/SHA.
- Le commit #168 `69d67928ac967594ebc9c738e32e876e7f263889` (`ci: enforce ARM64 diagnostic ABI filter`) ajoute une modification temporaire du fichier Gradle dans le workspace runner uniquement : juste avant le build Diagnostic, il remplace le filtre app `arm64-v8a + armeabi-v7a` par `arm64-v8a` seul, avec vérification qu'un seul marqueur exact est présent. Le Release de contrôle s'exécute avant ce patch temporaire. Le changement ne touche pas le code versionné de #162/#166.
- Run #51581188711 sur ce nouveau HEAD : in_progress au dernier contrôle ; Repository Guard #51581188773 : success. Le job build/inspection/upload n'avait pas encore commencé au dernier relevé. Aucun artefact APK listé.
- Critères de remise : run complet ; artifact APK présent ; inspection ABI ne montrant que arm64-v8a ; package diagnostic ; manifest fusionné audité (providers, authorities, permissions) ; taille et SHA-256 enregistrés. Tant que ces preuves ne sont pas toutes disponibles, aucun lien APK ne doit être annoncé.
- La merge ref reste #162 + #166 (pas un merge réel). La portée de l'artefact doit être explicitée.

Aucune fusion, désinstallation, installation sur appareil, migration, suppression ou publication n'a été effectuée.


### MUDOO-LOG-0015 — File UI/produit et diagnostic ARM64 — 24 décembre 2026

#### Priorité absolue : artefact #168
- Le run #51520256274 est terminé en échec uniquement à l'étape « Verify diagnostic APK, ABI, merged manifest and checksum ». Les étapes Firebase, Release APK regression build et Debug Diagnostic APK build ont réussi.
- Le SDK est résolu à `/usr/local/lib/android/sdk`; `aapt` 37.0.0 fonctionne. APK identifié : package `com.mudoo.player.diag`, versionName 1.0.4, label Mudoo Diagnostic.
- La vérification ZIP montre `arm64-v8a`, mais également `armeabi-v7a` et `x86_64` (libdatastore_shared_counter.so et libllm_inference_engine_jni.so). Le gate strict ARM64 a donc correctement échoué. L'upload APK/manifest a été skipped. Les octets et SHA-256 de l'APK n'ont pas été calculés, car l'étape a échoué avant les commandes stat/sha256sum. Aucun APK ne doit être remis sur la base de ce run.
- Correction CI-only ajoutée sur la branche #168 : commit `56ae0ff23c044adfe3edc2f609d18c34ac1a4f33`. Après le build Release de régression, le job injecte des exclusions de packaging JNI pour `lib/armeabi-v7a/**`, `lib/x86/**`, `lib/x86_64/**` dans le workspace runner, puis construit l'APK Debug Diagnostic. Cela ne modifie pas le fichier Gradle versionné, le build Release, ni la configuration de production. C'est une correction candidate à confirmer par le prochain run, pas encore validée.
- Run PR #51581759948 (run_number 47) : queued au dernier relevé. Repository Guard #51581759831 : queued.
- Si le gate passe, collecter le lien artefact, nom, taille ZIP et SHA-256 APK (depuis apk-integrity.txt), vérifier ABI arm64-v8a exclusivement, puis lire diagnostic-merged-manifest.xml et diagnostic-manifest-audit.txt pour providers, authorities, exported et permissions. Le digest de l'archive ZIP GitHub ne remplace pas le SHA-256 du fichier APK.
- Le workflow build toujours la merge ref synthétique PR166 (#162 + #166), SHA `4a287d5b8a635026905ef8f8719ccec7e51fbdce`; ce n'est pas un build de #162 seul et il n'y a pas eu de merge GitHub.

#### File produit/UI validée — aucune PR créée à ce stade
Ordre de travail retenu, sans fusion automatique :
0. **PR socle UI** depuis le HEAD #162 courant : unifier `app_theme` et `mudoo_theme` en un thème canonique ; définir des tokens plats (couleurs, typographie, espacements, rayons, élévations nulles ou minimales selon le système) ; créer les composants partagés cartes, mini-lecteur, navigation et pochettes unies avec initiales. Périmètre présentation uniquement : aucune modification de modèles, providers de données, DAO, SQLite, stockage, services de persistance ou migrations. Ajouter tests de thème/composants, captures golden et vérification accessibilité.
1. **PR UI Lecteur / Now Playing** depuis le HEAD socle validé.
2. **PR UI Accueil** depuis le HEAD socle validé.
3. **PR UI Bibliothèque** depuis le HEAD socle validé.
   - Chaque écran dans sa propre PR draft, petite et réversible ; #153 sert de référence visuelle, pas de source à cherry-pick. Aucun changement de persistance ou de logique métier dans ces PR.
4. **PR Playlists** depuis le HEAD #162 validé, séparée des PR purement UI : navigation vers `PlaylistsScreen` et `PlaylistDetailScreen`, connecter « Add to Playlist » à `playlistProvider`, définir un unique chemin canonique de persistance, puis tests d'ajout, affichage, fermeture/réouverture et redémarrage de l'application. Préserver les données existantes ; aucune migration sans audit/sauvegarde/approbation. Vérifier qu'aucun callback ou second writer ne crée de chemin parallèle.
5. **PR nettoyage des titres** : fonction pure sans effet de bord, comportement déterministe et tests unitaires (espaces, casse, accents, ponctuation, chaînes vides, Unicode, idempotence). Ne pas modifier les titres stockés en base automatiquement ; présentation/normalisation à l'affichage sauf décision ultérieure.
6. **PR durée réellement écoutée** : traiter #141 comme référence de périmètre ; priorité à la durée fiable du moteur audio, puis fallback sur métadonnée ID3 `TLEN` lorsque pertinente/disponible. Ne pas utiliser `TBPM` comme durée. Séparer durée totale du morceau et temps effectivement écouté par session ; réutiliser l'accumulateur #127 seulement après audit et tests, sans le rendre writer du compteur « Écoutes ».

#### #172 — tests de non-duplication à ajouter
- reprise après pause : une seule écoute comptée pour le même démarrage logique, pas de nouvel événement juste parce que la lecture reprend ;
- changement rapide de piste : chaque piste réellement démarrée est comptée une fois, les pending IDs obsolètes ne sont pas attribués à la piste suivante ;
- erreur de lecture/échec avant playing : aucun événement d'écoute ;
- ajouter également test de transition répétée `playing == true`, interruption/reprise et comportement en cas d'échec de `recordPlayById` (actuellement lancé via `unawaited`).
Le contrat reste : #172 writer canonique de « Écoutes » = démarrage confirmé ; accumulateur #127 réservé au temps réellement écouté ultérieurement.

#### Gouvernance
- #162 demeure la base de consolidation ; #127 en pause.
- #153 n'est pas fusionnable telle quelle.
- Aucun PR socle/UI/Playlists/titres/durée n'a été créé dans cette intervention ; il s'agit d'une file de travail validée.
- Aucune fusion, désinstallation, migration, suppression de données ou publication n'a été effectuée.
