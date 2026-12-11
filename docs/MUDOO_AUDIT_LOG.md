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
