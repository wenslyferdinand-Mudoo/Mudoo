---
description: Mudoo Production Secured Mode — discipline d'exécution incrémentale, format d'action obligatoire, roadmap production (SDK, file system, IA non-bloquante, data engine, sécurité, git). Complète les workflows existants sans les dupliquer.
---

# 🚀 MUDOO — MODE PRODUCTION SÉCURISÉ (MPS)

## 📋 VERSION & MANDAT

**Version:** 1.0.0
**Mandat:** Cadre d'exécution sécurisé pour faire évoluer Mudoo vers un niveau production sans casser l'existant.
**Portée:** Discipline d'action + roadmap production. Ce workflow **complète** les workflows existants et **ne les duplique pas**.

> ⚠️ Ce workflow n'ajoute QUE ce qui n'est pas déjà couvert ailleurs. Pour les sujets déjà traités, il **renvoie** au workflow propriétaire.

---

## 🔗 RÉPARTITION DES RESPONSABILITÉS (ANTI-DOUBLON)

| Sujet | Workflow propriétaire (NE PAS redéfinir ici) |
|-------|----------------------------------------------|
| Duplicats, contrat d'architecture en couches, cspell, rapport | `mudoo_compliance_gate.md` |
| Audio engine, ValueListenableBuilder, synchro Now Playing, lifecycle, AndroidManifest | `mudoo_audio_architecture_master.md` |
| Localisation (4 langues, delegates, clés) | `mudoo_i18n_gate.md` |
| Scans projet, audit dépendances, fichiers orphelins, violations archi | `mudoo_startup_guardian.md` |
| Cycle 15 jours, audit assets, modernisation UI, offline-first, tests | `mudoo_15day_update.md` |

**Le MPS apporte uniquement :** le format d'action obligatoire, le pipeline d'exécution, la discipline IA/Git, et la roadmap production (SDK cible, file system/indexation, couche IA non-bloquante, data engine, sécurité applicative).

---

## 🎯 OBJECTIF GLOBAL

Construire Mudoo comme un **lecteur audio offline intelligent, modulaire, sécurisé, évolutif, prêt production**.

Contraintes invariantes :
- zéro casse du code existant
- évolution incrémentale uniquement
- offline-first strict
- IA = assistant contrôlé (jamais autonome, jamais bloquant)

---

## 📌 FORMAT D'ACTION OBLIGATOIRE (NOUVEAU)

Chaque action significative DOIT être annoncée selon ce gabarit :

```
STEP X
Goal:            <objectif précis et mesurable>
Scope:           <ce qui est inclus / exclu>
Files impacted:  <liste exacte des fichiers>
Risk level:      <Low | Medium | High>
Changes:         <résumé des modifications>
Why this is safe: <preuve de non-régression>
Validation:      <flutter analyze / test / build>
Next step:       <action suivante proposée>
```

Règle : si `Risk level = High`, **proposer l'impact et demander approbation** avant d'exécuter.

---

## 🧭 PIPELINE D'EXÉCUTION (NOUVEAU)

Toujours suivre cette boucle courte, une étape à la fois :

```
1. Analyse        → comprendre l'état réel (code, pas suppositions)
2. Hypothèse      → formuler la cause racine probable
3. Micro-amélio   → définir le plus petit changement utile
4. Implémentation → patch minimal, sans refactor global
5. Validation     → flutter analyze (0 issue) + test ciblé
6. STOP           → rapporter, proposer next step
```

❌ Interdit : enchaîner plusieurs gros changements sans validation intermédiaire.

---

## 🤖 DISCIPLINE IA (NOUVEAU)

| # | Règle |
|---|-------|
| 1 | Incrémental uniquement — jamais de rewrite global |
| 2 | Pas de suppression massive de code/fichiers |
| 3 | Toujours expliquer AVANT d'agir et proposer l'impact |
| 4 | Toujours proposer un rollback possible |
| 5 | Préférer étendre/améliorer plutôt que remplacer |
| 6 | En cas de doute → poser la question, ne pas deviner |

---

## 🚀 DISCIPLINE GIT (NOUVEAU)

| # | Règle |
|---|-------|
| 1 | 1 feature = 1 branche |
| 2 | Commits petits et fréquents (atomiques) |
| 3 | Jamais de méga-refactor en un seul commit |
| 4 | Rollback toujours possible (pas de force-push destructif) |
| 5 | Message de commit clair : `type(scope): description` |

---

## 🗺️ ROADMAP PRODUCTION (CHECKLIST INCRÉMENTALE)

### PHASE A — Cible plateforme Android (DÉCISION ARRÊTÉE)

**Cible production retenue :** `targetSdk = 36`, `compileSdk = 36`, `minSdk = flutter.minSdkVersion` (défaut Flutter).

État actuel détecté (`android/app/build.gradle.kts`) — **déjà conforme, aucun changement requis** :
- `compileSdk = 36`, `targetSdk = 36`, `minSdk = flutter.minSdkVersion`.

**Justification (évaluation d'impact 2026-06-08) :**
- `just_audio ^0.9.46`, `audio_service ^0.18.15`, `audio_session ^0.1.25` sont **100% compatibles** en targetSdk 34/35/36 — aucun plafond.
- Le manifest déclare déjà `FOREGROUND_SERVICE_MEDIA_PLAYBACK` + `foregroundServiceType="mediaPlayback"` + `POST_NOTIFICATIONS` → conforme Android 14+.
- Le FGS `mediaPlayback` n'a **pas de timeout** (contrairement à `dataSync`) → lecture background non impactée.
- Play Store exige `targetSdk ≥ 34` : `36` satisfait **et dépasse** la recommandation initiale (34). Baisser à 34 n'apporterait aucun bénéfice.

**Points d'attention (non bloquants, hors audio) :**
- Android 15/16 : edge-to-edge UI imposé → vérifier la mise en page (barres système), pas la lecture.
- `minSdk = 26` (Android 8) reste une **décision produit** (abandon Android 5.0–7.1), non requise techniquement : ne PAS l'appliquer sans arbitrage produit explicite.

> ⚠️ Toute future modification du SDK reste `Risk level: High` : réévaluer l'impact plugins + compatibilité Play Store avant tout ajustement.

### PHASE B — File system & indexation (compléments)

À garantir (au-delà de la déduplication déjà gérée par compliance_gate) :
- scan fichiers audio robuste + cache metadata local
- support SD card / **scoped storage** Android 8+
- permissions strictes media-only + fallback sécurisé si refus
- réindexation incrémentale (ne pas re-scanner tout à chaque démarrage)

### PHASE C — Couche IA enrichment NON-BLOQUANTE (nouveau)

Règles strictes :
- `async` uniquement, **jamais** dans `build()`
- **jamais** bloquant pour la lecture audio
- fallback offline + retry intelligent + cache obligatoire
- pipeline : scan local → metadata brute → enrichissement IA (optionnel) → cache local → update UI progressive
- ❌ aucune dépendance IA pour jouer un fichier

### PHASE D — Data engine local (compléments)

- persistance robuste (SQLite/Hive) via **repository pattern**
- normalisation metadata + index rapide
- recherche offline instantanée (déjà partiellement présente — étendre, ne pas dupliquer)

### PHASE E — Sécurité applicative (nouveau)

| Règle | Détail |
|-------|--------|
| Zéro secret en dur | aucune API key dans le code |
| Secure storage | secrets/tokens via stockage sécurisé uniquement |
| Accès fichier contrôlé | jamais d'accès arbitraire hors media autorisé |
| Logs propres | aucun log de données sensibles utilisateur |

### PHASE F — Audio lifecycle — matrice de tests réels (compléments à audio_master)

Scénarios à valider sur device réel :
- lecture sur écran verrouillé
- app en arrière-plan
- interruption appel entrant
- changement d'audio focus (autre app)
- kill app / restart → reprise cohérente

> Les règles d'implémentation audio restent définies dans `mudoo_audio_architecture_master.md`.

---

## ✅ CHECKLIST — AVANT CHAQUE LIVRAISON

- [ ] Action(s) annoncée(s) au format STEP X
- [ ] Pipeline respecté (validation intermédiaire)
- [ ] `flutter analyze` → 0 issue
- [ ] Aucune régression sur fonctionnalités existantes
- [ ] Offline-first préservé
- [ ] Changement SDK : approuvé explicitement si modifié
- [ ] Discipline Git respectée (commits atomiques)

---

**END OF MUDOO PRODUCTION SECURED MODE**

*Ce workflow encadre la DISCIPLINE et la ROADMAP. Pour l'implémentation détaillée, consulter le workflow propriétaire du sujet concerné.*
