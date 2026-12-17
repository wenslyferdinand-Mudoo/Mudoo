# CHECKLIST PLAY STORE OFFICIELLE — MUDOO (2026)
## AUDIO + IA OFFLINE GEMMA — PRODUCTION READY AUDIT

> **Version :** 1.0.0+1  
> **AAB :** `build/app/outputs/bundle/release/app-release.aab` (81.1 MB)  
> **Dernière mise à jour :** 17 juin 2026  
> **Reviewer :** Lead Engineer — Wensly Ferdinand

---

## LÉGENDE

| Symbole | Signification |
|---------|---------------|
| ✅ | Validé — prêt |
| ⏳ | En cours / à faire |
| ❌ | Bloquant — non résolu |
| ⚠️ | Risque accepté / suivi requis |

---

## 1. BUILD & SIGNING

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 1.1 | `flutter build appbundle --release` passe sans erreur | ✅ | Build 81.1 MB — 17/06/2026 |
| 1.2 | AAB signé avec keystore de production (non debug) | ✅ | SHA256withRSA, valide jusqu'en 2053 |
| 1.3 | `key.properties` hors du repo git | ✅ | `android/key.properties` gitignored |
| 1.4 | `mudoo-release.jks` hors du repo git | ✅ | `C:/Users/.../keystore/` — gitignored |
| 1.5 | R8 / ProGuard rules complètes | ✅ | MediaPipe, AutoValue, Flutter, Firebase |
| 1.6 | `isMinifyEnabled = true` en release | ✅ | |
| 1.7 | `isShrinkResources = true` en release | ✅ | |
| 1.8 | ABI filters : `arm64-v8a` + `armeabi-v7a` | ✅ | x86_64 exclu (production ARM only) |
| 1.9 | `debugShowCheckedModeBanner: false` | ✅ | |
| 1.10 | Backup keystore offline sécurisé | ⏳ | À confirmer (USB drive / coffre) |
| 1.11 | `debuggable = false` en release | ⏳ | Vérifier dans `build.gradle.kts` |
| 1.12 | `flutter clean` + `flutter pub get` avant chaque build release | ⏳ | Évite les artéfacts de cache |
| 1.13 | `multiDex` enabled | ✅ | Présent dans `build.gradle.kts` |
| 1.14 | `coreLibraryDesugaring` enabled | ✅ | Présent dans `build.gradle.kts` |
| 1.15 | Flutter stable channel (pas beta/dev) | ⏳ | Confirmer avec `flutter channel` |
| 1.16 | Upload key ≠ app signing key (Play App Signing) | ⏳ | À activer sur Play Console |

---

## 2. SDK & COMPATIBILITÉ

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 2.1 | `compileSdk = 36` | ✅ | |
| 2.2 | `targetSdk = 36` | ✅ | Play Store 2025+ compliant |
| 2.3 | `minSdk = 26` (Android 8.0 Oreo) | ✅ | Au-dessus du minimum MediaPipe (24) |
| 2.4 | Gemma runtime minimum API 29 enforced | ✅ | `GemmaCompatibilityChecker` |
| 2.5 | Java 17 compatibility | ✅ | `JavaVersion.VERSION_17` |
| 2.6 | Kotlin 2.1.0 | ✅ | |
| 2.7 | `flutter_launcher_icons min_sdk_android` aligné sur 26 | ⏳ | Actuellement 21 dans pubspec.yaml |
| 2.8 | Edge-to-edge validé sur Android 15 (API 35+) | ⏳ | À tester sur device physique |
| 2.9 | `x86` / `x86_64` exclus du build production | ✅ | ABI filters ARM only |

> 📌 **Note Google Play 2026 :** API 35+ requis pour toute nouvelle application. API 36 recommandé pour compatibilité future maximale. `targetSdk = 36` ✅ conforme.

---

## 3. PERMISSIONS & MANIFEST

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 3.1 | `READ_MEDIA_AUDIO` déclaré (Android 13+) | ⏳ | Vérifier dans AndroidManifest.xml |
| 3.2 | `READ_EXTERNAL_STORAGE` (Android ≤ 12) | ⏳ | Vérifier maxSdkVersion correct |
| 3.3 | `FOREGROUND_SERVICE` + type `mediaPlayback` | ✅ | Audio background OK |
| 3.4 | `FOREGROUND_SERVICE_DATA_SYNC` pour download Gemma | ❌ | Absent — Doze Android 12+ risk |
| 3.5 | `POST_NOTIFICATIONS` demandé au runtime (Android 13+) | ⏳ | À confirmer dans code |
| 3.6 | Permissions Bluetooth (casques, Android 12+) | ⏳ | Vérifier `BLUETOOTH_CONNECT` |
| 3.7 | Pas de permission réseau non justifiée | ⚠️ | INTERNET utilisé pour Firebase + metadata |

---

## 4. IA GEMMA — STABILITÉ

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 4.1 | `Semaphore(1)` sur inference (concurrence) | ✅ | |
| 4.2 | `Mutex` sur `loadModel` / `unloadModel` | ✅ | |
| 4.3 | `OutOfMemoryError` catchée sur `loadModel` | ✅ | |
| 4.4 | `OutOfMemoryError` catchée sur `infer` | ✅ | |
| 4.5 | `@Volatile` sur `llm` | ❌ | Race condition inter-threads — à corriger |
| 4.6 | `@Volatile` sur `downloadJob` | ❌ | Visibilité mémoire non garantie |
| 4.7 | `forceUnload()` sans `runBlocking` sur main thread | ❌ | ANR risk si inference active dans `onDestroy` |
| 4.8 | SHA-256 checksums remplis pour E2B et E4B | ❌ | Vides — à remplir avant CDN live |
| 4.9 | Foreground service pour téléchargement modèle | ❌ | Manquant — Doze coupe le download |
| 4.10 | Compatibilité check Gemma cachée (pas de 3× appel) | ⚠️ | Redondant mais non bloquant |
| 4.11 | Testé sur device 4 GB RAM (E2B) | ⏳ | |
| 4.12 | Testé sur device 8 GB RAM (E4B) | ⏳ | |
| 4.13 | Timeout inference anti-freeze configuré | ❌ | Absent — inference peut geler l'UI indéfiniment |
| 4.14 | KV cache limité (`maxTokens` contrôlé) | ✅ | `maxTokens = 1024` défini |
| 4.15 | Fallback mode LIGHT / LOW device | ⏳ | `GemmaCapabilityLevel.LIMITED` géré ? |
| 4.16 | Nettoyage context modèle après usage session | ⏳ | `unloadModel()` appelé systématiquement ? |

**⚠️ Risques IA supplémentaires à surveiller**

| Risque | Gravité | Statut |
|--------|---------|--------|
| Inference concurrent indirect (spam UI) | 🔴 | `Semaphore(1)` protège mais queue illimitée |
| Fuite mémoire via callbacks natifs MediaPipe | 🟡 | Non vérifiable sans device test |
| Double instance modèle chargée | 🟡 | Mutex protège — vérifié |
| Absence backpressure sur inference queue | 🔴 | Appels Flutter rapides saturent le semaphore |

---

## 5. AUDIO ENGINE

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 5.1 | `just_audio` background playback fonctionnel | ✅ | `UnifiedAudioService` |
| 5.2 | Notification lock screen avec contrôles | ✅ | `audio_service` + MediaSession |
| 5.3 | Gestion audio focus (appels entrants) | ✅ | `audio_session` |
| 5.4 | Égaliseur Android (`AndroidEqualizer`) | ✅ | Lazy-init avec fallback |
| 5.5 | `on_audio_query` désactivé — scan custom validé | ❌ | Critique — bibliothèque potentiellement vide |
| 5.6 | Scan `READ_MEDIA_AUDIO` testé Android 13/14 | ⏳ | |
| 5.7 | Support formats : MP3, FLAC, AAC, WAV, M4A | ⏳ | À confirmer sur device |
| 5.8 | `forceUnload()` ANR-safe | ❌ | Lié à item 4.7 |
| 5.9 | Queue / Shuffle / Repeat stables | ⏳ | À valider sur device |
| 5.10 | `home_widget_service` testé (widget écran d'accueil) | ⏳ | |
| 5.11 | Conflit audio service / inference CPU géré | ⏳ | Simultané : audio + Gemma sur low-end |
| 5.12 | Audio focus management strict (appel + notification) | ✅ | `audio_session` configuré |
| 5.13 | Playback restart après kill app testé | ⏳ | |

---

## 6. ARCHITECTURE & DETTE TECHNIQUE

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 6.1 | Fichiers audio morts supprimés | ❌ | `audio_service_new.dart`, `mudoo_audio_service.dart`, `audio_service_final.dart`, `audio_player_service.dart` |
| 6.2 | `recommendation_service.dart` vs `_final` unifié | ❌ | Deux implémentations actives |
| 6.3 | `auth_service.dart` vs `auth_service_final.dart` unifié | ❌ | Deux implémentations actives |
| 6.4 | `futurist_now_playing_screen.dart` profilé (138 KB) | ❌ | Jank potentiel — profiler avec DevTools |
| 6.5 | Dual state management (Provider + Riverpod) unifié | ⚠️ | Risque futur — acceptable pour v1.0 |
| 6.6 | Dual database (SQLite + Hive) — sync vérifiée | ⚠️ | Risque désync — acceptable pour v1.0 |
| 6.7 | `unused_import` `main_screen.dart` dans `main.dart` | ⏳ | Warning analyze — facile à corriger |

---

## 7. SÉCURITÉ

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 7.1 | Keystore hors du repo | ✅ | |
| 7.2 | `key.properties` gitignored | ✅ | |
| 7.3 | Pas de credentials hardcodés dans le code | ⏳ | À vérifier dans `auth_service_final.dart` |
| 7.4 | Firebase rules Firestore restrictives | ⏳ | À auditer |
| 7.5 | `encrypt` / `crypto` packages — usage justifié | ⏳ | Vérifier contexte d'utilisation |
| 7.6 | SHA-256 modèles Gemma | ❌ | Vides — modèle corrompu accepté silencieusement |
| 7.7 | `debug_console.dart` — `runtimeType.toString()` en prod | ⚠️ | `no_runtimetype_tostring` — risque obfuscation R8 |

---

## 8. OFFLINE-FIRST

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 8.1 | Lecture audio sans internet | ✅ | 100% local |
| 8.2 | Inference Gemma sans internet | ✅ | 100% local après download |
| 8.3 | Login Firebase hors ligne | ❌ | Impossible — comportement attendu documenté ? |
| 8.4 | Comportement mode avion documenté dans l'app | ⏳ | UI doit indiquer les features hors ligne |
| 8.5 | Firebase Remote Config — fallback valeurs par défaut | ⏳ | Vérifier que l'app démarre sans réseau |
| 8.6 | `music_recognition_api.dart` — état feature hors ligne | ❌ | Appel réseau externe — feature morte hors ligne |
| 8.7 | Scoped storage compatible Android 11+ | ⏳ | Vérifier accès sans `MANAGE_EXTERNAL_STORAGE` |
| 8.8 | App démarre normalement en mode avion (sans crash) | ⏳ | Firebase Remote Config doit avoir un fallback |

---

## 9. UI / UX

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 9.1 | Splash screen natif Android 12+ configuré | ✅ | `flutter_native_splash` |
| 9.2 | `debugShowCheckedModeBanner` désactivé | ✅ | |
| 9.3 | Orientation : portrait uniquement verrouillé | ✅ | |
| 9.4 | `futurist_now_playing_screen.dart` profilé 60fps | ⏳ | Fichier 138 KB — à tester sur mid-range |
| 9.5 | `home_screen.dart` (73 KB) — scroll performance | ⏳ | |
| 9.6 | `library_screen.dart` (102 KB) — scroll performance | ⏳ | |
| 9.7 | Textes localisés FR/EN/HT/ES (aucun hardcodé) | ⏳ | Vérifier écrans récents |
| 9.8 | Gestion erreur OOM affichée à l'utilisateur | ✅ | PlatformException propagée au UI |
| 9.9 | Gestion erreur stockage insuffisant affichée | ✅ | `INSUFFICIENT_STORAGE` géré |

---

## 10. PLAY STORE — SOUMISSION

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 10.1 | `versionCode` et `versionName` corrects | ✅ | 1.0.0+1 |
| 10.2 | App Bundle (AAB) uploadé — pas APK | ✅ | `app-release.aab` |
| 10.3 | Google Play App Signing activé | ⏳ | À activer lors de la soumission |
| 10.4 | SHA-1 / SHA-256 Play Console → Firebase | ⏳ | Récupérer depuis Play Console après signing |
| 10.5 | Screenshots et assets Play Store prêts | ⏳ | |
| 10.6 | Description + politique de confidentialité | ⏳ | Obligatoire — données Firebase collectées |
| 10.7 | Déclaration contenu IA générative | ⏳ | Play Store policy 2024+ |
| 10.8 | `targetSdk ≥ 34` — conforme règle Play Store 2025 | ✅ | targetSdk = 36 |
| 10.9 | Testé sur Android 8.0, 10, 12, 13, 14 | ⏳ | |
| 10.10 | Testé sur low-end (4 GB RAM) + mid-range | ⏳ | |

---

## 11. IA FEATURES — VALIDATION FONCTIONNELLE

| # | Feature | Statut | Risque |
|---|---------|--------|--------|
| 11.1 | Recommandations musicales offline | ⏳ | Qualité dépend du modèle chargé |
| 11.2 | Assistant intent → action mapping | ⏳ | Hallucination possible sur metadata audio |
| 11.3 | Recherche sémantique locale | ⏳ | |
| 11.4 | Génération playlists automatiques IA | ⏳ | |
| 11.5 | Classification audio (genre / langue) | ⏳ | Faux positifs sur metadata incomplète |
| 11.6 | Réponse IA < 3s (UX acceptable) | ⏳ | Sur low-end peut dépasser 10s |
| 11.7 | Dépendance E4B non bloquante si seul E2B dispo | ⏳ | Dégrader gracieusement |

---

## 12. PERFORMANCE & STABILITÉ

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 12.1 | RAM minimum 4 GB recommandé (E2B) | ⚠️ | Documenté dans store listing |
| 12.2 | Fallback mode LOW / LIGHT sur devices < 4 GB | ⏳ | `GemmaCapabilityLevel` à vérifier |
| 12.3 | OOM handling global (load + inference) | ✅ | Catchée explicitement |
| 12.4 | Inference CPU-bound sur thread isolé | ✅ | `Dispatchers.IO` + `Semaphore(1)` |
| 12.5 | Download IA throttlé (anti spam EventChannel) | ⚠️ | 6000 émissions pour 1.5 GB — acceptable |
| 12.6 | Boucle benchmark non répétée au runtime | ✅ | Benchmark retiré du code |
| 12.7 | GC pressure pendant download modèle | ⏳ | À mesurer avec Android Profiler |
| 12.8 | Audio + IA simultané testé (low-end) | ⏳ | Scénario critique non validé |
| 12.9 | `futurist_now_playing_screen.dart` 60fps vérifié | ❌ | 138 KB — profiling obligatoire |

---

## 13. TESTS OBLIGATOIRES AVANT RELEASE

### Scénarios critiques

| # | Scénario | Statut |
|---|----------|--------|
| 13.1 | Cold start + IA immédiate | ⏳ |
| 13.2 | 10+ requêtes IA rapides en succession | ⏳ |
| 13.3 | Audio + IA simultané | ⏳ |
| 13.4 | Mode avion complet (toutes features) | ⏳ |
| 13.5 | Kill app mid-inference | ⏳ |
| 13.6 | Download pause / resume modèle IA | ⏳ |
| 13.7 | Rotation écran pendant inference active | ⏳ |
| 13.8 | Simulation low RAM (4 GB device) | ⏳ |
| 13.9 | Scan bibliothèque > 1000 fichiers audio | ⏳ |
| 13.10 | Bluetooth casque : connect / disconnect pendant lecture | ⏳ |

### Stress tests

| # | Test | Statut |
|---|------|--------|
| 13.11 | Download complet modèle 1.5 GB | ⏳ |
| 13.12 | 50k+ émissions EventChannel UI | ⏳ |
| 13.13 | Inference spam (100 requêtes back-to-back) | ⏳ |
| 13.14 | Multitâche : WhatsApp + Mudoo + IA active | ⏳ |

---

## 14. RELEASE BUILD — COMMANDES

```bash
# Séquence obligatoire avant chaque release
flutter clean
flutter pub get
flutter build appbundle --release

# Vérification AAB
# Output attendu :
# ✓ Built build\app\outputs\bundle\release\app-release.aab
```

| # | Étape | Statut |
|---|-------|--------|
| 14.1 | `flutter clean` exécuté | ⏳ |
| 14.2 | `flutter pub get` exécuté | ⏳ |
| 14.3 | Build sans warning/erreur | ✅ | 
| 14.4 | AAB vérifié avec `keytool -printcert` | ✅ | Signé SHA256withRSA |
| 14.5 | Taille AAB raisonnable (< 150 MB hors modèle) | ✅ | 81.1 MB |

---

## 15. STORE LISTING — ASO + CONVERSION

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 15.1 | Icône 512×512 px | ⏳ | |
| 15.2 | Feature graphic 1024×500 px | ⏳ | |
| 15.3 | Screenshots UI (5–8 minimum) | ⏳ | |
| 15.4 | Vidéo preview (fortement recommandé) | ⏳ | |
| 15.5 | Description mentionne « offline AI » clairement | ⏳ | Obligatoire — Play Store policy IA 2024+ |
| 15.6 | Description : « local inference (Gemma) » | ⏳ | Évite rejet pour promesse cloud non tenue |
| 15.7 | Politique de confidentialité URL valide | ⏳ | Obligatoire (données Firebase collectées) |

---

## 16. GOOGLE PLAY POLICY — DATA SAFETY

| # | Item | Statut | Notes |
|---|------|--------|-------|
| 16.1 | Data Safety Form complété | ⏳ | Obligatoire avant publication |
| 16.2 | Déclaré : aucune donnée audio envoyée au serveur | ⏳ | IA 100% locale |
| 16.3 | Déclaré : IA inference locale (pas cloud) | ⏳ | |
| 16.4 | Firebase Analytics déclaré (données collectées) | ⏳ | Collecte anonyme à déclarer |
| 16.5 | Déclaration contenu IA générative | ⏳ | Play Store policy 2024+ |
| 16.6 | Pas de tracking utilisateur via IA | ✅ | Modèle local, pas de logs envoyés |

> ❌ **Risques de rejet Play Store :**
> - Mentionner « IA » sans préciser « offline » dans la description
> - Permissions non justifiées dans le manifest
> - Collecte implicite de données audio non déclarée
> - Data Safety Form incomplet ou incohérent avec le code

---

## RÉSUMÉ EXÉCUTIF

| Catégorie | ✅ OK | ⏳ À faire | ❌ Bloquant |
|-----------|-------|-----------|------------|
| Build & Signing | 9 | 1 | 0 |
| SDK & Compat | 6 | 2 | 0 |
| Permissions | 2 | 4 | 1 |
| Gemma IA | 4 | 2 | 6 |
| Audio Engine | 3 | 5 | 2 |
| Architecture | 0 | 1 | 4 |
| Sécurité | 2 | 3 | 2 |
| Offline-First | 2 | 2 | 2 |
| UI/UX | 3 | 5 | 0 |
| Play Store | 3 | 7 | 0 |
| **TOTAL** | **34** | **32** | **17** |

---

## BLOQUANTS PRIORITAIRES AVANT UPLOAD

```
❌ B-1  on_audio_query désactivé — valider scan custom Android 13/14
❌ B-2  @Volatile manquant sur llm et downloadJob (GemmaInferenceService.kt)
❌ B-3  forceUnload() ANR risk — runBlocking sur main thread
❌ B-4  SHA-256 checksums vides (E2B + E4B)
❌ B-5  Foreground service manquant pour download Gemma (Doze Android 12+)
❌ B-6  futurist_now_playing_screen.dart (138 KB) — profiler impérativement
❌ B-7  Fichiers services morts à supprimer (4 fichiers audio, 2 auth, 2 reco)
```

---

## VERDICT TECHNIQUE FINAL

| Condition | Critères | État actuel |
|-----------|----------|-------------|
| 🟢 **READY FOR RELEASE** | Zéro crash path · IA stable sous test · Signing OK · UX gérée | ❌ Non atteint |
| 🟡 **BETA** | IA non testée low-end · Performance non validée · Tests device manquants | ✅ État actuel |
| 🔴 **NOT READY** | Crash inference · Permissions incorrectes · Architecture IA instable | ❌ Non applicable |

**Statut Mudoo v1.0.0+1 : 🟡 BETA — soumettre en Internal Test Track uniquement.**

---

## NEXT STEPS LOGIQUES

```
👉 STEP 1 — Corriger les 7 bloquants (voir section BLOQUANTS PRIORITAIRES)
👉 STEP 2 — TEST DEVICE RÉEL (obligatoire avant tout upload)
            → Samsung Galaxy S9+ (4GB) — E2B test
            → Device 8GB RAM — E4B test
            → Android 13/14 — permissions audio
👉 STEP 3 — INTERNAL TEST TRACK Play Store
            → Upload AAB en test interne
            → 5–10 testeurs minimum
👉 STEP 4 — STRESS IA + AUDIO COMBINÉ
            → Scénarios 13.1 → 13.14
👉 STEP 5 — STAGED ROLLOUT
            → 10% → 25% → 50% → 100%
```

---

*Généré automatiquement suite à l'audit pre-release du 17 juin 2026.*
