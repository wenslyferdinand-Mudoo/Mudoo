# MUDOO Snapshot Initial — Phase 0.0

**Date** : 2026-07-14
**Commit actuel** : `5dba24c` (HEAD -> main, origin/main, origin/HEAD)
**Branche** : `main`
**Flutter** : 3.41.6 (stable) — mise à jour disponible non appliquée (lecture seule)
**Dart** : 3.11.4
**DevTools** : 2.54.2
**Android SDK** : compileSdk 36 / targetSdk 36 / minSdk = `flutter.minSdkVersion` (valeur dynamique, non fixée en dur dans `build.gradle.kts`)
**Kotlin** : 2.1.0
**Gradle (AGP)** : 8.9.1

---

## GIT

### État du dépôt
`git status` révèle **20 fichiers modifiés non commités** + fichiers non trackés :

Modifiés : `MUDOO_GEMMA_AI_VISION.md`, `android/app/build.gradle.kts`, `lib/core/services/play_history_service.dart`, `lib/core_engine/events/event_types.dart`, `lib/features/lyrics/lyrics_repository.dart`, `lib/localization/app_localizations.dart` (+ 5 fichiers générés), `lib/main.dart`, `lib/providers/library_provider.dart`, `lib/services/database_service.dart`, `lib/services/metadata_service.dart`, `lib/services/unified_audio_service.dart`, `lib/ui/screens/player_screen.dart`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `pubspec.lock`, `pubspec.yaml`, `windows/flutter/generated_plugin_registrant.cc`, `windows/flutter/generated_plugins.cmake`.

Non trackés : `MUDOO_MASTER_PLAN.md`, `pubspec.lock.backup-pre-perfection`, `third_party/`.

> Ces modifications ont déjà été analysées fichier par fichier dans la session précédente (diff --stat + diff complet sur les 3 fichiers critiques + les autres). Résumé : 16/17 fichiers sains (features Gemma/home_widget/event bus/genres), 1 typo à corriger (`MUDOO_GEMMA_AI_VISION.md` ligne 1 : `tou#` au lieu de `#`), 1 point de friction avec le futur Milestone 1 Database Consolidation (`database_service.dart` a reçu +87 lignes de logique SharedPreferences).

### Dernier commit stable apparent
`5dba24c` — Merge PR #38 "bolt-scanning-optimization" — c'est le commit sur lequel `HEAD`, `origin/main` et le tag `mudoo-pre-perfectionnement-v1` pointent déjà (créé lors d'une étape précédente de cette même session).

### Branches existantes utiles
- `main` (courante)
- `backup-before-perfection` — **déjà créée** lors de l'étape 0.0 précédente (pointe sur `5dba24c`)
- `refactor/unify-audio-service-ssot`
- Branches remote : `origin/main`, `origin/develop`, plusieurs branches de sécurité/optimisation déjà mergées (`sentinel-fix-sqli...`, `bolt-search-optimization...`)

### Tags existants
- `mudoo-pre-perfectionnement-v1` — **déjà créé** lors de l'étape 0.0 précédente (pointe sur `5dba24c`)
- `pre-media-refactor-checkpoint`, `v1.0.3`, `v1.0.4`, `v1.0.5`

---

## ⚠️ CONFLIT DÉTECTÉ — Étape 2 non exécutée automatiquement

Le tag demandé `mudoo-pre-perfectionnement-v1` **existe déjà** (créé lors du snapshot précédent de cette session, sur le même commit `5dba24c`). Conformément à la règle *"ne jamais écraser une branche ou un tag existant"*, il n'a pas été recréé.

La branche demandée `backup-before-mudoo-perfectionnement` **n'existe pas encore** (nom différent de `backup-before-perfection` déjà existante), mais elle pointerait sur le **même commit** que la branche existante — création redondante sauf si un nom distinct est explicitement souhaité.

**Décision nécessaire de l'utilisateur** :
1. Réutiliser le snapshot existant (`backup-before-perfection` + `mudoo-pre-perfectionnement-v1`) — aucune action requise, ou
2. Créer en plus `backup-before-mudoo-perfectionnement` (nom alternatif, pas de conflit) pour clarté sémantique.

---

## ANALYSE FLUTTER / ANDROID

| Élément | Valeur |
|---|---|
| Flutter | 3.41.6 stable |
| Dart | 3.11.4 |
| Gradle/AGP | 8.9.1 |
| Kotlin | 2.1.0 |
| compileSdk / targetSdk | 36 / 36 |
| minSdk | dynamique (`flutter.minSdkVersion`, non fixé en dur) |
| Java | 17 (desugaring activé) |
| ABI | `arm64-v8a`, `armeabi-v7a` (x86 exclu) |
| Dépendances critiques audio | `just_audio 0.9.46`, `audio_service 0.18.15`, `audio_session 0.1.25`, `sqflite 2.4.2`, `hive 2.2.3` |
| Dépendance IA | `com.google.mediapipe:tasks-genai:0.10.14` (Gemma runtime, ajoutée dans les modifs non commitées) |
| ⚠️ Signing release | `signingConfig = signingConfigs.getByName("debug")` en bloc `release` — **le build release utilise actuellement la signature debug**, ce qui contredit `CHECKLIST_PLAYSTORE.md` (item 1.2 qui affirme un keystore de production ✅). Point à vérifier avant tout build de distribution — non corrigé ici (lecture seule). |

---

## flutter analyze --no-fatal-infos

```
Analyzing mudoo...
No issues found! (ran in 116.9s)
```

- **Erreurs** : 0
- **Warnings** : 0
- **Infos** : 0
- **Fichiers concernés** : aucun

État initial exact : **le dépôt compile analytiquement sans aucun problème**, malgré les 20 fichiers modifiés non commités.

---

## DÉCISION

**Statut : ⏸️ Bloqué**

**Raison précise** : conflit de nommage sur le tag `mudoo-pre-perfectionnement-v1` (déjà existant, même commit) — attente de décision utilisateur sur la stratégie de nommage du snapshot (réutiliser l'existant vs créer un nom alternatif), et confirmation sur le traitement des 20 fichiers non commités avant de considérer le snapshot "propre" pour démarrer la Phase 0.1.

Aucune modification, suppression ou commit n'a été effectué durant cette étape.
