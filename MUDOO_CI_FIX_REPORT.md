# MUDOO — RAPPORT DE CORRECTION CI (P0-3 / P0-4)

**Date** : 2026-11-23 · **Branche** : `fix/ci-qa-pipeline-tests` · **Commit** : `5ed9111` · **PR** : #125 (Draft)

---

## 1. État initial des workflows

| Workflow | État constaté |
|---|---|
| `qa_pipeline.yml` | **Invalide** — `if: hashFiles('maestro/smoke_test.yaml') != ''` au niveau job (inaccessible avant checkout) → tous les runs sur `main` échouaient en 0s (« workflow file issue »). Aucun `flutter test`. `distribute` avec `if: ... && always()` (contournement du statut des jobs). |
| `release.yml` | Tag `v*` → analyze + build APK → publication GitHub Release + Firebase Hosting + Vercel. **Aucun test** avant publication. |
| `sqlite-regression.yml` | Ciblé, fonctionnel (test DB recovery). |
| `pr_intelligence.yml` | Échec 0s pré-existant sur la branche PR (hors périmètre). |
| `repo_guard.yml` | OK. |

## 2. Cause exacte des échecs

- **P0-3** : expression `hashFiles()` dans `jobs.maestro-tests.if` — contexte non disponible à l'évaluation du job → workflow rejeté avant exécution.
- **P0-4** : absence totale d'étape `flutter test` dans `qa_pipeline.yml` et `release.yml`.

## 3. Fichiers modifiés (uniquement)

- `.github/workflows/qa_pipeline.yml`
- `.github/workflows/release.yml`

## 4. Modifications et justification

**`qa_pipeline.yml`** :
1. `hashFiles` retiré du `if` de job → remplacé par une étape `Check Maestro tests exist` (id `check`) produisant `has_tests` en output ; toutes les étapes Maestro conditionnées par `steps.check.outputs.has_tests == 'true'`. Fonctionnalité conservée (skip propre si `maestro/` absent).
2. Ajout du trigger `workflow_dispatch` (exécution manuelle).
3. Nouveau job `test` (`needs: analyze`) exécutant `flutter test`, avec upload d'artefact de diagnostics `if: failure()`.
4. `build` : `needs: analyze` → `needs: [analyze, test]` — l'APK n'est plus construit si les tests échouent.
5. `distribute` : `if: github.ref == 'refs/heads/main' && always()` → `if: github.ref == 'refs/heads/main'` — **`always()` supprimé** ; la distribution n'a lieu que si `build` (donc analyze+test) a réussi. `needs: build` conservé.

**`release.yml`** :
6. Étape `Flutter test` (`flutter test`) ajoutée entre analyze et build APK — la release échoue désormais si les tests échouent (fail-closed). Signature release **non touchée** (traitée en P0 séparé, comme demandé).

**Non ajouté** : gate `dart format` — aucun workflow existant n'impose le formatage et `dart format --set-exit-if-changed` signale **237/343 fichiers non formatés** ; l'ajouter rendrait la CI rouge pour une raison orthogonale. À traiter dans une PR de formatage dédiée.

## 5. Validations locales

| Vérification | Résultat |
|---|---|
| Syntaxe YAML (`yaml.safe_load` ×2) | ✅ OK |
| `dart format` probe | 237 fichiers changés → gate écarté (justifié §4) |
| `flutter pub get` / analyze / test locaux | Non relancés — inchangés par ce diff (workflows seuls) |

## 6. Résultats GitHub Actions réels (PR #125)

Run `45222093862` (`pull_request`, SHA `5ed9111`) — **la pipeline s'exécute réellement pour la première fois** :

| Job | Résultat |
|---|---|
| Flutter Analyze | ❌ failure — **110 issues** dont erreurs pré-existantes `origin/main` (`AppLocalizations` getters manquants, `EventTypes.trackAdded`, `upcomingQueue`…) = P0-1 confirmé en CI |
| Flutter Tests | ⏭️ skipped (needs analyze) |
| Build Release APK | ⏭️ skipped |
| Maestro UI Tests | ⏭️ skipped |
| Firebase App Distribution | ⏭️ skipped |

**Interprétation** : la mécanique de la pipeline est **validée** — échec propagé correctement, aucun APK construit ni distribué après l'échec. Le rouge est causé par les erreurs de compilation pré-existantes sur `main` (P0-1), **rapportées, non masquées** — exactement le comportement requis.

`Mudoo Repository Guard` : ✅ success. `pr_intelligence` : échec 0s pré-existant, inchangé.

## 7. Limitations

- `flutter test` et `build` n'ont pas encore été observés en exécution réelle (analyze échoue en amont) — ils le seront dès que P0-1 sera corrigé.
- Les erreurs l10n/`EventTypes` sont hors périmètre de cette correction (P0-1, prochaine étape recommandée).
- `pr_intelligence.yml` reste cassé (pré-existant).
- Tests widget : timeouts pré-existants (P1-8) probablement dus aux timers du visualiseur — non masqués, non corrigés ici.

## 8. Critères d'acceptation

| Critère | Statut |
|---|---|
| Workflow syntaxiquement valide | ✅ |
| Jobs démarrent correctement | ✅ (analyze exécuté 31 s) |
| `flutter analyze` exécuté | ✅ |
| `flutter test` exécuté | ⚠️ câblé (`needs` correct) mais non atteint — bloqué par P0-1 |
| Échecs de tests font échouer la pipeline | ✅ prouvé par l'échec analyze → skips |
| Aucun APK distribué après échec | ✅ distribute skipped |
| Rapports/diagnostics accessibles | ✅ artefact `flutter-test-diagnostics` ajouté |
| Aucun fichier utilisateur écrasé | ✅ worktree isolé, main intact |
| Aucun changement sur `main` | ✅ |
| PR #124 non modifiée | ✅ |

## Conclusion : **VALIDÉ** (mécanique CI) — la pipeline est réparée et fail-closed ; elle restera rouge tant que P0-1 (compilation `main`) et P1-8 (widget tests) ne sont pas corrigés, ce qui est le comportement correct et voulu.
