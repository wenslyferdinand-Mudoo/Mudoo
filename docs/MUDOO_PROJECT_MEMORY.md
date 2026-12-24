# MUDOO — Mémoire technique centrale du projet

> **Document vivant de référence.** Mis à jour le 19 décembre 2026.  
> **Dépôt principal :** [wenslyferdinand-Mudoo/Mudoo](https://github.com/wenslyferdinand-Mudoo/Mudoo)  
> **Statut de cette initialisation :** préparé sur une branche documentaire dédiée ; PR Draft à relire ; aucun changement sur `main`.

## 0. Règles d'utilisation de cette mémoire

Cette mémoire est la référence documentaire persistante du projet. Elle doit être consultée avant chaque audit, correction, revue de PR, analyse CI, changement d'architecture ou préparation de release. Elle ne remplace jamais la vérification du dépôt à son état courant.

### Hiérarchie des preuves

1. **Preuve actuelle** : code et configuration lus sur un SHA identifié, exécution CI liée à ce SHA, logs, tests, build, artefact vérifié ou test physique documenté.
2. **Métadonnée GitHub actuelle** : état PR/issue/branche, SHA, checks, revue et commentaires lus directement sur GitHub.
3. **Décision du propriétaire** : autorisation explicite, périmètre, limites et date.
4. **Document historique** : audit, dossier ou rapport antérieur. À revalider avant de le présenter comme état actuel.
5. **Déclaration utilisateur ou agent** : à attribuer explicitement et à distinguer d'une preuve indépendante.
6. **Hypothèse** : toujours marquée comme telle, jamais présentée comme un défaut confirmé.

Un fichier ou une classe existante ne prouve pas qu'une fonctionnalité fonctionne. Un test unitaire ne prouve pas le comportement sur appareil. Un ancien run vert ne valide pas un SHA plus récent. Une PR « mergeable » n'est pas une autorisation de merge.

### Cycle obligatoire de mise à jour

Avant une intervention :
- lire cette mémoire et le dernier journal ;
- relire l'issue maîtresse #121 et l'issue fonctionnelle concernée ;
- récupérer les SHA actuels de `main`, de la branche et de la PR ;
- relire le diff complet et les checks attachés au SHA exact ;
- vérifier les autorisations et le périmètre autorisé.

Après chaque audit ou amélioration :
- mettre à jour cette mémoire si un fait durable, une décision ou un statut a changé ;
- ajouter une entrée datée et append-only dans [MUDOO_AUDIT_LOG.md](MUDOO_AUDIT_LOG.md) ;
- ajouter un commentaire de synthèse dans l'issue maîtresse [#121](https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/121) ;
- ajouter un commentaire dans la PR ou l'issue technique concernée si des constats lui sont spécifiques ;
- citer les liens vers les commits, checks, logs et rapports ;
- consigner les tests non exécutés et les preuves manquantes.

Ne jamais écraser l'historique pour faire disparaître un échec. Corriger une entrée factuellement erronée avec une note de rectification datée.

### Statuts normalisés

| Statut | Signification |
|---|---|
| CONFIRMÉ / PASS | preuve positive sur le SHA et l'environnement indiqués |
| ÉCHEC / FAIL | exécution réelle échouée, avec preuve |
| PARTIEL | certains critères passent, d'autres échouent ou manquent |
| BLOQUÉ | une dépendance, permission ou cause externe empêche la validation |
| NON VÉRIFIÉ | pas de preuve suffisante ou accès/logs indisponibles |
| HISTORIQUE | observation datée, non garantie actuelle |
| SUSPENDU | chantier volontairement arrêté par décision de gouvernance |
| À DÉCIDER | choix technique ou produit en attente du propriétaire |

**Attribution obligatoire :** chaque entrée indique l'acteur ou l'auteur tel qu'il apparaît dans GitHub, l'agent/outillage ayant assisté, le validateur humain et le statut d'approbation. Ne jamais attribuer au propriétaire une modification effectuée par un agent, ni présenter une analyse automatisée comme une revue humaine.

---

## 1. Identité et vision produit

- **Produit :** MUDOO, lecteur musical intelligent, privé et personnalisable.
- **Porteur / propriétaire du projet :** Wensly Ferdinand.
- **Dépôt application :** [wenslyferdinand-Mudoo/Mudoo](https://github.com/wenslyferdinand-Mudoo/Mudoo) (privé).
- **Landing page :** [site Mudoo](https://landing-page-mudoo-media-player-wensly-s-projects.vercel.app/).
- **Dépôt landing page :** [landing-page-Mudoo-media-player](https://github.com/wenslyferdinand-Mudoo/landing-page-Mudoo-media-player).

### Promesse produit et principes

- La lecture locale/hors ligne doit fonctionner sans Internet et sans IA.
- Le moteur audio et les données locales sont des fondations, pas des dépendances secondaires.
- Le modèle Gemma doit rester local/on-device ; ne pas le remplacer arbitrairement par une API cloud.
- Le streaming sécurisé et les recommandations IA sont des fonctions de la vision, mais ne doivent être annoncés comme disponibles qu'après validation réelle.
- Confidentialité, isolation des données utilisateur, stabilité, maintenabilité et expérience fluide priment sur l'ajout de fonctions.
- Les fonctionnalités marketing doivent être séparées en « disponible et vérifié », « partiel », « en développement », « non vérifié » ou « absent ».

### Périmètre de priorité

- **P0 :** sécurité, stabilité, intégrité et persistance des données, builds reproductibles.
- **P1 :** moteur audio, bibliothèque, playlists, favoris, recherche et performances.
- **P2 :** UI/UX, accessibilité, traductions, tests et finition.
- **P3 :** IA locale avancée, recommandations et fonctions nouvelles.

---

## 2. Architecture et technologies documentées

Les éléments ci-dessous sont tirés du README consulté sur `main` le 11 décembre 2026 et des dossiers/audits fournis. La présence déclarée dans la documentation doit être confrontée au code avant toute modification.

| Domaine | Technologie / contrat documenté | Règle |
|---|---|---|
| Application | Flutter / Dart | vérifier les versions et dépendances sur le SHA courant |
| Android natif | Kotlin, Gradle | préserver la compatibilité et les canaux natifs |
| Audio | `UnifiedAudioService`, singleton, `BaseAudioHandler`, MediaSession (README) | ne pas créer un second moteur ; tester lifecycle et interruptions |
| État UI | Riverpod + `ValueListenableBuilder` (README) | respecter les contrats et éviter les mutations en build |
| Persistance locale | SQLite via sqflite, migrations versionnées (README) | SQLite reste la source de vérité logique visée, sauf décision validée |
| IA | Gemma on-device via MediaPipe, `GemmaInferenceService` (README) | local, optionnel, fallback sans modèle ; pas de remplacement cloud |
| Backend | Firebase / Firestore / Firebase Auth dans le périmètre documenté | règles serveur et isolation utilisateur à vérifier |
| Localisation | ht, fr, en, es (README) | vérifier les quatre ARB et le comportement par défaut |
| CI | GitHub Actions | un run vert doit être lié au SHA validé |

### Environnement déclaré dans README

- Flutter `>=3.41.0 <4.0.0`
- Java 17
- Android SDK 34+
- Firebase configuré via le guide du dépôt
- Hooks Git requis : `git config core.hooksPath .githooks`
- Vérification documentée : `flutter analyze --no-fatal-infos`

Ces prérequis sont documentaires ; ils ne prouvent pas que les runners CI sont correctement configurés.

### Architecture audio

Le README désigne `UnifiedAudioService` comme singleton SSOT, basé sur `BaseAudioHandler` et MediaSession. L'audit complet du 6 décembre signalait néanmoins des risques de services audio multiples et de cycle de vie. Il faut donc vérifier le chemin réellement actif, les appelants et les tests avant de conclure à l'unicité effective.

### IA locale Gemma

- Conserver l'inférence sur l'appareil.
- Vérifier Kotlin, Gradle, MediaPipe, compatibilité mémoire, chargement/déchargement, OOM et synchronisation Dart/Kotlin.
- Le mode sans modèle doit rester pleinement fonctionnel.
- Ne pas télécharger/charger un modèle si le rapport de compatibilité indique `NONE`.
- Les états UI doivent refléter l'état réel du modèle, pas une progression simulée.

---

## 3. Données et persistance — contraintes critiques

SQLite est la source de vérité locale visée. **La consolidation n'est pas réputée terminée.** Les documents historiques ont relevé plusieurs stockages et chemins potentiellement concurrents :

- `MudooDatabase` / `mudoo_library.db` ;
- un `DatabaseService` legacy avec `mudoo.db` ;
- `SQLiteHelper` avec un autre chemin/répertoire `mudoo.db` ;
- Hive : boxes `favorites`, `history`, `preferences`, `stats`, `cache` ;
- SharedPreferences, notamment `mudoo_play_stats`, `mudoo_recent_tracks` ;
- caches mémoire et table `settings` pour profil/préférences.

Cet inventaire vient des audits et de l'issue #121 ; il doit être confirmé par lecture du code actuel et des chemins réels. Deux fichiers portant le même nom ne sont pas nécessairement la même base.

### Risques de persistance historiques à revalider

- doubles écritures entre SharedPreferences et SQLite pour historique/favoris ;
- plusieurs abstractions d'accès SQLite ;
- exceptions absorbées et succès UI publié avant confirmation de persistance ;
- `PersistenceEngine.initialize()` et `flush()` susceptibles de masquer un échec ou une initialisation incomplète ;
- migration et divergence de schéma (v2, v6 et bases legacy mentionnées) ;
- cohérence playlists, relations, ordre, statistiques, FTS5, lyrics et artwork.

### Règles non négociables

1. Pas de migration, suppression, renommage ou reset de base sans sauvegarde vérifiée, tests, rollback et approbation explicite.
2. Pas de fallback silencieux qui recrée une base vide en cas d'erreur d'ouverture.
3. Pas de double écriture non coordonnée ni de succès UI avant commit durable.
4. Les erreurs de persistance doivent être observables et testées.
5. Préserver les données historiques, y compris celles qui résident potentiellement dans Hive ou SharedPreferences.
6. L'issue #13 reste un chantier séparé ; son statut actuel est ouvert et le plan maître la marque suspendue.

### Issue #13

[Issue #13 — Supprimer les services DB dupliqués / Database SSOT](https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/13) — relue le 11 décembre 2026 : **ouverte**, labels P0 / phase 1 / refactor, mise à jour GitHub le 23 novembre 2026. Son texte décrit une cible `DatabaseService` unique et SQLite v2/`mudoo.db`. Le dossier de référence et l'issue #121 contiennent aussi une proposition `MudooDatabase`/`mudoo_library.db`. Cette divergence de nom et de cible est un point de décision/architecture à résoudre sur preuves ; ne choisir aucune cible par intuition.

---

## 4. Sécurité et confidentialité

Périmètre d'audit permanent :
- Firebase Auth réel vs mode local/simulé ;
- règles Firestore déployées, ownership et isolation entre deux comptes ;
- privilèges Premium/roles décidés côté serveur ;
- secrets, clés, fichiers suivis, rotation et provenance ;
- HTTPS, timeouts, redirections, validation des entrées et téléchargements ;
- AES-GCM, nonce unique, gestion/rotation de clés, absence de fallback en clair en release ;
- permissions Android et stockage ;
- caches cloud, logout, changement de compte, rétention et suppression ;
- logs sans secrets, tokens, chemins sensibles ou contenu personnel ;
- dépendances, CI et supply chain.

### Règles Firebase

Séquence attendue : inspection read-only des règles et collections → définition owner-only → Firebase Emulator Suite → tests avec deux comptes distincts → tests de non-régression → revue → autorisation distincte avant tout déploiement.

**Interdiction permanente :** ne pas déployer les règles Firebase de production sans autorisation explicite.

### PR #129 — photographie actuelle GitHub au 11 décembre 2026

[PR #129 — Firestore ownership and authorization](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/129)

- ouverte, Draft, non fusionnée ;
- branche `security/mudoo-hardening-audit` ;
- HEAD actuellement observé : `ba7e5ccd319412d83c5547700bfb487b41398c26` ;
- 118 commits, 29 fichiers modifiés ;
- `mergeable: true` au moment de la lecture, ce qui n'est pas une validation.
- CI associée à ce SHA : workflow de tests de règles Firestore en succès ; QA et régression en échec. Le job de diagnostic Android a échoué sur l'environnement avec `./gradlew: No such file or directory` et `flutter: command not found` dans les logs consultés. Cela ne prouve pas que le code applicatif est la cause ; les logs doivent être récupérés à nouveau pour chaque nouveau run.
- Aucun déploiement Firebase ni merge n'est autorisé par cette mémoire.

---

## 5. GitHub — dépôt, gouvernance et état observé

### Dépôt

- Dépôt : [wenslyferdinand-Mudoo/Mudoo](https://github.com/wenslyferdinand-Mudoo/Mudoo)
- Visibilité : privée.
- Branche par défaut : `main`.
- Les PR ouvertes consultées rapportent toutes comme base le SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`. Le SHA doit être relu directement avant chaque intervention.
- Le README consulté sur `main` a le blob SHA `5d41be37aa6de176d44e4e5b47aa8afe0d5281ce`.

### Gouvernance issue #121

[Issue #121 — Plan séquentiel de stabilisation MUDOO](https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/121) est le plan maître existant. Sa règle explicite est **une seule priorité active à la fois pour tout le dépôt**. Le texte désigne #127 comme priorité de stabilisation et #13 comme suspendue. Il interdit merge, approbation, fermeture d'issue, release ou modification de secrets au nom du propriétaire.

**Divergence à résoudre :** au 11 décembre, les PR #126, #127, #129, #148, #149 et #150 sont toutes ouvertes et Draft. Cela ne respecte pas littéralement l'idée d'un seul chantier actif si toutes sont considérées actives. Les PR #148–#150 ont été ouvertes comme corrections CI documentaires/techniques séparées dans l'historique de conversation. Il faut demander au propriétaire de confirmer l'ordre et la priorité effective avant d'élargir les travaux. Ne pas modifier #121 sans autorisation.

### PR ouvertes vérifiées le 11 décembre 2026

| PR | Branche | HEAD observé | État | Portée connue |
|---|---|---|---|---|
| [#126](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/126) | `fix/p0-origin-main-compilation` | `5ecf70bb1c69cc9eba5c9580de5353bce4cf6e4c` | Open, Draft, 7 commits, 7 fichiers, mergeable true | contrats de compilation / restauration origin main |
| [#127](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/127) | `fix/p0-persistence-contracts` | `996056ffe9773a6c6654d2694fec13ea095b8992` | Open, Draft, 64 commits, 30 fichiers, mergeable true | profil et événements sur MudooDatabase |
| [#129](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/129) | `security/mudoo-hardening-audit` | `ba7e5ccd319412d83c5547700bfb487b41398c26` | Open, Draft, 118 commits, 29 fichiers, mergeable true | Firestore, ownership, autorisation, sécurité |
| [#148](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/148) | `fix/ci-workflow-consistency-2026-12-08` | `d9b512d6fa980e8edc43733c1c65823dfe1a814a` | Open, Draft, 3 commits, 2 fichiers, mergeable true | Repository Guard et PR Intelligence |
| [#149](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/149) | `fix/qa-maestro-job-condition-2026-12-08` | `38cdfefdba229df1639965826892048681c3a664` | Open, Draft, 1 commit, 1 fichier, mergeable true | détection du smoke test Maestro dans QA |
| [#150](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/150) | `fix/pr-intelligence-template-yaml-indent-2026-12-08` | `497ec8653e98612d35105a6926d21aabe07c0396` | Open, Draft, 2 commits, 1 fichier, mergeable true | indentation YAML et rendu Markdown PR Intelligence |

Les métadonnées peuvent évoluer immédiatement après cette lecture. Aucun de ces états n'autorise un merge.

### CI : photographie lue le 11 décembre

Les runs associés aux SHA listés ci-dessus, récupérés par événement `pull_request` et `push`, contiennent plusieurs conclusions failure :

- **#126** : Repository Guard en succès sur le run PR consulté ; plusieurs runs push QA et PR Intelligence en échec.
- **#127** : QA Pipeline en échec, Repository Guard en échec ; Flutter Analyze échoue et les tests/build/UI sont indiqués skipped sur le run consulté ; PR Intelligence push en échec.
- **#129** : tests Firestore Rules en succès ; QA et régression en échec. Le job de diagnostic a rencontré un défaut d'environnement (`./gradlew` absent, `flutter` non trouvé). La cause des autres échecs n'est pas déduite sans logs.
- **#148** : Repository Guard PR en échec ; runs push QA et PR Intelligence en échec.
- **#149** : QA Pipeline et Repository Guard PR en échec ; PR Intelligence push en échec.
- **#150** : Repository Guard et PR Intelligence PR en échec ; QA push en échec.

Les logs de jobs #126, #127, #148, #149 et #150 interrogés ont retourné `BlobNotFound` / 404 pour plusieurs jobs. **Cause exacte non vérifiée** pour ces échecs. Il faut récupérer de nouveaux logs ou reproduire localement avant d'attribuer une cause et de corriger. Ne pas contourner une gate, ajouter `continue-on-error`, désactiver des tests ou masquer un échec.

### Workflows documentés dans README

- `.github/workflows/qa_pipeline.yml` : push main/develop, analyse → build → Maestro → distribution.
- `.github/workflows/release.yml` : tag `v*`, build APK → GitHub Release → Firebase Hosting.
- `.github/workflows/repo_guard.yml` : PR + push, bloque artefacts agents, gitlinks, fichiers sensibles.
- `.github/workflows/pr_intelligence.yml` : PR, analyse/classification/commentaire non bloquant.

Les déclencheurs et jobs réels doivent être relus dans les fichiers YAML actuels, pas déduits du README.

### Paramètres GitHub Actions déclarés par le propriétaire

Historique de configuration transmis par l'utilisateur : toutes les actions autorisées ; pinning SHA complet temporairement désactivé ; rétention 90 jours ; workflows de fork désactivés ; write tokens/secrets de fork désactivés ; permissions de workflow Read and write ; création/approbation de PR par Actions décochée ; access `Not accessible`. L'interface avait confirmé l'enregistrement.

**Ces paramètres sont déclaratifs et historiques** : ne pas supposer qu'ils sont toujours identiques sans relecture. Ne jamais changer les settings ou secrets sans autorisation distincte.

### Branches locales et état du poste de développement

Un compte rendu Devin fourni par le propriétaire a indiqué :
- `origin/main` à `844487e` ;
- `main` local en avance de 5 commits et avec des modifications non commitées, notamment `GemmaModelManager.kt` et `audio_player_service.dart` ;
- environ 100 branches distantes suivies localement, inventaire incomplet ;
- aucune fusion massive déclarée par Devin.

Cette information n'a pas été vérifiée directement dans le poste local par cette session. Avant toute opération locale, préserver le worktree, relever `git status`, les commits et sauvegarder les modifications. Ne pas checkout/reset/stash/clean/rebase/cherry-pick sans inspection et autorisation appropriée.

---

## 6. Résultats de l'audit technique complet du 6 décembre 2026

Source : document fourni `MUDOO_Audit_Complet_2026-12-06.md`. Il s'agit d'un instantané daté, pas d'une certification actuelle.

### Verdict de l'audit

**NO-GO pour une déclaration production-ready** au 6 décembre. Les risques structurants identifiés :
1. persistance fragmentée et source de vérité unique non démontrée ;
2. build Android en échec à cette date, avec erreur Kotlin `setTopK` non résolue dans `GemmaInferenceService.kt` ;
3. parcours Firebase Auth non démontré de bout en bout, malgré la présence des composants ;
4. règles Firestore de production non comparées aux règles candidates ;
5. validation terrain insuffisante pour audio, permissions, reprise, Gemma, mémoire et batterie ;
6. signature des artefacts contradictoire : un APK Release historique était signé debug ;
7. services audio concurrents, queue/position après kill, fingerprint, Gemma lifecycle, clés AES-GCM, caches cloud et suppression multi-stores à revalider ;
8. CI pas assez bloquante sur `main` et dossier Play Store incomplet.

### Risques identifiés dans l'audit

| ID | Priorité | Risque | Critère de sortie |
|---|---|---|---|
| R-01 | P0 | Build Android / `setTopK` | Debug et Release réussis sur même SHA |
| R-02 | P0 | Fragmentation SQLite | inventaire, migration non destructive et rollback validés |
| R-03 | P0 | Firebase Auth non intégré au parcours observé | flux actif prouvé si Cloud requis |
| R-04 | P0 | règles Firestore déployées non comparées | export read-only et tests deux utilisateurs |
| R-05 | P0 | signature Release contradictoire | certificat de l'artefact actuel vérifié |
| R-06 | P1 | services audio multiples | moteur canonique et tests lifecycle physiques |
| R-07 | P1 | queue/position après kill | reprise après kill/reboot testée |
| R-08 | P1 | fingerprint non unifié | format compatible et corpus mesuré |
| R-09 | P1 | cycle Gemma incomplet | download/checksum/OOM/compatibilité testés |
| R-10 | P1 | gestion clé AES-GCM | provenance, entropie, stockage vérifiés |
| R-11 | P1 | cache cloud/account | politique et tests offline/logout/switch |
| R-12 | P1 | suppression multi-stores | tests par magasin |
| R-13 | P1 | QA CI insuffisamment bloquante | tests intégrés et gates vérifiées |
| R-14 | P1 | tests physiques absents | matrice appareils exécutée |
| R-15 | P2 | localisation partielle | aucun texte critique non localisé |
| R-16 | P2 | accessibilité non démontrée | audit TalkBack/contraste/tailles |
| R-17 | P2 | dossier Play Store incomplet | privacy/Data Safety/assets/signature validés |
| R-18 | P2 | roadmap désynchronisée | issue #121 réconciliée après décision propriétaire |

### Nuance sur les corrections positives historiques

L'audit du 6 décembre a relevé plusieurs correctifs déjà intégrés dans des PR précédentes (préservation SQLite, durcissement FTS, protection artwork, AcoustID POST, AES-GCM, détection de doublons et suppression utilisateur plus honnête). Cela ne valide pas l'ensemble du produit ni les risques résiduels. Chaque correction doit être rattachée à son PR/SHA et revérifiée avant d'être déclarée active sur `main`.

---

## 7. Issues et chantiers fonctionnels connus

- [#121 — plan maître](https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/121) : gouvernance et séquence release readiness.
- [#13 — SQLite SSOT](https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/13) : ouverte, chantier séparé/suspendu selon le plan maître ; conflit documentaire sur la base cible à réconcilier.
- [#18 — intégration Gemma](https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/18) : ouverte, P1 ; UI de téléchargement, progression EventChannel, compatibilité, pause/reprise, suppression du modèle, OOM et tests appareil à finaliser.

Autres PR historiques de référence listées dans l'audit du 6 décembre : #123 (préservation SQLite), #115 (artwork), #117 (AcoustID POST), #82 (AES-GCM), #85 (détection doublons), #89 (suppression données), #93 (FTS), #120 (SmartPlaylistEngine). Vérifier leurs états/commits avant toute affirmation actuelle.

---

## 8. Appareils, APK et distribution

- Appareil physique de référence prévu : Samsung Galaxy S9+ `SM-G965U`, Android 10/API 29, selon le plan de production.
- Le propriétaire a indiqué en décembre 2026 ne pas disposer d'un APK original distribué aux utilisateurs ; il dispose d'APK générés localement et par GitHub Actions, et d'une application installée sur son S9+. L'APK exact installé n'a pas été identifié par cette information.
- Des empreintes APK 1.0.3/1.0.4 figurent dans le dossier historique du 6 décembre, mais ne doivent pas être réutilisées comme preuve de l'artefact courant.
- Un audit plus ancien a signalé une signature debug sur un artefact Release ; le certificat de l'APK/AAB candidat doit être vérifié avec preuve cryptographique.

**Interdictions :** aucun APK distribué, release publiée, keystore modifié, version publiée ou Firebase App Distribution lancé sans approbation explicite du propriétaire.

---

## 9. Méthode technique obligatoire

Ordre de travail :
**ANALYSER → DIAGNOSTIQUER → PLANIFIER → MODIFIER → TESTER → VÉRIFIER → DOCUMENTER.**

Avant toute modification :
- dépôt, branche, SHA, diff, état local, dépendances, PR concurrentes ;
- identifier les fichiers et effets de bord ;
- définir le risque et le rollback ;
- obtenir l'autorisation nécessaire.

Après toute modification :
- relire le diff exact ;
- exécuter `flutter analyze`, tests ciblés, `flutter test`, builds Android Debug/Release selon le périmètre ;
- vérifier CI sur le même SHA ;
- documenter les résultats réels et les limites ;
- ne pas déclarer une validation physique sans appareil et protocole observés.

### Format obligatoire de chaque rapport

1. CONTEXTE
2. ÉTAT INITIAL
3. DIAGNOSTIC
4. ACTIONS
5. SÉCURITÉ ET RISQUES
6. TESTS ET VALIDATION
7. RÉSULTAT : RÉUSSI / ÉCHEC / PARTIEL / BLOQUÉ / NON VÉRIFIÉ
8. RISQUES RÉSIDUELS
9. ACTIONS SUIVANTES
10. AUTORISATION

### Opérations nécessitant une autorisation explicite distincte

- merge ou approbation de PR ;
- modification directe de `main` ;
- rebase, cherry-pick, force-push ou mise à jour destructive de branche ;
- migration, suppression, reset ou renommage de données ;
- déploiement Firebase/Firestore ou modification de règles de production ;
- modification de secrets, permissions ou settings du dépôt ;
- création de release, publication, distribution ou envoi d'APK ;
- activation runtime d'une migration ou nettoyage de données legacy.

---

## 10. Informations encore inconnues / à confirmer

- SHA exact actuel de `main` à chaque intervention.
- Liste complète des branches distantes et leur relation (pas de cartographie exhaustive validée dans cette session).
- Cause précise des échecs CI pour #126, #127, #148, #149 et #150 lorsque les logs sont indisponibles.
- Statut de la compilation Android actuelle et disparition éventuelle de `setTopK`.
- Flux Firebase Auth réellement actif dans l'application et état des règles déployées.
- Source de vérité réellement utilisée sur les appareils et profils de bases installés.
- État effectif de la signature production et certificat de l'artefact distribué.
- Version exacte installée sur le Samsung S9+.
- Validation réelle des fonctions Gemma, streaming, recommandations, playlists intelligentes, égaliseur et visualiseur.
- Paramètres GitHub Actions actuels ; ceux communiqués sont historiques.

---

## 11. Index et journal

- **Journal append-only :** [MUDOO_AUDIT_LOG.md](MUDOO_AUDIT_LOG.md).
- **Plan maître :** [Issue #121](https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/121).
- **Règle :** chaque audit ou amélioration doit mettre à jour le journal et publier un commentaire de synthèse dans #121. Les constats propres à une PR doivent également être commentés dans cette PR. Les commentaires sont des pointeurs et résumés ; les preuves détaillées restent dans les commits, runs et rapports.

**État initial de cette mémoire :** document créé sur branche documentaire dédiée le 11 décembre 2026. Il ne constitue ni une approbation de code, ni une validation QA, ni une autorisation de merge.


---

## 12. Mise à jour après création de la PR documentaire #151 — 11 décembre 2026

- PR : [#151 — mémoire centrale et journal](https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/151).
- Branche : `docs/mudoo-project-memory-2026-12-11`.
- HEAD : `b2d64f457b79f33a28920afa5eb68a34d8afdd78`.
- Base : `main`, SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`.
- État : ouverte, Draft, non fusionnée ; GitHub indique `mergeable: true` après la première lecture de la PR.
- Fichiers : exactement deux fichiers documentaires ajoutés.
- CI : run [48733572141](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733572141) — Repository Structure Guard : **FAILURE**.
- Job : `Repository Structure Guard`, job ID `149808430195`.
- Les logs du job renvoient 404 `BlobNotFound` ; étapes détaillées absentes de la réponse disponible. **Cause exacte inconnue / NON VÉRIFIÉE.**
- Aucun test Flutter, build Android, test Firebase ou test physique n'a été lancé pour cette PR documentaire.

**Action requise :** récupérer les logs GitHub Actions si disponibles ou reproduire le guard en environnement contrôlé avant toute correction. Ne pas modifier le workflow, la allowlist ou les fichiers documentaires sur la base d'une supposition. La PR reste Draft et ne doit pas être fusionnée avant revue documentaire et résolution/qualification du check.


### Contrôle CI additionnel — SHA `e2b3ac2ac1c7e578e8c2e7dfe5a78d1382d86fb9`

Après l'enregistrement de MUDOO-LOG-0002, GitHub a exécuté de nouveaux workflows sur le HEAD alors courant `e2b3ac2ac1c7e578e8c2e7dfe5a78d1382d86fb9` :
- [Repository Guard PR run 48733672923](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733672923) : FAILURE ; job `Repository Structure Guard` ID `149808770097`.
- [QA push run 48733671354](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733671354) : FAILURE.
- [PR Intelligence push run 48733669719](https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/48733669719) : FAILURE.
- Le log du job Repository Structure Guard retourne encore 404 `BlobNotFound`. Les deux runs push n'exposent aucun job dans la réponse récupérée.
- **Cause exacte des trois échecs : NON VÉRIFIÉE.** Ne pas conclure que les fichiers documentaires sont la cause sans logs ou reproduction.

La mise à jour documentaire qui enregistre ces résultats déclenchera potentiellement de nouveaux workflows. Le statut des checks du nouveau HEAD devra être relu après ce commit ; il n'est pas présumé.

## 11. État vérifié et gouvernance — 19 décembre 2026

**Règle de priorité :** la branche #162 `integration/p0-pr128-pr160-consolidation` est le socle candidat actuellement le mieux validé. Cela ne signifie ni qu'elle est fusionnée ni qu'elle est approuvée.

### Référence de stabilité

- `main` reste inchangé sur `844487ef8e9de981b1d03a7ab37f37fb329ec25a`.
- PR #162 HEAD `f75d8822ab3092de7ec38be8751d938d6ade21c8` : Analyze réussi (9 infos, 0 warning, 0 erreur) ; tests Flutter/Widget/SQLite FFI 195/195 ; build Release CI-only réussi ; Repository Guard réussi. Maestro et Firebase Distribution sont skipped.
- La description de #162 rapporte une installation update sur Galaxy S9+ avec données préservées ; ce rapport n'a pas été reproduit indépendamment dans l'audit du 19 décembre.
- Le fichier `lib/localization/app_localizations.dart` de #162 est identique au blob de #169 (`6949b6f1415833715658829693df23c8ffacfa0d`) : #169 est redondante et ne doit pas être fusionnée séparément.

### État des PR prioritaires

| PR | HEAD / base | État confirmé | Prochaine action |
|---|---|---|---|
| #162 | `f75d8822` → main | CI Flutter/FFI/Release réussie ; non fusionnée ; revue/approbation manquantes. | Revue indépendante, puis décision propriétaire. |
| #164 | `86d80383` → base enregistrée `cddf138` | Analyze, 201 tests et Release réussis sur son HEAD ; la branche #162 a avancé à `f75d8822`, PR `mergeable=false`. | Revoir et réaligner/rebaser, puis relancer CI. |
| #163 | `061f0eda` → base enregistrée `8074bf6` | Analyze/tests Flutter/FFI réussis ; Release échoue R8/Protobuf ; `mergeable=false`. | Réaligner sur #162, résoudre R8/Protobuf sans désactiver minification, relancer CI. |
| #166 | `ecdbda5b` → #162 `f75d8822` | Run `50441655004` merge ref : Analyze 9 infos/0 erreur, 196 tests passés ; build job `155639550514` en cours sur prévalidation Google Services avec JDK21 et debug signing CI-only. | Vérifier Firebase tasks, Release/Debug APK, package/label ; IDs/migration/relations/FFI et S9+ restent ouverts. |
| #167 | `74168b0a` → main | Repository Guard réussi ; 0 fichier modifié ; UI non commencée. | Différer jusqu'à la sortie P0 ; cartographier les tokens avant tout changement. |
| #168 | `ac52d5e3` → main | Repository Guard `50441655015` réussi ; Manual QA `50441655004` : #162 (195 tests) et merge ref #166 (196 tests) réussis ; main/C en cours ; build job `155639550514` en cours. JDK21 épinglé, debug signing CI-only. | Vérifier build APK/Google Services et finir les jobs main/C. |
| #169 | `eb0b1039` → main | Guard réussi ; C échoue (97 problèmes, 71 erreurs, 81 tests passés/54 échoués). Blob identique à #162. | Marquer redondante ; ne pas fusionner séparément ; fermeture seulement après décision propriétaire. |

### Inventaire et règle de mise à jour des checklists

Le registre Notion avait 36 fiches ; les quatre PR ouvertes #166–#169 ont été ajoutées. Pour chaque PR nouvelle ou existante :
1. Avant modification, vérifier état, branches, HEAD/base SHA, diff, dépendances et fonctionnalités déjà prouvées.
2. Après chaque commit, mettre à jour la fiche Notion et le résumé GitHub de la PR : HEAD/base SHA, checks exact-SHA, tests, build, sécurité, données/migrations, recette appareil, revue, risques et prochaine action.
3. Cocher uniquement avec preuve vérifiable attachée au HEAD exact. Tout nouveau commit invalide les preuves antérieures pour le nouveau HEAD.
4. Distinguer PASS, FAIL, PARTIEL, BLOQUÉ, NON VÉRIFIÉ, HISTORIQUE et SKIPPED ; skipped/no jobs/cancelled ne sont pas des succès.
5. Préserver les tests existants qui passent ; ne pas désactiver/assouplir des tests pour obtenir un résultat vert.
6. Si une PR est redondante, documenter la supersession et demander une décision avant fermeture. Ne pas fusionner deux fois le même changement.
7. Conserver les PR actuellement en Draft ; aucun merge, rebase, migration, suppression, release ou distribution sans revue et autorisation adaptées.

### Garde-fous toujours actifs

- Aucun changement sur `main`, aucun merge effectué dans cet audit.
- Aucune migration, suppression, reset ou modification de données utilisateur exécutée.
- Aucun APK distribué ; job diagnostic désactivé.
- Aucune validation physique revendiquée sur le Galaxy S9+ pendant cet audit.
- L'orbe, le lecteur et l'identité visuelle bleu nuit/violet/cyan restent des composants de marque ; aucun polissage UI ne commence avant la stabilisation P0 et l'inventaire des tokens/composants.

---

## MUDOO-LOG-0008 — 2026-12-20 : Rebase #164 sur le refactor singleton + CI verte

**Contexte.** Le head de PR #162 est passé de `cddf138` à `f75d882` (≈25 commits : refactor `MudooDatabase` en singleton privé `instance` + ouverture sérialisée via `_openingDatabase` + injection d'opener testable + tests FFI de concurrence). PR #164 (`fix/p0-162-d1-d2-review-ready`, contenant `2f710a8` + 5 commits de durcissement backup/CI) devenait CONFLICTING.

**Action.** Nouveau worktree `mudoo-pr164`, merge de `f75d882` dans la branche → 1 seul conflit (`mudoo_database_ffi_test.dart` : imports + migration `MudooDatabase()`→`.instance`). Préservation `date_added`/`date_created` vérifiée présente après merge (le refactor l'avait perdue, la branche la ré-apporte). Restauration du bruit env local (pubspec.lock, analysis_options.yaml). Commit `66da12d`, push → PR #164 de nouveau **MERGEABLE**.

**Validation sur `66da12d`.** `flutter analyze` : 0 erreur (11 issues pré-existantes). `flutter test` : **203/203** (dont tests singleton du refactor + tests DAO/rollback FFI). `gradlew :app:testDebugUnitTest` : **BUILD SUCCESSFUL** (1er run crashé sur un DartWorker flake du hook `objective_c`, retry OK). CI : les 2 runs `Mudoo QA Pipeline` SUCCESS (dont Release APK ~13 min). Commentaire de suivi posté sur #164. PR reste draft, non fusionnée.

**État du graphe.** `fix/sqlite-ssot-integration` @ `f75d882` ← #164 @ `66da12d` (= f75d882 + durcissement P0 complet). `fix/p0-162-d1-d2-hardening` @ `2f710a8` conservée comme référence (contenue dans #164). Prochaines améliorations identifiées : #166 (scan dedup safety), #158 (BUG-7), #145 (scanner reconcile), #168 (workflow manuel QA/APK), consolidation CI (#125/#132/#147-150/#159), #129 (Firestore rules), salvage #152, rebase #163 (wiring Gemma + protobuf-javalite). #167 vide.

**Risques résiduels inchangés.** `expectedSha256` vide → tout usage Gemma refusé jusqu'à pinning (fail-closed voulu). Gemma non câblé dans `MainActivity`. `pr_intelligence.yml` échec instantané pré-existant.


---

## MUDOO-LOG-0010 — 2026-12-20 : #164 — test REPLACE, hash MD5 en flux, fallback commun

*(Numérotation : 0008 et 0009 existent aussi dans `MUDOO_AUDIT_LOG.md` pour d'autres entrées ; ne pas les confondre.)*

**Périmètre.** Priorité active retenue : #162 + #164 (propriétaire). #127 non touchée. Aucun merge, `main` inchangée (`844487e`), pas de migration, pas de modification de schéma/Firebase Rules/données, aucun APK distribué.

**Commits sur `fix/p0-162-d1-d2-review-ready` (PR #164, Draft).**
| SHA | Contenu |
|---|---|
| `66da12d` | Merge de `f75d882` (singleton `MudooDatabase.instance`) ; PR de nouveau MERGEABLE |
| `a7cfd54` | Test : `ConflictAlgorithm.replace` de `PlaylistDao.addTrackLink` ne réécrit que la ligne pivot en conflit (nouvel id, `date_added` rafraîchi) ; `playlists` (id, date_created, date_modified) et `tracks` intacts. `replace` n'est utilisé que sur `playlist_tracks` et `settings`, deux tables que rien ne référence. |
| `9d8dc9d` | `TrackDao` : MD5 de `file_hash` en flux |
| `3e9ba91` | `MediaScannerService._computeFileHash` en flux via `lib/core/utils/file_hash.dart` partagé |
| `1de3046` | Fallback commun `path:size:modifiedMs` (le scanner utilisait `DateTime.toString`, dépendant du fuseau) |

Digest MD5 identique à `md5.convert(readAsBytes)` : les `file_hash` existants restent valides. Le fallback ne s'applique qu'aux fichiers illisibles, est lié au chemin (pas de faux doublon) et n'est recalculé que si le mtime change : aucune donnée à migrer.

**CI (GitHub Actions, Mudoo QA Pipeline, par SHA exact).**
| SHA | Analyze | Tests | Release APK CI-only | Runs |
|---|---|---|---|---|
| `66da12d` | success | 203 | success | 50525303316, 50525300097 |
| `a7cfd54` | success | 204 | success | 50642267130, 50642263622 |
| `9d8dc9d` | success | 207 | success | 50644258387, 50644254311 |
| `1de3046` | success | 212 | success | 50646294943, 50646291914 |
`pr_intelligence.yml` échoue en 0 s sur chaque SHA (défaut préexistant). Maestro et Firebase Distribution : skipped.

**Preuves locales (Windows, non CI).** Suite complète 212/212. Mesure mémoire sur fichier de 192 MiB : croissance du pic RSS 0 MiB en flux contre 200 à 214 MiB avec `readAsBytes`. JUnit Android : BUILD SUCCESSFUL sur `66da12d` seulement (non relancé ensuite, aucune modification Kotlin).

**Constats.** `TrackDao`/`PlaylistDao` n'ont aucun appelant dans `lib/` (tests uniquement). Aucun test d'indexation du scanner (API privée). `AudioProcessor.fingerprintFile` et `fingerprint_service` lisent encore le fichier entier : l'OOM d'indexation n'est pas totalement éliminé. Ajouter le même morceau à une autre position crée un second lien (comportement non modifié).

**Mémoire et suivi.** Entrée précédente : LOG-0008 (rebase #164). Commentaire de suivi sur #164 : n° 7890014849. Notion non mis à jour (pas d'accès dans cette session).

**Risques résiduels / suite.** Empreinte audio en lecture complète ; test d'indexation du scanner ; flux interrompu non simulé ; aucune recette sur Galaxy S9+ pour ces commits ; `expectedSha256` Gemma toujours vide (fail-closed voulu). Gate : NO-GO fusion, revue humaine indépendante requise. Gouvernance #121 : contradiction #162+#164 vs #127 toujours non tranchée par le propriétaire.

---

## MUDOO-LOG-0011 — 2026-12-20 : #164 — Option A : neutralisation de `AudioProcessor.fingerprintFile` (`00cd481`)

**Périmètre.** Décision propriétaire explicite : **Option A uniquement** (neutraliser le coût mémoire/disque inutile sans activer Option B ni supprimer le module). Aucun merge, `main` inchangée (`844487e`), #127 inchangée, aucune migration, schéma SQLite / `file_hash` / `is_identified` / `FingerprintEngine` / `AudioFingerprintService` / `DuplicateDetectionService` / lecteur audio / Gemma / Firebase Rules intacts, aucun APK distribué.

**Diagnostic.** `AudioProcessor.fingerprintFile` échouait systématiquement en production : `audio_decoder` passe par un `MethodChannel` invoqué depuis un isolate `compute()` sans `BackgroundIsolateBinaryMessenger.ensureInitialized`, ce qui lève `StateError` après `File.readAsBytes()`. Le `catch` avalait l'erreur et retournait `null`, après avoir chargé l'intégralité du fichier audio en mémoire pour rien.

**Commit isolé et réversible sur `fix/p0-162-d1-d2-review-ready` (PR #164, Draft).**
- `00cd481` (`perf(fingerprint): stop reading whole audio files for a fingerprint that never worked`) :
  - `lib/features/fingerprint/services/audio_processor.dart` : retour immédiat `null` derrière un drapeau privé `const` (sans `compute`, sans lecture disque, sans `audio_decoder`).
  - `test/features/fingerprint/audio_processor_disabled_test.dart` (3 tests : retour `null` sans accès fichier ni canal `audio_decoder`, `fingerprintBatch` vide, mesure RSS sur fichier 192 MiB).
  - `test/core/services/media_scanner_fingerprint_disabled_test.dart` (1 test d'intégration : indexation scanner sur le vrai schéma SQLite, conservation du `file_hash` MD5 et de la détection de doublons, `fingerprint` NULL / `is_identified` = 0).

**CI (GitHub Actions, Mudoo QA Pipeline, SHA exact `00cd481a5f418f1a69e7fea1874d754699eee176`).**
- Run `50659883630` (`pull_request`) : **success** — Analyze OK, Tests Flutter/FFI **216/216** (+4 vs `1de3046`), Detect Maestro OK, Release APK CI-only OK (Maestro & Firebase App Distribution : skipped).
- Run `50659877235` (`push`) : **success** — mêmes jobs ; logs CI confirment l'exécution de `audio_processor_disabled_test.dart` avec `peak RSS growth during fingerprintFile: 0 MiB` (192 MiB).
- Run `50659876084` (`pr_intelligence.yml`) : **failure** en 0 s (défaut préexistant).

**Preuves locales (Windows, distinctes de la CI).**
- `flutter analyze` : 11 issues préexistantes, 0 nouvelle, 0 erreur.
- Suite complète `flutter test` : **216/216**.
- Mesure RSS avant/après sur fichier 192 MiB : ~603 MiB avant (échec intentionnel du test) → **0 MiB** après.
- **Build Android Debug local (`assembleDebug`) : ÉCHEC environnement** — `:app:mergeDebugNativeLibs` arrêté par manque d'espace disque (`There is not enough space on the disk`, `C:` à 892 Mo libres / 238 Go). Non validé localement.
- **Galaxy S9+ Android 10 :** non testé (appareil non connecté).

**Suivi et risques résiduels.** Commentaire de suivi posté sur PR #164 (n° 7892117569). Notion non mis à jour (pas d'accès dans cette session). Risques résiduels : build Debug local bloqué par l'espace disque `C:`, aucune validation physique S9+, `fingerprint_service.dart` non touché dans ce lot, Option B non commencée (requiert décision produit distincte + stratégie anti-collision + validation S9+). Rollback : `git revert 00cd481`. Gate : NO-GO fusion.

## MUDOO-LOG-0012 — 2026-12-20 : `fix/sqlite-ssot-audit` — Debug live Galaxy S9+ : 9 bugs runtime corrigés (`2f3a03d`)

**Périmètre.** Debug en direct sur Samsung Galaxy S9+ (`SM_G965U`, Android 10, série `4845304e564f3098`) via `flutter run`. Bugs observés dans logcat réel + captures d'écran fournies par le propriétaire, corrigés et redéployés sur l'appareil. Aucune modification de `main`, aucun merge, aucune migration, Firebase Rules intactes, aucun APK distribué.

**Environnement.** `gradle-wrapper.properties` restauré de `9.7.1` (modif locale) vers `8.11.1` ; ~6 Go libérés sur `C:` (cache Gradle 9.7.1 incomplet + dossiers `build/` des worktrees) après saturation disque ayant bloqué le premier `flutter run`.

**Commit `2f3a03d` poussé sur `fix/sqlite-ssot-audit`** (`fix(ui): correct runtime bugs found during live S9+ debugging`, 8 fichiers Dart + `pubspec.yaml`) :
1. **Mini-lecteur flottant** masquant les cartes — `Positioned(bottom:64)` dans `main_screen.dart` remplacé par `Column{Expanded(IndexedStack), MiniPlayer}` (docké au-dessus de la bottom nav, confirmé visuellement).
2. **Assertion `ListTile background color or ink splashes may be invisible`** (répétée ×15+ en navigation) — `Material(type: transparency, clipBehavior: antiAlias)` ajouté autour des `ListTile` décorés dans `library_screen.dart` (×2). 0 occurrence après redéploiement.
3. **`0.0h Koute`** avec 2061 titres — durée lue uniquement via trame ID3 `TLEN` (rare) + faux fallback `TBPM` (tempo ≠ bitrate). Nouvelle estimation **pure Dart, sûre en isolate** dans `metadata_service.dart` : frame MPEG pour MP3, box `mvhd` pour MP4/M4A/3GP, RIFF pour WAV. Résultat confirmé : **`194.9h`** affiché.
4. **Barre de recherche inerte** — `TextEditingController` + `_buildSearchResults` (filtre titre/artiste/album/genre, 30 max, tap → lecture). Testée par le propriétaire : fonctionnelle.
5. **Bouton `Smart ...` tronqué et inerte** — padding réduit + vrai Smart Mix (top 15 écoutes + 35 découverte, shuffle → `AudioLibraryManager.playTrack`). Testé : fonctionnel.
6. **Textes français en dur en mode créole** — `l10n.searchHint/all/recommended/topPlayed/quickPlaylists/noResults` (confirmés : `Chèche tit, atis, albòm…`, `Tout`, `Lis lekti rapid`).
7. **Doublons ×2-3 dans la bibliothèque** — `/sdcard/Music` et `/storage/emulated/0/Music` scannés comme deux dossiers distincts (symlink) : `_existingDirs` résout désormais `resolveSymbolicLinksSync()` et déduplique par chemin canonique dans `music_scanner_service.dart`. **Effet visible au prochain rescan** (les 2061 entrées en cache ne sont pas purgées rétroactivement — pas de stockage persistant des pistes sur cette branche, cache mémoire seul).
8. **Overflows RenderFlex** — preview widgets `BOTTOM OVERFLOWED BY 128/117 px` (`Transform.scale` ne change pas le layout → `FittedBox(scaleDown)` + `clipBehavior` dans `widget_settings_screen.dart`) ; bottom sheet `_showPickerDialog` `BOTTOM OVERFLOWED BY 36 px` (`isScrollControlled: true` + `ConstrainedBox(0.8 h)` + `SingleChildScrollView` + `SafeArea` dans `settings_screen.dart`) ; titre du dialog rescan `RIGHT OVERFLOWED BY 4.8 px` (`Expanded` autour du `Text`).
9. **14 erreurs d'assets au build** — sous-dossiers inexistants retirés de `pubspec.yaml`.

**Validation.** `flutter analyze` : **0 issue** sur les 8 fichiers modifiés (3 passes distinctes). App rebuildée/installée/lancée : PID `24942` puis `13485` — **0 `EXCEPTION CAUGHT`, 0 `OVERFLOWED`, 0 `ListTile` assertion, 0 FATAL** en logcat. Audio MP3 actif (`OMX.SEC.mp3.dec`, ExoPlayer 1.4.1). Recherche et Smart Mix confirmés fonctionnels par le propriétaire.

**CI / PR consultés.** PR #168 (workflow manuel `qa_pipeline`) : job `Validate main` **FAILURE préexistante sur `main`** — ~60 erreurs `undefined_getter` dans du code mort (`data_event_bridge.dart`, `app_event_service.dart`, `dashboard_provider.dart`, `quick_playlists_provider.dart`, `cover_prefetch_service.dart` référencent `EventTypes.*`, `PlayHistoryService.changes`, `UnifiedAudioService.upcomingQueue` inexistants). Non lié à ce lot ; `main` non modifiée.

**Risques résiduels.** `Skipped 62/143 frames` au démarrage (jank main-thread à l'init, non localisé) ; durées MP3 estimées par bitrate CBR (écart possible sur VBR) ; dédup doublons effective uniquement après un rescan ; `BluetoothAudioService` en mode stub ; Notion non mis à jour (pas d'accès). Rollback : `git revert 2f3a03d`.

## MUDOO-LOG-0013 — 2026-12-21 : `fix/sqlite-ssot-audit` — Now Playing, Widgets, Settings ListTile, fuite listener & audit PRs (`a775ab5`)

**Périmètre.** Suite du debug en direct sur Samsung Galaxy S9+ (`SM_G965U`, Android 10, série `4845304e564f3098`) et audit des PR GitHub ouvertes (#153, #170, #171). Aucune modification de `main`, aucun merge, aucune migration, aucun APK distribué.

**Commit local `a775ab5` sur `fix/sqlite-ssot-audit`** (`fix(ui): polish Now Playing, widget previews, Settings ListTile, and title cleanup`, 12 fichiers Dart) :
1. **Now Playing (`futurist_now_playing_screen.dart`)** — suppression du bouton flottant ⋮ dupliqué (`_buildSmartMenuButton`), consolidation des 2 menus dans le header (⋮ = menu contextuel, accessibilité = Reduce Motion), contrainte `Expanded` sur le titre, facteur de hauteur du visualizer `0.42 → 0.34`, et `Material(type: transparency)` sur les 3 `ListTile`/`SwitchListTile` des sheets/file d'attente (élimine les 4 assertions `ListTile background/ink` observées sur PID `27448`).
2. **Aperçus Widgets (`quick_actions_widget.dart`, `music_player_widget.dart`)** — correction `RIGHT OVERFLOWED BY 112/171 PIXELS` dans la barre de recherche (`Expanded`) et les cartes « Récemment écoutés » (`ConstrainedBox(maxWidth: 150)`), et passage à `displayTitle`/`displayArtist`/`displayAlbum`.
3. **Paramètres (`settings_screen.dart`)** — `Material(type: transparency, clipBehavior: antiAlias)` dans `_futuristicSection` pour éliminer l'assertion `ListTile background/ink` sur toutes les tuiles de réglages.
4. **Fuite mémoire (`mini_player_widget.dart`)** — remplacement du listener anonyme sur `UnifiedAudioService.instance.isPlaying` par `_onPlayingChanged` avec `removeListener` dans `dispose()`, plus `displayTitle`/`displayArtist`.
5. **Nettoyage des noms de fichiers à underscores** — heuristique `AudioTrack.cleanDisplayTitle` (≥2 `_` → espaces) appliquée dans `audio_track.dart`, `track_entity.dart`, `metadata_service.dart`, `main_screen.dart`, `unified_audio_service.dart` (`toSong()`), `language_library_screen.dart` (+ `Flexible`/`ellipsis` sur artiste), et `profile_screen.dart` (`maxLines: 1`/`ellipsis` sur Top 5).

**Validation.** `flutter analyze` sur les 12 fichiers modifiés : **0 issue**. `flutter test test/core/database/` : **6/6 passés**. Redéploiement S9+ via `flutter run --android-skip-build-dependency-validation` : **PID `29249`**, **0 `EXCEPTION CAUGHT`, 0 `OVERFLOWED`, 0 `ListTile` assertion, 0 FATAL** en logcat.

**Audit PR GitHub.**
- **PR #153 (`fix/sqlite-ssot-audit`)** : `Repository Guard` et `SQLite data preservation regression` verts ; `Mudoo PR Validation` échoue (`87 passed, 54 failed`) sur des tests widget/i18n/crypto préexistants, et `flutter analyze lib/` complet remonte 112 issues dans des fichiers orphelins non importés par `main.dart`.
- **PR #170 & #171 (`android-web-parity`)** : Analyze + Tests verts ; `Build Release APK` échoue à `:app:minifyReleaseWithR8` sur 5 annotations `com.google.protobuf.*` manquantes référencées par MediaPipe `LlmOptionsProto`.

**Risques résiduels.** Commits `a775ab5` et `MUDOO-LOG-0013` locaux (non poussés sans confirmation explicite) ; `Skipped 95/171 frames` au démarrage S9+ ; blocages CI PR #153 et R8 PR #170/#171 à traiter au lot suivant. Rollback : `git revert a775ab5`.

## MUDOO-LOG-0014 — 2026-12-21 : Remise au vert complète CI PR #153, déblocage R8 Release APK PR #170/#171 & validation lancement S9+

**Périmètre.** Résolution complète des échecs CI sur PR #153 (`fix/sqlite-ssot-audit`), déblocage du build Release APK R8 sur PR #170 (`integration/mudoo-android-web-parity`) et PR #171 (`feature/android-web-parity`), et validation en direct du lancement sur Samsung Galaxy S9+ (`SM_G965U`, Android 10, `4845304e564f3098`). Aucun merge effectué, `main` intacte, aucun APK distribué.

**Commits poussés :**
1. **`fix/sqlite-ssot-audit` (PR #153) — `a227d3d`** (`fix(ci,runtime): fix language detection threshold, ProfileScreen timer leak, and all 54 failing tests`) :
   - Seuil `LanguageCorrectionService._minimumAcceptedConfidence` ramené de `0.8` à `0.65` (L3 `0.80`, L4 `0.72`) : corrige la détection de langue silencieusement rejetée vers `unknown`.
   - Fuite de `Timer` corrigée dans `ProfileScreen` (`Future.delayed` remplacé par `Timer` annulé dans `dispose()`).
   - `LanguageDetectionWorker` résilient sans implémentation native WorkManager (`try/catch`), et `UnifiedAudioService.initialize()` avant `AudioService.init()` dans `main.dart`.
   - Suite complète `flutter test` : **87/54 → 182/182 passés (0 échec)**.
2. **`fix/sqlite-ssot-audit` (PR #153) — `171617b`** (`fix(analyze,ci): restore missing compatibility APIs, l10n keys, and icon tree-shaking map`) :
   - Restauration des 12 constantes `EventTypes`, `UnifiedAudioService.upcomingQueue`, `rootNavigatorKey`, `MudooDatabase.setFavorite`/`deleteSetting`/`instance` + façade `MudooPersistenceStore`, `PlayHistoryService.changes`/`recordPlayById`, et des 11 clés i18n manquantes (EN/FR/HT/ES).
   - Remplacement de `IconData(iconCodePoint)` dynamique par une table `const` dans `Achievement` (`user_model.dart`) pour le tree-shaking Release.
   - Dépendances `record: ^6.2.1` et `home_widget: ^0.9.4` alignées avec PR #164 ; `flutter analyze --no-fatal-infos` : **117 issues (86 erreurs) → 0 erreur, 0 warning**.
3. **`integration/mudoo-android-web-parity` (PR #170) — `e1d55ff`** & **`feature/android-web-parity` (PR #171) — `9c75885`** (`fix(android,r8): add dontwarn rules for MediaPipe internal Protobuf annotations`) :
   - Ajout des 5 règles `-dontwarn` pour les annotations Protobuf compile-time (`Internal$ProtoMethodMayReturnNull`, `Internal$ProtoNonnullApi`, `ProtoField`, `ProtoPresenceBits`, `ProtoPresenceCheckedField`) référencées par `com.google.mediapipe:tasks-genai:0.10.27` dans `android/app/proguard-rules.pro`.

**Validation CI GitHub (autoritative) :**
- **PR #153 (`171617b`)** : `Repository Structure Guard` ✅ (`4s`), `sqlite-open-failure` ✅ (`58s`), `Flutter tests, analysis and Android debug build` ✅ (`9m6s` — 182/182 tests + analyze + debug APK).
- **PR #170 (`e1d55ff`)** : `Detect Maestro UI Tests` ✅ (`4s`), `Flutter Analyze` ✅ (`1m14s`), `Flutter Unit, Widget & SQLite FFI Tests` ✅ (`1m5s`), **`Build Release APK` ✅ (`12m10s`)**.
- **PR #171 (`9c75885`)** : `Detect Maestro UI Tests` ✅ (`3s`), `Flutter Analyze` ✅ (`1m1s`), `Flutter Unit, Widget & SQLite FFI Tests` ✅ (`1m11s`), **`Build Release APK` ✅ (`14m41s`, après rerun suite à HTTP 429 transitoire Maven Central)**.

**Validation lancement S9+ (`171617b`) :**
- Déployé et lancé via `flutter run -d 4845304e564f3098 --android-skip-build-dependency-validation` → **PID `1272`**.
- 11/11 services initialisés avec succès (Haptique, Notifications, Historique, Hive, SQLite, Permissions, Bibliothèque, Égaliseur, Bluetooth stub, Service Audio, WorkManager).
- Lecture audio active (`ExoPlayer 1.4.1`, `OMX.SEC.mp3.dec`, 2 pistes enchaînées foreground + background) et tâche `WorkManager BackgroundWorker` exécutée avec résultat `SUCCESS`.
- Logcat PID `1272` : **0 `EXCEPTION CAUGHT`, 0 `OVERFLOWED`, 0 assertion `ListTile`, 0 FATAL**.

**Checklist globale de suivi :**
- [x] Mini-lecteur docké, recherche fonctionnelle, Smart Mix actif, durée MP3/M4A/WAV (`194.9h`), i18n créole
- [x] Déduplication scanner (`/sdcard` ↔ `/storage/emulated/0`)
- [x] Overflows RenderFlex corrigés (Widget preview, Arrêt automatique, Dialog rescan, QuickActions)
- [x] Now Playing corrigé (⋮ unique, header propre, visualizer `0.34`, sheets `Material(transparency)`, `displayTitle`)
- [x] Fuites mémoire/Timer corrigées (`MiniPlayerWidget`, `ProfileScreen`) et détection de langue corrigée (`0.65`)
- [x] PR #153 100 % verte (tests 182/182 + analyze + debug APK + SQLite regression)
- [x] PR #170 & PR #171 100 % vertes (Release APK R8 MediaPipe/Protobuf résolu)
- [x] Lancement S9+ analysé et sain (PID `1272`, 0 crash/exception)
- [ ] Profilage du jank démarrage S9+ (`Skipped 97/172 frames` à l'init main-thread)
- [ ] Mise à niveau du wrapper Gradle local (`8.11.1` → `>= 8.14.0`) pour supprimer `--android-skip-build-dependency-validation`
- [ ] Nettoyage des fichiers temporaires non trackés locaux (`nul`, `s9_np3.png`, `MUDOO_MASTER_PLAN.md`, `problems-report.html`)
- [ ] Audit/nettoyage du code mort sur `main` (erreurs préexistantes vues dans PR #168 `Validate main`) et workflow `.github/workflows/pr_intelligence.yml` en échec sur PR #170/#171
- [ ] Décision de merge des PR vertes (#153, #164, #170, #171) par le propriétaire

**Rollback.** `git revert 171617b a227d3d` sur `fix/sqlite-ssot-audit` ; `git revert e1d55ff` sur PR #170 ; `git revert 9c75885` sur PR #171.

## MUDOO-LOG-0015 — 2026-12-21 : `fix/sqlite-ssot-audit` — Nettoyage premium minimal aligné Mudoo-Web, wordmark header & déplacement Égaliseur (`8db40f1`)

**Périmètre.** Refonte visuelle « clean & premium » de l'Accueil alignée sur le dépôt de référence `Mudoo-Web` (`src/screens/HomeScreen.tsx` : pilules point+label sans icônes, stats chiffre+label, en-têtes de section texte seul), remplacement du titre texte par le wordmark logo, consolidation des raccourcis Now Playing, et suppression des émojis visibles dans l'UI. Validation en direct sur Samsung Galaxy S9+ (`SM_G965U`, Android 10, `4845304e564f3098`). Aucun merge effectué, `main` intacte, aucun APK distribué.

**Commit local `8db40f1` sur `fix/sqlite-ssot-audit`** (`feat(home): premium-minimal UI cleanup aligned with Mudoo-Web reference`, 11 fichiers, +76/-197) :
1. **Header Accueil (`home_screen.dart`)** — texte `Mudoo` remplacé par `Image.asset('assets/images/mudoo_wordmark.png', height: 28)` teinté via `BlendMode.srcIn` : **blanc en thème sombre, noir en thème clair** (`Theme.of(context).brightness`, `semanticLabel: 'Mudoo'`). Nouvel asset `assets/images/mudoo_wordmark.png` (888×235, canal alpha natif propre ; `assets/images/` déjà déclaré dans `pubspec.yaml`).
2. **Sélecteur d'humeur** — cartes icône+dégradé remplacées par des **pilules point coloré + label** (fond surface plat, bordure outline ; sélection = bordure teintée + fond `color@0.12`), palette Mudoo-Web : Energy `#FF4757`, Focus `#00D1FF`, Chill `#00C897`, Sport `#FFB800` (5 → 4 entrées, `Soirée` retirée).
3. **Stats & actions** — icônes retirées des 3 `_StatCard` (valeur+label seuls) ; icône `smart_toy` retirée du bouton Smart Mix (`_QuickActionBtn.icon` désormais optionnel) ; icône micro décorative retirée de la barre de recherche.
4. **En-têtes de section** — paramètre `icon` et container icône supprimés de `_buildSectionHeader` (titre + « Voir tout » seuls) ; 5 appels mis à jour.
5. **Now Playing (`futurist_now_playing_screen.dart`)** — bouton Reduce Motion indépendant supprimé du header (déjà présent dans le menu ⋮, méthode `_showAccessibilityOptions` orpheline retirée) ; **Égaliseur Principal déplacé de l'Accueil vers le header Now Playing** (`Icons.equalizer_rounded` → `EqualizerScreen()`, à gauche du ⋮, haptique conservée) ; import `equalizer_screen.dart` retiré de `home_screen.dart`.
6. **Émojis UI supprimés** — `♥` chip favoris vide → `'Aucun favori pour le moment'` (`home_screen.dart`) ; `🔥` stat série → `'12'` (`profile_screen.dart`) ; `✏️` hint paramètres → `'icône de modification'` (`settings_screen.dart`) ; `♡` sous-titre favoris vide → `'le cœur'` (`empty_state_widget.dart`).
7. **Registrants de plugins régénérés** (linux/macos/windows) suite aux deps `record`/`home_widget` ajoutées en `171617b`.

**Validation.**
- `flutter analyze` sur les 4 fichiers UI modifiés : **0 issue**. `flutter test test/widget_test.dart` : **66/66 passés**.
- Redéploiement S9+ (`flutter run -d 4845304e564f3098`) → **PID `9533`**, 11/11 services OK ; logcat : **0 `EXCEPTION CAUGHT`, 0 `OVERFLOWED`, 0 assertion `ListTile`, 0 FATAL**.
- Capture écran thème sombre validée : wordmark blanc net, pilules humeur point+label, stats sans icônes, headers texte seul — conforme Mudoo-Web.

**Incident local noté.** `android/gradle/wrapper/gradle-wrapper.properties` avait été modifié hors commit (`8.11.1` → `9.7.1`, probable bump automatique IDE) : **restauré à `8.11.1`** via `git checkout` pour rester aligné avec la CI — non commité.

**Checklist globale de suivi :**
- [x] Mini-lecteur docké, recherche fonctionnelle, Smart Mix actif, durée MP3/M4A/WAV (`194.9h`), i18n créole
- [x] Déduplication scanner (`/sdcard` ↔ `/storage/emulated/0`) — confirmée visuellement : **1456 morceaux** (vs 2061 avant rescan)
- [x] Overflows RenderFlex corrigés (Widget preview, Arrêt automatique, Dialog rescan, QuickActions)
- [x] Now Playing corrigé (⋮ unique, Reduce Motion via ⋮, **Égaliseur Principal dans le header NP**, visualizer `0.34`, sheets `Material(transparency)`, `displayTitle`)
- [x] Fuites mémoire/Timer corrigées (`MiniPlayerWidget`, `ProfileScreen`) et détection de langue corrigée (`0.65`)
- [x] PR #153 100 % verte (tests 182/182 + analyze + debug APK + SQLite regression)
- [x] PR #170 & PR #171 100 % vertes (Release APK R8 MediaPipe/Protobuf résolu)
- [x] **Accueil premium minimal aligné Mudoo-Web** (wordmark teinté thème, pilules humeur, stats/headers sans icônes, 0 émoji UI)
- [x] Lancement S9+ analysé et sain (PID `9533`, 0 crash/exception)
- [ ] Push de `8db40f1` + re-validation CI PR #153 (en attente décision propriétaire)
- [ ] Profilage du jank démarrage S9+ (`Skipped 94/170 frames` à l'init main-thread)
- [ ] Mise à niveau du wrapper Gradle (`8.11.1` → `>= 8.14.0`) pour supprimer `--android-skip-build-dependency-validation`
- [ ] Nettoyage des fichiers temporaires non trackés locaux (`nul`, `s9_*.png`, `MUDOO_MASTER_PLAN.md`, `problems-report.html`)
- [ ] Audit/nettoyage du code mort sur `main` (erreurs préexistantes vues dans PR #168 `Validate main`) et workflow `.github/workflows/pr_intelligence.yml` en échec sur PR #170/#171
- [ ] Décision de merge des PR vertes (#153, #164, #170, #171) par le propriétaire

**Rollback.** `git revert 8db40f1` sur `fix/sqlite-ssot-audit`.

## MUDOO-LOG-0016 — 2026-12-21 : `fix/sqlite-ssot-audit` — Barre utilitaire Now Playing alignée Mudoo-Web, suppression des toggles placebo & « Add to Playlist » réel (`9b31fb8`)

**Périmètre.** Alignement du Now Playing sur la référence `Mudoo-Web` (`src/screens/NowPlayingScreen.tsx` : barre utilitaire = ♥ favori, paroles, ajout-playlist, minuteur, file d'attente, partage) et `MiniPlayer.tsx` (`artiste · position/durée`). Suppression des contrôles placebo (fonctionnalité inexistante derrière le toggle) et branchement des actions mortes. Validation sur S9+ (`SM_G965U`, Android 10, `4845304e564f3098`). Aucun merge, `main` intacte, aucun APK distribué.

**Audit des PR GitHub** : PR #153 (`171617b`), PR #170 (`e1d55ff`) et PR #171 (`9c75885`) toutes **100 % vertes** (checks confirmés via `gh pr checks`).

**Commit local `9b31fb8` sur `fix/sqlite-ssot-audit`** (`fix(now-playing): replace placebo feature row with real utility actions`, 3 fichiers, +213/-111) :
1. **`futurist_now_playing_screen.dart`** :
   - `_buildSmartFeaturesRow` + `_buildSmartFeatureButton` supprimés : les toggles **Hi-Res/HQ, Spatial et Cast étaient placebo** (setState d'un booléen + toast, zéro effet audio réel) et Cast était un bouton mort — supprimés avec les champs `_hqEnabled`/`_spatialAudioEnabled`.
   - Barre d'actions du track-info alignée sur la barre utilitaire Mudoo-Web : **♥ favori · paroles · modes d'écoute · minuteur (`_showSleepTimerPicker`, actif quand `_sleepTimer != off`) · file d'attente (`_updateQueueFromPlaylist` + `_showQueue`)** — le bouton **Share mort** (`// Share functionality` vide) est remplacé par minuteur + file.
   - Menu ⋮ « Add to Playlist » (auparavant `onTap` vide) branché sur **`_showAddToPlaylistPicker`** : bottom sheet listant les playlists via `playlistProvider` (Riverpod) + option « Nouvelle playlist » (`PlaylistService().create` puis `addTrack`), avec `_resolveAudioTrack` (lookup `AudioLibraryManager().library` par id, fallback reconstruction `AudioTrack`).
2. **`main_screen.dart` & `mini_player_widget.dart`** : sous-titre du mini-lecteur = `artiste · position / durée` (`_fmtMs`), comme `MiniPlayerTimeText` de Mudoo-Web (fallback artiste seul si durée nulle).

**Validation.**
- `flutter analyze` sur les 3 fichiers : **0 issue**. `flutter test test/widget_test.dart` : **66/66 passés**.
- Redéploiement complet S9+ (`assembleDebug` ~869 s, build Gradle complet après kill de session) → **PID `21222`**, 11/11 services OK ; logcat : **0 `EXCEPTION`, 0 `OVERFLOW`, 0 `ListTile`, 0 FATAL**.
- Capture Now Playing validée : barre utilitaire 5 actions réelles (♥, paroles, modes, minuteur, file), plus de ligne placebo HQ/Spatial/Cast, header = chevron + badge mood + égaliseur + ⋮.

**Checklist globale de suivi :**
- [x] Mini-lecteur docké + hairline progression + **`artiste · pos/dur`**, recherche, Smart Mix, durées (`194.9h`), i18n créole
- [x] Déduplication scanner — confirmée : **1456 morceaux**
- [x] Overflows RenderFlex corrigés
- [x] Now Playing : ⋮ unique, Reduce Motion via ⋮, **Égaliseur dans header**, visualizer `0.34`, sheets `Material(transparency)`, `displayTitle`
- [x] **Barre utilitaire Now Playing = actions 100 % réelles** (♥, paroles, modes, minuteur, file) ; **« Add to Playlist » fonctionnel** (SQLite `playlistProvider`)
- [x] **Placebo UI éliminé** (HQ/Spatial/Cast/Share morts retirés)
- [x] Fuites mémoire/Timer corrigées, détection langue `0.65`
- [x] PR #153, #170, #171 : CI 100 % verte
- [x] Accueil premium minimal aligné Mudoo-Web (wordmark, pilules, 0 émoji UI)
- [x] Lancement S9+ analysé et sain (PID `21222`, 0 crash/exception)
- [ ] Push de `8db40f1` + `9b31fb8` + re-validation CI PR #153 (en attente décision propriétaire)
- [ ] Profilage du jank démarrage S9+ (`Skipped 143 frames` à l'init)
- [ ] Wrapper Gradle `8.11.1` → `>= 8.14.0` (supprimer `--android-skip-build-dependency-validation`)
- [ ] Nettoyage fichiers temporaires non trackés (`nul`, `s9_*.png`, `MUDOO_MASTER_PLAN.md`, `problems-report.html`, `.tmp_webref/`)
- [ ] Code mort `main` (PR #168) + workflow `pr_intelligence.yml` en échec
- [ ] Décision de merge des PR vertes (#153, #164, #170, #171)

**Rollback.** `git revert 9b31fb8` sur `fix/sqlite-ssot-audit`.


## MUDOO-LOG-0017 — 2026-12-21 : `fix/sqlite-ssot-audit` — Refonte plate premium de la Bibliothèque + déduplication multi-alias Android (`e9e67d3`)

**Périmètre.** Refonte complète de `library_screen.dart` alignée sur la référence `Mudoo-Web` (`LibraryScreen.tsx`, `LibraryCategoryBar.tsx`, `TrackRow.tsx`) et la direction de la PR #167 (`feat/ui-flat-polish` : zéro dégradé décoratif, tuiles initiales couleur unie, titres nettoyés). Correction en profondeur des doublons de la bibliothèque. Validation sur S9+ (`SM_G965U`, Android 10). Aucun merge, `main` intacte.

**Commit local `e9e67d3` sur `fix/sqlite-ssot-audit`** (5 fichiers, +685/-402) :
1. **`library_screen.dart`** — refonte plate :
   - Header plat (titre + compteur + boutons sort/rescan), plus de glassmorphism ni glow ; classe `_FuturisticIconBtn` supprimée.
   - Barre de catégories = **tabs texte avec indicateur bottom-border** (style `LibraryCategoryBar` web), icônes supprimées.
   - `_LibraryTrackTile` plat : artwork, `displayTitle` nettoyé, sous-titre artiste, durée, ♥ favori, **menu ⋮ réel** (Lire / Ajouter à la file via `UnifiedAudioService.addToQueue` / Ajouter à une playlist — sheet `playlistProvider` + création / Modifier les infos via `EditTrackScreen`).
   - Cartes groupe (genre/artiste/album/langue/style) : **tuiles initiales 1-2 lettres couleur unie** (`_initials`), surfaces plates + outline, dégradés et glow supprimés ; scan banner aplati.
2. **`library_provider.dart`** — **`dedupeLibraryTracks`** : canonicalisation des chemins couvrant **tous les alias Android du stockage interne** (`/sdcard`, `/mnt/sdcard`, `/storage/self/primary` → `/storage/emulated/0`) — cause racine des doublons ×2/x3 confirmée sur le S9+ (`/sdcard` → `/storage/self/primary` symlink, `/storage/emulated/0` bind mount, résolution symlink non unifiée).
3. **`music_scanner_service.dart`** — `_existingDirs` normalise `/storage/self/primary` → `/storage/emulated/0` : les racines symlinkées ne sont plus scannées en double (**division par ~2 du travail de scan** — le CPU tournait à 90 % pendant 8+ min à cause du double scan).
4. **`audio_track.dart`** — `cleanDisplayTitle` remplace **toujours** les underscores (plus seulement ≥ 2) et `_computeDisplayTitle` retire les préfixes de numéro de piste des noms de fichiers (`01 - `, `01.`, `01_`).
5. **Tests** — 4 nouveaux tests unitaires `dedupeLibraryTracks` (alias multiples, fichiers distincts conservés, ordre première occurrence) : **17/17 passés**.

**Validation.**
- `flutter analyze` (tous fichiers modifiés) : **0 issue** ; `flutter test test/widget_test.dart` : **66/66** ; `library_provider_helpers_test.dart` : **17/17**.
- Déploiements S9+ : design plat confirmé visuellement (captures : tabs texte + underline, rows plates, genre drill-down avec tuiles initiales, mini-player `artiste · pos/dur`) — PID `10406` puis `22639`.

**Bug architectural majeur identifié (pas encore corrigé) :** `MediaLibraryService.getAllSongs()` **rescanne tout le filesystem à chaque cold start** (aucune persistance SQLite de la bibliothèque malgré le socle SSOT) ; l'extraction de métadonnées synchrone (~10 s/batch de 20 sur S9+) prend 10-25 min pour ~1450 fichiers, et le scan initial démarre **avant** l'attribution des permissions sur fresh install (0 fichier trouvé, message obsolète persistant). Conséquences : jank démarrage, CPU 90 %, bibliothèque vide tant que le scan n'est pas terminé. **Correctif recommandé : persister la bibliothèque en SQLite, scan incrémental en arrière-plan, scan différé après permission.**

**Incident environnement :** `INSTALL_FAILED_INSUFFICIENT_STORAGE` sur le S9+ — **stockage du téléphone presque plein** ; flutter désinstalle/réinstalle à chaque déploiement, ce qui efface la DB à chaque fois.

**Checklist globale de suivi :**
- [x] Mini-lecteur docké + `artiste · pos/dur`, recherche, Smart Mix, durées, i18n créole
- [x] Doublons bibliothèque — **cause racine corrigée** (alias `/sdcard`/`mnt`/`self/primary`) au scanner + provider, tests unitaires
- [x] Titres nettoyés (underscores systématiques + numéros de piste fichiers)
- [x] Overflows RenderFlex corrigés
- [x] Now Playing : barre utilitaire 100 % réelle, placebo éliminé, Égaliseur header, « Add to Playlist » fonctionnel
- [x] Accueil premium minimal aligné Mudoo-Web
- [x] **Bibliothèque refondue plate premium** (tabs texte, rows clean, menu ⋮ réel, cartes initiales unies)
- [x] PR #153, #170, #171 : CI 100 % verte
- [ ] **CRITIQUE — Bibliothèque non persistée en SQLite** : rescan complet à chaque cold start (10-25 min, CPU 90 %, jank) ; scan pré-permission sur fresh install ; à refactorer (SSOT + scan incrémental différé)
- [ ] **Stockage S9+ presque plein** (`INSTALL_FAILED_INSUFFICIENT_STORAGE`) — informer le propriétaire
- [ ] Push de `e9e67d3` + re-validation CI PR #153
- [ ] Profilage jank démarrage (`Skipped 143 frames`) — lié au scan ci-dessus
- [ ] Wrapper Gradle `8.11.1` → `>= 8.14.0`
- [ ] Nettoyage fichiers temporaires non trackés
- [ ] Code mort `main` (PR #168) + workflows `pr_intelligence.yml`/`qa_pipeline.yml` en échec
- [ ] Décision de merge des PR vertes (#153, #164, #170, #171)

**Rollback.** `git revert e9e67d3` sur `fix/sqlite-ssot-audit`.

## MUDOO-LOG-0018 — 2026-12-22 : `fix/sqlite-ssot-audit` — Accès fichiers restauré (requestLegacyExternalStorage), scan MediaStore natif, persistance SQLite SSOT & déduplication insensible à la casse (`379b01a`)

**Périmètre.** Poursuite du correctif critique « bibliothèque non persistée » (LOG-0017). Investigation de pourquoi le scan « fonctionnait parfaitement avant » : régression manifest identifiée, scan repensé sur l'index MediaStore Android, bibliothèque enfin persistée en SQLite, dernier verrou des doublons levé (casse `/Music` vs `/music`). Validé sur S9+ (`SM_G965U`, Android 10, API 29).

**Causes racine cumulées (3 bugs distincts, tous corrigés).**
1. **Régression manifest (la plus grave)** — le commit `8d1b672` (« M7 scope legacy storage and bluetooth permissions ») avait supprimé `android:requestLegacyExternalStorage="true"`. Avec `targetSdk = 36` sur Android 10 (API 29), l'app passait en scoped storage : `File.list()`/`open()` → EACCES, scan vide **et lecture ExoPlayer impossible** (`EACCES` sur `/storage/emulated/0/...`). Drapeau restauré → `PRIVATE_FLAG_REQUEST_LEGACY_EXTERNAL_STORAGE` actif, accès fichiers + lecture OK. (Ignoré sans effet sur Android 11+, donc sûr.)
2. **Schéma SQLite vs DAO** — `TrackDao._toRow` écrivait `language`/`language_confidence` mais la table `tracks` (v3) n'avait pas ces colonnes → `insertAll` échouait en `SQLITE_ERROR` à chaque insert. **DB v4** : colonnes ajoutées à `CREATE_TABLE_TRACKS` + migration `_onUpgrade` `ALTER TABLE` idempotente.
3. **Doublons résiduels : la casse** — MediaStore retourne `DATA` sous `/storage/emulated/0/music/...` alors que le filesystem expose `/Music/` ; le FUSE/sdcardfs est insensible à la casse mais `path TEXT UNIQUE` non. `canonicalScanPath` lowercase désormais tout le chemin → même clé de dedupe partout.

**Commit `379b01a` sur `fix/sqlite-ssot-audit`** (9 fichiers, +442/-50) :
- `AndroidManifest.xml` — `requestLegacyExternalStorage="true"` restauré.
- `MainActivity.kt` — canal `com.mudoo.player/mediastore` (`queryAudio`) : `_ID, TITLE, ARTIST, ALBUM, DURATION, DATA, DATE_MODIFIED, TRACK, YEAR, SIZE`.
- `mediastore_scanner_service.dart` (nouveau) — convertit les lignes MediaStore en `AudioTrack` (`<unknown>` → Unknown, titre ← nom de fichier).
- `music_scanner_service.dart` — **MediaStore d'abord** (709 pistes en ~2 s), filesystem seulement pour les non-indexés ; `canonicalScanPath` public + lowercase.
- `media_library_service.dart` — **SQLite SSOT** : `getAllSongs` lit la base persistée (instantané au boot) ; `_persistScanResults` canonicalise + régénère l'id (`id = hash(path)`) avant insert, supprime les lignes alias/casse obsolètes ; `_dedupePersisted` nettoie les doublons historiques au chargement (winner = ligne canonique, FK préservés).
- `database_schema.dart`/`database_service.dart` — v4 + FTS5 toujours optionnel (module absent du SQLite du S9+, LIKE en secours).
- `library_provider.dart` — dedupe centralisée sur `canonicalScanPath` + **recherche home dédupliquée** (`searchLibrary` filtrait les lignes SQL brutes → doublons visibles).
- Test : cas `/music` vs `/Music` ajouté — **18/18** helpers, suite complète OK.

**Résultat mesuré sur S9+ :** base `1560 → 955` lignes uniques, **0 groupe dupliqué canonique**, 0 chemin non-canonique ; compteur Accueil « 955 Morceaux / 74.4 h » ; lecture effective (mini-player `artiste · pos/dur`, Now Playing premium). Scan système ~2 s vs 10-25 min précédemment.

**Validation.** `flutter analyze` : 0 issue fichiers modifiés ; tests 18/18 + SQLite SSOT 5/5 ; déploiements PIDs 3745/7025/19383 ; captures home/bibliothèque/now-playing confirmées.

**Checklist globale de suivi :**
- [x] Mini-lecteur docké + `artiste · pos/dur`, recherche, Smart Mix, durées, i18n
- [x] Doublons bibliothèque — **toutes causes corrigées** (alias symlink + casse + recherche non dédupliquée) : 955 pistes uniques
- [x] **Bibliothèque persistée SQLite (SSOT)** — plus de rescan complet au boot ; MediaStore instantané + delta filesystem
- [x] Accès fichiers Android 10 restauré (`requestLegacyExternalStorage`)
- [x] Schéma DB v4 (language/language_confidence) + FTS5 optionnel
- [x] Titres nettoyés, Bibliothèque plate premium, Now Playing réel, Accueil minimal Mudoo-Web
- [x] PR #153, #170, #171 : CI 100 % verte
- [ ] Push `e9e67d3` + `379b01a` → re-validation CI PR #153
- [ ] Stockage S9+ presque plein (`INSTALL_FAILED_INSUFFICIENT_STORAGE`) — informer le propriétaire
- [ ] Jank démarrage résiduel (`Skipped ~97-143 frames`) à re-mesurer post-SSOT (le scan ne tourne plus au boot → amélioration attendue)
- [ ] Wrapper Gradle `8.11.1` → `>= 8.14.0`
- [ ] Nettoyage fichiers temporaires non trackés (`s9_*.png`, `.tmp_webref/`, `nul`, `MUDOO_MASTER_PLAN.md`)
- [ ] Workflows `pr_intelligence.yml`/`qa_pipeline.yml` en échec (pré-existant) + code mort `main` (PR #168)
- [ ] Décision de merge des PR vertes (#153, #164, #170, #171)

**Rollback.** `git revert 379b01a` sur `fix/sqlite-ssot-audit`.

## MUDOO-LOG-0019 — 2026-12-22 : `fix/sqlite-ssot-audit` — Sections Accueil aplaties premium alignées Mudoo-Web (`a958167`) + push `e9e67d3`/`379b01a`

**Périmètre.** Aplatissement complet des sections de l'Accueil selon la référence `Mudoo-Web` (`HomeScreen.tsx` : items sans container, `TrackRow.tsx` : lignes `py-2.5` sans bordure ni fond). Push des 3 commits sur GitHub + re-validation CI PR #153.

**Commit `a958167`** (home_screen.dart) :
- **Récemment écouté** — card `adaptiveSurface` + bordure retirées → artwork **aspect-square** (réf web `aspect-square rounded-[6px]`) + `displayTitle` + artiste directement sous l'image ; strip 160→185 px.
- **Top écoutées / résultats recherche** (`_TrackListTile`) — card + `Border.all` + pilule `N×` retirés → ligne plate façon `TrackRow` : numéro simple (accent sur top 3), artwork 44, sous-titre `artiste · N×` (réf web `artist · N plays`).
- **Recommandé pour vous** — carousel de cards dégradé+bordure 280 px → **3 lignes plates verticales** (artwork 44 dégradé accent + titre + artiste), puce « Basé sur vos goûts » sparkle retirée (le web la place en sous-titre de section).
- **Listes rapides** — cards colorées+bordures → lignes plates tuile icône 44 `color@0.16` + nom (réf web `w-14 rounded` tile + label).
- **Favoris** (`_FavCard`) — bordure rouge + fond card retirés, padding simple.

**Validation.** `flutter analyze` : 0 issue ; déployé S9+ (PID 23322) — captures : artworks carrés sans card « Récemment écouté », lignes plates « Top écoutées » 1-5 et « Listes rapides » (tuiles icônes colorées), lecture effective.

**Push** — `9b31fb8..a958167` sur `fix/sqlite-ssot-audit` (inclut `e9e67d3` refonte Bibliothèque + `379b01a` MediaStore/SSOT/dédup) → CI PR #153 relancée.

**Checklist globale de suivi :**
- [x] Doublons bibliothèque toutes causes corrigées (955 pistes uniques, 0 doublon)
- [x] Bibliothèque persistée SQLite SSOT + MediaStore instantané
- [x] Accès fichiers Android 10 restauré (requestLegacyExternalStorage)
- [x] DB v4 (language/language_confidence) + FTS5 optionnel
- [x] Bibliothèque plate premium + Now Playing actions réelles + Accueil minimal
- [x] **Sections Accueil aplaties** (Récemment écouté, Recommandé, Top écoutées, Listes rapides, Favoris — zéro card/bordure)
- [x] Commits `e9e67d3` + `379b01a` + `a958167` poussés sur GitHub
- [x] CI PR #153 relancée (Structure Guard ✅, sqlite-open-failure ✅ au premier passage)
- [ ] Résultat final job « Flutter tests, analysis and Android debug build » (en cours)
- [ ] Stockage S9+ presque plein (INSTALL_FAILED_INSUFFICIENT_STORAGE)
- [ ] Jank démarrage résiduel à re-mesurer post-SSOT
- [ ] Wrapper Gradle 8.11.1 → ≥ 8.14.0
- [ ] Fichiers temporaires non trackés (s9_*.png, .tmp_webref/, nul)
- [ ] Workflows pr_intelligence/qa_pipeline (pré-existant) + code mort main (PR #168)
- [ ] Décision de merge des PR vertes (#153, #164, #170, #171)

**Rollback.** `git revert a958167` sur `fix/sqlite-ssot-audit`.

## MUDOO-LOG-0020 — 2026-12-22 : `fix/sqlite-ssot-audit` — Style plat épuré premium : Accueil + Profil + EQ, zéro glow (`fb15115`)

**Périmètre.** Passe complète « supprimer tout les glow » sur l'Accueil ET le Profil (onglet Égaliseur inclus), alignée Mudoo-Web. `fb15115` (4 fichiers, +231/−754).

**Accueil** (`home_screen.dart`, 30 occurrences glow/bordure/dégradé supprimées) :
- Header — glassmorphism (BackdropFilter+gradient+bordure accent+ombre) → **simple ligne** : tuile `accent` unie + wordmark + boutons plats.
- Recherche — BackdropFilter+bordure → pilule `adaptiveSurface` unie.
- Banner scan — bordure accent retirée ; badge % dégradé+glow → pastille `accent` unie ; « Découverte… » sans bordure.
- CTA scan — fond dégradé+bordure+glow → `adaptiveSurface` plat, icône cercle `accent` uni.
- Genre chips / pills humeur — dégradé+glow+bordure sélection → `accent` uni (texte blanc) / `adaptiveSurface`, sans bordure.
- `_StatCard`, `_QuickActionBtn` (primaire = `accent` uni, plus d'ombre portée), `_FuturisticIconBtn` (actif = teinte accent, plus de border/glow) — plats.
- Placeholders artwork Récemment écouté / Top écoutées / Recommandé / Favoris — dégradés → `adaptiveSurface` ou teinte `color@0.15` unie (favoris = rouge@0.15 + icône rouge).

**Profil** (`profile_screen.dart`, 52 occurrences) :
- Header immersif — dégradé profond + blobs radiaux accent/cyan + grille CustomPaint + fondu bas → **fond `adaptiveBackground` uni**.
- Avatar — anneaux pulsés `_glowAnim` + dégradé + bordure → **cercle `accent` uni** (initiales blanches), badge caméra plat.
- Nom — `ShaderMask` shimmer → **texte uni** `adaptiveText`.
- `_glassButton` / `_infoBadge` — bordures+ombres retirées → surface unie.
- Bannière stats — dégradé triple surface + bordure + ombre → `adaptiveSurface` plat ; indicateur TabBar dégradé+glow → `accent` uni.
- Quick stats, graphique hebdo (barres dégradé+glow → `accent`/`accent@0.25` unies), genres (points glow → unis, barres dégradé+glow → `color` unie), Top5 (bordures), Historique (bordures + artwork dégradé+glow → teinte unie), XP (dégradé+bordure+badge glow → plats), badges (bordures+ombres) — tous plats.
- Sheet édition — bordure accent, ShaderMask titre, avatar dégradé+glow, bouton sauvegarde dégradé+glow → plats.
- `_glowAnim`/`_glowCtrl` et `_GridPatternPainter` **supprimés** (code mort).

**Onglet Égaliseur** (`equalizer_tab.dart` + `equalizer_widgets.dart`) :
- Chips preset dégradé violet→cyan+glow+bordure → `_kPurple` uni / surface.
- Containers bandes/réverbe/ampli/courbe — bordures retirées ; remplissage courbe dégradé → `color@0.08` uni.
- Point header glow pulsé `_pulseAnim`, knobs dégradé+ombre+bordure → plats ; `_pulseCtrl`/`_pulseAnim` **supprimés**.

**Validation.** `flutter analyze` : **0 issue** (4 fichiers) ; tests widget **84/84** ; déployé S9+ (PIDs 20621, 5418). Captures : Accueil clair épuré (header plat, stats sans bordure, Lecture accent uni, pills point+label), Profil (avatar uni, banner stats plate, tab indicateur accent uni, historique/succès plats), Bibliothèque déjà plate.

**Checklist globale de suivi :**
- [x] Doublons bibliothèque toutes causes corrigées (955 pistes uniques)
- [x] Bibliothèque SQLite SSOT + MediaStore instantané + requestLegacyExternalStorage + DB v4
- [x] Bibliothèque plate premium + Now Playing actions réelles + Accueil minimal + sections aplaties
- [x] **Glow/dégradés/bordures supprimés : Accueil + Profil + EQ** (fb15115, validé visuellement S9+)
- [x] CI PR #153 verte sur `a958167` (3/3 checks)
- [ ] Push `fb15115` → re-validation CI
- [ ] Stockage S9+ presque plein ; jank démarrage résiduel à re-mesurer ; wrapper Gradle 8.11.1 → ≥8.14.0
- [ ] Now Playing : orb néon/glow restant (hors périmètre demandé — à traiter si voulu)
- [ ] Workflows pr_intelligence/qa_pipeline (pré-existant) + merge PR vertes

**Rollback.** `git revert fb15115` sur `fix/sqlite-ssot-audit`.

## MUDOO-LOG-0021 — 2026-12-22 : `fix/sqlite-ssot-audit` — Thème clair Now Playing + 2 bugs thème (`9bf8ff3`)

**Périmètre.** Conversion complète de `futurist_now_playing_screen.dart` (2975 lignes, 100 % dark-only) en tokens adaptatifs — ~150 couleurs codées en dur remplacées (fond `0xFF0D0D1A`/`0xFF1A1A2E`, `Colors.white.withAlpha` partout). Style plat conservé, icônes sur fonds mood/accent restées blanches.

**Conversions** : fond principal → `adaptiveBackground` ; particules/halo → couleurs adaptatives ; boutons neumorph/glass → `adaptiveSurface` plat ; disque visualiseur → `adaptiveSurface` ; titre/badges → `adaptiveText`/`adaptiveMutedText` ; action bar (actif = teinte mood) ; sheets playlist/create-dialog/menu/minuteur/vitesse → `adaptiveSurfaceElevated` + chips `adaptiveSurface` ; overlays karaoke/queue/mode → adaptatifs ; peintres `_ParticleFieldPainter`/`_WaveformProgressPainter` → couleurs passées en paramètre (pas de context dans CustomPainter).

**2 bugs découverts et corrigés** :
- `profile_screen.dart` `_ProfileTabBarDelegate.shouldRebuild => false` — le header épinglé gardait les couleurs du 1er build : strip clair en dark / strip noir en light. → `true`.
- `track_overflow_menu.dart` — `albumArtPath != null` sans check `isNotEmpty` → `File('')` = PathNotFoundException sur pistes sans artwork. → garde ajoutée.

**Validation.** `flutter analyze` **0 issue** ; `flutter test` **187/187** ; S9+ (PID 7982) vérifié visuellement **clair ET sombre** : Now Playing (disque, waveform, contrôles, chips mood), menu ⋮, sheet Sleep Timer, Accueil, Bibliothèque (+cartes groupe Style), Profil (tab strip suit le thème — fix confirmé), Settings.

**Checklist globale de suivi :**
- [x] Doublons bibliothèque (955 uniques) + SQLite SSOT + MediaStore + DB v4
- [x] Flat premium : Accueil + Profil + EQ + Bibliothèque + sections Accueil
- [x] **Now Playing adaptatif clair/sombre** + bugs thème-switch (tab strip, FileImage) corrigés — validé les 2 thèmes
- [x] CI PR #153 verte sur `a958167` ; push `fb15115`+`9bf8ff3` → CI en cours
- [ ] Résultat CI final sur `9bf8ff3`
- [ ] Stockage S9+ presque plein (62,7/64 Go) ; jank démarrage à re-mesurer ; wrapper Gradle 8.11.1 → ≥8.14.0
- [ ] Sleep timer sheet light non vérifiée visuellement (tokens identiques aux autres sheets validés)
- [ ] Workflows pr_intelligence/qa_pipeline (pré-existant) + merge PR vertes

**Rollback.** `git revert 9bf8ff3` sur `fix/sqlite-ssot-audit`.

## MUDOO-LOG-0022 — 2026-12-22 : `fix/sqlite-ssot-audit` — Toast Now Playing lisible en clair (`233f792`)

**Périmètre.** Fix couleur texte des notifications (Sleep Timer / Playback Speed / Accessibility) du Now Playing en thème clair.

**Cause.** `_showFeatureToast` : `backgroundColor: colorScheme.surface` (blanc en clair) + texte héritant `onInverseSurface` (clair) → toast invisible en light theme.

**Fix.** Texte explicite `adaptiveText` sur `adaptiveSurfaceElevated` — lisible dans les deux thèmes.

**Validation.** `flutter analyze` 0 issue ; S9+ (PID 24059) : toasts « Motion reduced mode enabled » et « Full animations restored » visibles en clair (captures à l'appui). Motion reduced laissé OFF.

**Checklist :**
- [x] Now Playing adaptatif clair/sombre + toasts lisibles
- [x] Bugs thème-switch corrigés (tab strip, FileImage, SnackBar)
- [ ] Push `233f792` → CI
- [ ] Reste : stockage S9+, jank démarrage, Gradle ≥8.14.0, workflows, merges

**Rollback.** `git revert 233f792`.

## MUDOO-LOG-0023 — 2026-12-22 : `fix/sqlite-ssot-audit` — Suppression totale glow/dégradés + icône AI (`e877fee`, poussé)

**Périmètre.** Demande utilisateur : « supprimer les glow et dégradés dans l'application et dans le now playing, supprime également l'icône devant AI Recommendation ». Pass plat complet sur **tous les fichiers UI encore vivants** (+83/−650, 14 fichiers).

**Now Playing (`futurist_now_playing_screen.dart`)**
- Breathing ambient glow (RadialGradient animée) + bottom fade gradient : **supprimés**.
- Outer glow ring (bass-réactif) : supprimé ; disque `boxShadow` : supprimé.
- Cœur central : RadialGradient+glow → `_moodColors[0]` **uni**.
- Bouton Play : SweepGradient rotatif + double BoxShadow glow → cercle `_moodColors[0]` uni.
- Controllers morts supprimés : `_glowPulseController`, `_breathingController` (champ+init+dispose+merge).
- **Icône `auto_awesome` devant « AI Recommendation » : supprimée** ; tuile icône gradient → uni ; leading queue gradient → uni.
- `_WaveformRingPainter` : SweepGradient shader → `moodColors[0]` uni ; halo drag indicator : supprimé.
- Sheet « Listening Mode » : gradient fade → `adaptiveBackground` uni.

**Autres fichiers vivants aplatis**
- `settings_screen` (29 occurrences) : appbar BackdropFilter+gradient → `adaptiveBackground` ; toggle thème, cartes thème (`Gradient`→`Color`), tuiles langue, badges sleep/local/version, box privacy, bouton logout, sections (icône+carte+iconBox), dialog rescan, picker → tous plats sans bordure/ombre ; `dart:ui` import retiré.
- `splash_screen` : logo tile accent uni (×2 glow BoxShadow retirés), fill progression accent uni, dots décoratifs sans glow, `_glowAnimation` supprimée.
- `main_screen` (mini-player) : `shadowLg`+glow accent+bordure → `adaptiveSurfaceElevated` plat ; cover + bouton play `accentGradient` → `accent` uni, icônes blanches.
- `about_screen` : appbar gradient 3-couleurs → `accent` uni ; tuile logo sans bordure ; slogan gradient → uni.
- `music_details_screen`, `search_screen`, `statistics_screen`, `section_header_widget`, `track_artwork_widget` : `MudooTheme.accentGradient` → `MudooTheme.accent` (+icônes blanches sur accent).
- `widget_settings_screen` : cartes preview gradient/grid overlay/blur fade → plats ; bouton Ajouter sans glow ; bordure seulement si ajouté.
- `quick_actions_widget` : container néon (gradient+2 glow) → `MudooTheme.surface` ; badge MUDOO uni ; icon circles sans bordure/glow ; `_kCyan` mort supprimé.
- `music_player_widget` (widget bureau) : disque glow+bordure → `MudooTheme.surface` ; play gradient+glow → uni ; containers cards néon → plats ; `_kCyan` supprimé.
- `profile_screen` : commentaire stale mis à jour.

**Fichiers morts volontairement ignorés** (0 référence hors eux-mêmes / non routés) : `futurist_main.dart`, `widgets/futurist_widgets.dart`, `widgets/mudoo_widgets.dart`, `player_screen.dart`, `playlists_screen.dart`, `playlist_detail_screen.dart`, `language_library_screen.dart`, `common/mini_player_widget.dart`, `common/music_card_widget.dart`, `common/empty_state_widget.dart`, `common/track_overflow_menu.dart`, `widgets/mini_player*.dart`, `widgets/audio_card*.dart`, `multi_select_toolbar.dart`, `audio_waveform_visualizer.dart`. Tokens `accentGradient`/`glowAccent`/`shadowLg` conservés (référencés par ce code mort).

**Référence PR.** PR #167 « Interface plate et polish UI Mudoo » (draft, plan seul) — décisions validées identiques : suppression dégradés/glows/ombres, orbe aplat + anneau fin, pochettes unies+initiales, tokens uniques. **Notre branche implémente déjà la partie visuelle** de ce plan (B2 orbe/B4 pochettes faits ; B1 fusion thèmes et B5 accessibilité restent chez #167).

**Validation.** `flutter analyze lib/` : 0 issue sur fichiers touchés (restes = infos pré-existants dans code mort) ; `flutter test` **187/187** ; S9+ (PID 8433) **vérifié visuellement les deux thèmes** : Now Playing clair (fond plat, disque uni, play cyan uni, chip Chill Vibes tint, waveform plate, carte AI sans icône) + sombre (idème, accents rose) ; Settings sombre plat ; Accueil sombre plat ; Profil clair plat ; EQ clair plat. Prefs restaurées (`mudoo_locale_v2=fr`, `theme_mode=light`) après taps accidentels.

**Note — splash natif.** L'écran de lancement Android (`drawable*/splash.png`, `android12splash.png`) reste une image raster néon/glow — aplatir nécessite de **regénérer les assets** `flutter_native_splash` depuis un nouveau visuel (hors portée édition code).

**CI.** `e877fee` poussé → SQLite regression ✅, Repo Guard ✅, PR Validation en cours (~9 min). `qa_pipeline.yml` échoue encore instantanément (« workflow file issue » — pré-existant ; `on.push.branches=[main,develop]` ne couvre pas notre branche ; PR #168 ajoute déjà un workflow QA manuel → pas de modif de triggers).

**Checklist globale de suivi :**
- [x] Doublons bibliothèque (955 uniques) + SQLite SSOT + MediaStore + DB v4 + requestLegacyExternalStorage
- [x] Flat premium : Accueil + Profil + EQ + Bibliothèque + Now Playing + Settings + Splash + mini-player + widgets bureau + About/Details/Search/Stats
- [x] Now Playing adaptatif clair/sombre + toasts lisibles + **zéro glow/dégradé restant** + icône AI retirée
- [x] `233f792` + `e877fee` poussés sur `fix/sqlite-ssot-audit` (PR #153) — CI partielle verte
- [ ] Résultat CI final sur `e877fee` ; splash natif à regénérer ; fusion tokens `MudooTheme`×2 (B1/#167)
- [ ] Stockage S9+ presque plein (62,7/64 Go) ; jank démarrage à re-mesurer ; wrapper Gradle 8.11.1 → ≥8.14.0
- [ ] Workflows pr_intelligence/qa_pipeline (pré-existant) + merge PR vertes

**Rollback.** `git revert e877fee` sur `fix/sqlite-ssot-audit`.

## MUDOO-LOG-0024 — 2026-12-23 : Validation appareil PR #172 `fix/profile-stats-history-light-theme` (`e9279a5`, lecture seule)

**Périmètre.** Consignes du commentaire PR : investigation lecture seule + tests S9+ depuis la build de la branche, **aucune modification de fichier**, rapport PASS/FAIL/BLOCKED. Worktree dédié `mudoo-pr172` (detached `e9279a5`) — dépôt principal resté intact sur `fix/sqlite-ssot-audit`.

**CI `e9279a5`.** qa_pipeline `51199517961` SUCCESS 17m22s (Build Release APK PASS, Analyze PASS, Tests PASS ; Maestro + Firebase Distribution skipped). `pr_intelligence.yml` échoue instantanément (pré-existant, même cause que qa_pipeline push). **`dart format` échoue sur 4 fichiers** (user_playback_analytics_service, profile_screen, 2 tests) — case checklist PR non cochée, documenté sans correction.

**Résultats appareil (S9+, build debug installée après `pm trim-caches` +4,19 Go) :**

| Test | Résultat |
|---|---|
| « Informations personnelles » thème clair + feuille édition | **PASS** — feuille blanche, titre/champs/bouton Sauvegarder texte foncé lisible |
| Régression thème sombre | **PASS** |
| Compteurs réels après lectures | **PASS** — 2 morceaux écoutés, série 1 jour, 0 favori ; zéro donnée démo (états vides réels : « Aucune écoute », « Aucune donnée de genre », activité vide) |
| Historique métadonnées + date | **PASS** — 2 titres réels résolus + « Il y a 4 min » |
| Persistance force-stop → relance | **PASS** — stats + historique + série conservés |

**§4 — Stabilité des identifiants.** `AudioTrack.generateId(path) = path.hashCode.toString()` ; `PlayHistoryService` persiste `mudoo_play_stats`/`mudoo_recent_tracks` en SharedPreferences. Après cold restart : les 2 trackIds persistés (`46499755`, `836078805`) **se résolvent en titres corrects** → `String.hashCode` déterministe + chemins de scan stables sur même binaire. **Réserve architecturale** : orphelin possible si le format de chemin change (MediaStore `content://` vs `file://`, variante de casse `/Music` vs `/music` corrigée sur notre branche) ou changement de version Dart — risque faible à l'échelle même-version.

**Anomalies détectées (non corrigées — lecture seule) :**
1. **Bandeau d'onglets Profil noir après switch de thème en session** — même cause racine `shouldRebuild => false` corrigée sur notre branche (`9bf8ff3`) ; présent sur la base `feature/android-web-parity`. À relancer après re-login en clair, le bandeau redevient clair.
2. **Enregistrement de lecture flaky** — une lecture réelle de ~16 s n'a PAS produit de `recordPlayById` alors que 2 autres oui. Suspect : course dans le motif `_pendingHistoryTrackId` — l'événement `(playing:false, processing:idle)` émis pendant `setAudioSource` peut être livré APRÈS l'assignation du pending et l'effacer avant le premier `playing:true` (`unified_audio_service.dart:233-239, 599`). Impact : historique/compteurs sous-estimés de façon non déterministe. Recommandation : poser le pending AVANT `setAudioSource` ou ne l'effacer que sur changement de piste.
3. **`mudoo_dash_total_ms ≈ 1`** — DashboardService n'agrège quasiment pas la durée réelle (session 1, total 1 ms alors que ~1 min d'écoute). `Durée totale 0h` affiché → le champ « durée » reste à instrumenter.

**État post-tests.** Téléphone : build PR172 remplacée par rebuild de `e877fee` (notre branche) en fin de session. Données PR172 (prefs/stats) perdues à la réinstallation — preuves extraites avant (XML prefs + captures s9_pr172_*).

**Checklist :**
- [x] Consignes PR #172 exécutées (lecture seule, tests S9+, rapport)
- [x] Stabilité IDs vérifiée sur appareil (restart → résolution correcte)
- [x] Rapport posté en commentaire PR #172 (comment-8006246974, accord utilisateur)
- [ ] Anomalies à suivre : race `_pendingHistoryTrackId`, `dash_total_ms`, bandeau onglets (déjà corrigé chez nous), `dart format` 4 fichiers

**Rollback.** N/A (aucune modification).

## MUDOO-LOG-0025 — 2026-12-23 : `fix/sqlite-ssot-audit` — Feuille « Informations personnelles » adaptative (`8297678`, poussé)

**Bug découvert** pendant la réinstallation de notre build : la feuille d'édition du profil utilisait `MudooTheme.surfaceElevated` (constante **sombre**) pour son fond alors que le titre utilisait `context.adaptiveText` → **titre sombre sur fond sombre, illisible en thème clair** — le bug précis que la PR #172 corrige sur sa propre branche (confirmé visuellement : la build PR172 rendait la feuille blanche, la nôtre la rendait noire).

**Fix.** `profile_screen.dart:1452` : `color: MudooTheme.surfaceElevated` → `context.adaptiveSurfaceElevated` (+ `const` déplacé sur `BorderRadius.vertical`). 3 lignes.

**Validation.** `flutter analyze` 0 issue ; rebuild debug ; S9+ vérifié — feuille blanche, titre/champs/bouton lisibles en clair (s9_sheetfix.png).

**État final téléphone.** Build `8297678` installée sur le S9+ : Accueil flat premium (952 morceaux dédupliqués vs 2363 sur PR172 — notre pipeline MediaStore+dédupe), prefs `fr`+`light` restaurées, stats réelles de l'utilisateur visibles (série 12 jours).

**Checklist :**
- [x] Fix feuille profil clair porté sur notre branche (`8297678` poussé)
- [x] Notre build restaurée sur le téléphone après validation PR172
- [ ] CI sur `8297678` à surveiller

## MUDOO-LOG-0026 — 2026-12-23 : `fix/sqlite-ssot-audit` — Pills humeur fixes + mixes fonctionnels (`b16ca23`, poussé)

**Demande.** Les boutons Energy/Focus/Chill/Sport de l'Accueil devaient être **fixes** (aucun glissement horizontal possible) ET **totalement fonctionnels** (avant : `setState(_selectedMood)` seul, aucune action).

**Référence Mudoo-Web** (`wenslyferdinand-Mudoo/Mudoo-Web`, `src/utils/smartPlaylists.ts`) : `buildSmartMix(tracks, stats, mood)` — `moodMap` genre→mood :
`energy: compas/afrobeat/techno/rap/salsa/dance` · `focus: r&b/jazz/gospel/classical/ambient` · `chill: zouk/jazz/r&b/gospel` · `sport: afrobeat/techno/rap/electronic`. Match par `genre.toLowerCase().contains(g)` ; fallback = seed genre la plus jouée + autres genres. Le web filtre aussi les pistes WhatsApp (`isWhatsAppAudioTrack`) → reproduit côté Flutter via `path.contains('whatsapp')` (même heuristique que `discovery_engine.dart:357`). Toast « X mix started » → SnackBar équivalent.

**Implémentation** (`home_screen.dart`, +120/−56) :
- `_buildMoodSelector` : `ListView.builder` horizontal → **`Row` de 4 `Expanded`** (pleine largeur égale, aucune physique de scroll possible). Style visuel conservé (pastille couleur + label, teinte `color@0.12` si sélectionné).
- `_moods` enrichi d'un `id` (energy/focus/chill/sport) + `_moodGenres` = port direct de `moodMap`.
- `_playMoodMix(index, libState)` : haptic + sélection + filtre genres → `AudioLibraryManager().playTrack(mix.first, queue: mix)` + SnackBar « X mix » ; fallback seed `PlayHistoryService().getMostPlayed(1)` comme le web.
- `SmartPlaylistEngine` (existant, `features/smart_playlist/`) non utilisé : son `_byMood` a des clés différentes (`energetic/calm/intense`) et dépend de SQLite — le port web inline est plus fidèle à la référence.

**Validation S9+ (uiautomator bounds réels).** Swipes horizontaux sur la rangée : **pills immobiles** ✅ (Row = pas de scrollable). Taps : Energy → teinte rouge + « Echo Sax End… » joué · Focus → teinte cyan + « Tantric Massage » (ambient ✓ match genre) · Chill → teinte verte + « Stan - Epi w souri » (tag « Chill Vibes » dans Now Playing) · Sport → teinte jaune + « Haitian Praise J… ». Mini-player actif à chaque fois = queues de mix construites.

**Caveat navigation.** L'utilisateur utilisait le téléphone en parallèle (Chrome/AI Studio) — plusieurs taps adb ont atterri hors de Mudoo ; retester posément si comportement étrange. Sélection genre « Classique » changée pendant les tests (interaction utilisateur probable), non corrigée — sans impact sur la bibliothèque.

**CI.** `8297678` : **3/3 verte** ✅. `b16ca23` : Repo Guard ✅ ; PR Validation + SQLite regression en cours ; qa_pipeline/pr_intelligence échec instantané (pré-existant).

**Checklist :**
- [x] Pills humeur fixes — Row/Expanded, zéro scroll horizontal (`b16ca23`)
- [x] Taps fonctionnels — mix mood-filtré joué (port web `buildSmartMix`)
- [x] Vérifié S9+ : 4/4 pills jouent un mix + highlight correct
- [x] `flutter analyze` 0 issue · `flutter test` 187/187
- [ ] CI finale sur `b16ca23` à surveiller
- [ ] Reste : splash natif raster néon (regen `flutter_native_splash`), stockage S9+ ~plein, wrapper Gradle ≥8.14, merge PRs

## MUDOO-LOG-0027 — 2026-12-23 : `fix/sqlite-ssot-audit` — Barres égaliseur animées « en lecture » (`a7d48d7`, poussé)

**Demande.** Animation « now playing » sur : Bibliothèque, mini player, Now Playing, queue/Up Next.

**Référence Mudoo-Web** (`src/components/AudioEqualizerBars.tsx` + `index.css` `@keyframes mudoo-eq-*`) : 4 barres ancrées en bas, `scaleY` par keyframes propres à chaque barre (durées 0.85/0.65/0.75/0.9 s, easing cubic-bezier(0.4,0,0.2,1) = `Curves.fastOutSlowIn`), usages : TrackRow (remplace index), TrackArtwork `showPlayingOverlay` (overlay noir + palette 'multi'), QueuePanel, gating `isPlaying && !reduceMotion`.

**Implémentation.** Nouveau `lib/ui/widgets/common/playing_indicator.dart` — `PlayingBarsIndicator` : UN `AnimationController` de 994 500 ms (LCM exact des 4 périodes → boucle sans couture), `CustomPainter` calcule `phase = (t/period)%1` puis interpolation par segments `fastOutSlowIn` entre les 5 stops scaleY (barres via `drawLine` caps ronds). Paramètres : `color`, `colors` (palette 'multi'), `height`/`barWidth`/`gap` (xs/sm/md web), `animate=false` → barres gelées aux hauteurs de repos (état pause).

**Intégrations** (source de vérité = `UnifiedAudioService.instance.currentTrack`/`isPlaying`) :
- **Bibliothèque** (`_LibraryTrackTile`) : cover → `ValueListenableBuilder` imbriqués ; si `current.id == track.id` → barres accent animées (gelées en pause) au lieu de la note.
- **Mini player** (`main_screen._buildMiniPlayerContent`) : cover accent → barres **blanches** quand `isPlaying`, note sinon.
- **Now Playing** : chip mode (« Chill Vibes »…) → barres `_moodColors[0]` préfixées, **seulement si** `isPlaying && !_motionReduced` (respecte le toggle Accessibilité).
- **Queue Up Next** : icône statique `graphic_eq` → `PlayingBarsIndicator` blanc `animate: playing && !_motionReduced` ; badge PLAYING conservé.

**Validation S9+ (dark).** Lecture lancée → Bibliothèque : barres violettes animées sur la tuile en cours, autres tuiles = note ✅ · Mini player : barres blanches ✅ · Now Playing : « ≡ Chill Vibes » dans le chip ✅ · Queue : item courant = barres blanches animées + badge ✅. `flutter analyze` 0 issue · `flutter test` 187/187.

**Notes.** `QueueItem.isPlaying` = « index == currentIndex » (piste courante, pas littéralement en lecture) — d'où le `animate` sur `isPlaying` réel. Tracks qui changent seuls pendant les tests = queue auto-advance (pistes courtes) ou interactions utilisateur simultanées.

**Checklist :**
- [x] Widget partagé `PlayingBarsIndicator` (port fidèle web) — `a7d48d7`
- [x] Bibliothèque + mini player + Now Playing + queue vérifiés sur S9+
- [x] `flutter analyze` 0 issue · `flutter test` 187/187
- [ ] CI sur `b16ca23`/`a7d48d7` à surveiller
- [ ] Reste : splash natif raster néon, stockage S9+, wrapper Gradle, merges PRs

## MUDOO-LOG-0028 — 2026-12-24 : `fix/sqlite-ssot-audit` — Rapport de recette : 14 échecs corrigés + demandes UI (`3663f31`, poussé)

**Contexte.** Rapport de recette utilisateur « Mudoo Diagnostic » : 62/76 validés, 14 échecs (§2, §5, §8, §9, §10, §11, §12). Plus 3 demandes UI : couleur du titre en lecture, marquee mini player, reset pill humeur au lancement.

### Correctifs rapport (tous validés sur S9+ `com.mudoo.player.diag`)

- **§2 APK Diagnostic** — `applicationIdSuffix = ".diag"` sur debug + `resValue app_name "Mudoo Diagnostic"` + label manifest `@string/app_name` → **deux icônes distinctes** « Mudoo »/« Mudoo Diagnostic » installées côte à côte, données isolées. Firebase : `google-services.json` déplacé dans `src/release/` + `missingGoogleServicesStrategy IGNORE` (évite le crash de conflit des builds debug).
- **§5 Diagnostic du scan** — nouvel écran Settings → Bibliyotèk → « Diagnostic du scan » (`scan_diagnostics_screen.dart`). Vérifié on-device : fichiers trouvés **953**, chemins canoniques **953**, alias ignorés **0**, pistes mémoire **953**, lignes SQLite **953**, **chemins résolus ≠ bruts = 0** (exigence exacte du rapport), dernier scan horodaté.
- **§8 Playlists** — crash déterministe à la création **corrigé** (pop de la sheet avec TextField focalisé/IME ouvert → assertion `_dependents.isEmpty` ; fix : unfocus + post-frame pop + disposal différé des controllers, dans `playlists_screen` et `futurist_now_playing_screen`). Flux complet validé : créer « ZoukTest » ✓ → ajouter « 1da Banton » via Now Playing ⋮ → Add to Playlist ✓ → titre visible dans le détail avec durée 02:28 ✓ → **1 chante persiste après kill+relaunch** ✓. « love » (2 titres) intacte.
- **§9 Compteurs** — init `AppEventService`/`PersistenceEngine`/`DashboardService` câblée dans `initialization_manager` (étape « Bus événements » après UnifiedAudioService) + clés payload `songPlayed` alignées (`trackId`/`songId`/`durationMs`). Vérifié : « Jwe » 20 → **21** après lectures.
- **§10 Commandes Now Playing** — visibles sans défilement (contrôles hors du scroll, paddings compressés). Vérifié portrait + paysage.
- **§11 Rotation** — `user_rotation 1` forcé : playlist detail ET Now Playing en paysage **sans crash ni overflow**. Rotation auto restaurée.
- **§12 Persistance** — kill + relance : ZoukTest 1 chante, love 2 titres, favoris 1, historique 11, stats 953/74.2h/21, lecture restaurée. **App normale `com.mudoo.player` : favori « 528Hz » rouge intact** ✅ — les deux apps coexistent sans se polluer (prefs séparées : normale fr+clair, diag ht+sombre).

### Demandes UI (même commit)

- Titre piste en lecture → **couleur accent** dans Bibliothèque (`ValueListenableBuilder` sur `currentTrack`).
- **MarqueeText** nouveau widget (`lib/ui/widgets/common/marquee_text.dart`) — défilement droite→gauche en boucle si le titre déborde, intégré au mini player. **Bug trouvé en test** : `OverflowBox` en hauteur non bornée → « BOTTOM OVERFLOWED BY Infinity » ; fix = hauteur bornée à celle du texte, couvert par `test/widgets/marquee_text_test.dart`. Vérifié on-device (« #1 Sad Songs Playlist » défile en boucle).
- Pills humeur : `_selectedMood = -1` au lancement (aucune présélection).
- Barre de recherche Bibliothèque : `InputBorder.none` explicite sur tous les états (un seul contour).

**Validation.** `flutter analyze` 0 erreur (29 infos cosmétiques pré-existants) · `flutter test` **188/188** · `dart format` appliqué aux 15 fichiers touchés.

**Checklist :**
- [x] §2 deux icônes distinctes Mudoo / Mudoo Diagnostic — vérifié installé
- [x] §5 compteurs diagnostic remplis + chemins résolus = 0 — capture on-device
- [x] §8 créer/ajouter/accéder/conserver playlists — crash fixé, flux complet vérifié
- [x] §9 compteurs Écoutes/Durée incrémentent — Jwe 20→21
- [x] §10 commandes visibles sans défilement — portrait + paysage
- [x] §11 rotation sans problème — paysage vérifié sur 2 écrans
- [x] §12 persistance diag + app normale intacte
- [x] Marquee mini player + accent titre + reset pill + contour recherche
- [x] `flutter test` 188/188 · analyze 0 erreur · commit `3663f31` poussé
- [ ] CI sur `3663f31` à surveiller
- [ ] Reste : re-scan QA complet utilisateur, splash natif raster néon, merges PRs (#171 roadmap, #168 workflow QA, #166), `dash_total_ms` agrégation faible (follow-up PR172), race `_pendingHistoryTrackId` (follow-up PR172)
