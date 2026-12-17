# Lot A — P0 : SQLite réel, FTS5 et inventaire préalable à l'issue #13

## 1. Objectif et limites

Ajouter une validation SQLite réelle et reproductible au Lot A, sans lancer la migration globale de l'issue #13. Les tests utilisent SQLite via `sqflite_common_ffi` sur une base mémoire isolée. Aucune base d'un appareil utilisateur n'est ouverte ou modifiée.

La dépendance `sqflite_common_ffi` est déjà déclarée dans `dev_dependencies` au candidat de référence (version verrouillée `2.4.0+3`) ; ce point ne requiert pas l'ajout d'une seconde dépendance.

## 2. Couverture de tests P0

- [x] Base neuve : création des tables, index, FTS5 et triggers (test ajouté).
- [x] FTS5 : identifiants applicatifs TEXT non numériques, insertion, recherche, mise à jour et suppression.
- [x] Upsert : mise à jour d'une piste existante sans stratégie SQLite REPLACE, avec conservation des relations `playlist_tracks`, `listening_history` et `lyrics`, ainsi que l'upsert de playlist sans suppression de ses liens.
- [x] Migration v2 → v3 : reconstruction transactionnelle des trois index FTS (pistes, paroles, playlists) sans réécrire ni supprimer les lignes source.
- [ ] Migration v1 → version courante, interruption/reprise, rollback, corruption et fixtures de schémas historiques réellement rencontrés.
- [ ] Exécution sur SQLite Android/sqflite et recette sur appareil physique ; FFI ne remplace pas ces validations.

Les cases cochées indiquent la couverture ajoutée au code de test, pas une exécution réussie. Les commandes CI et résultats doivent être renseignés après exécution sur le SHA final. Les DAO historiques `TrackDao` et `PlaylistDao` utilisent encore directement `ConflictAlgorithm.replace` et des mappings incompatibles avec le schéma (`album_art_path`/`last_modified`/absence de `file_hash` obligatoire pour les pistes ; `cover_url`/`is_system`/`created_at`/`updated_at` pour les playlists). Ils ne sont pas encore raccordés aux upserts sûrs et restent des points bloquants de l'issue #13.

## 3. Inventaire des stockages à vérifier pour #13

| Identifiant | Fichier / stockage | Propriétaire ou chemin connu | État de preuve |
|---|---|---|---|
| DB-A | `mudoo.db` (première occurrence) | `lib/services/database_service.dart` : `getApplicationDocumentsDirectory()/mudoo.db` | Confirmé dans le code du candidat. Service legacy déprécié. |
| DB-B | `mudoo.db` (seconde occurrence) | `lib/core_engine/storage/sqlite_helper.dart` : `getDatabasesPath()/mudoo.db`, version déclarée 2 | Chemin et version confirmés dans le code du candidat. Appelants actifs et présence physique sur appareils NON VÉRIFIÉS. Ne pas confondre avec DB-A. |
| DB-C | `mudoo_library.db` | `lib/core/database/database_service.dart` : `getApplicationDocumentsDirectory()/mudoo_library.db` | Confirmé dans le code du candidat ; schéma déclaré version 3 après ce correctif. |
| DB-D | `mudoo_media_index.db` | Aucun propriétaire ni chemin trouvé dans l'arbre Git du candidat inspecté | Nom recensé à la demande ; aucun fichier/code correspondant n'a été trouvé dans l'arbre `b113971c463194d742d773ff8977721375430ddb`. Présence physique, chemin, schéma, version et usage restent NON VÉRIFIÉS. |

### Hive — boxes identifiées dans `HiveDatabaseService`

| Box | Type déclaré | Usage exposé par le service |
|---|---|---|
| `favorites` | `String` | IDs des pistes favorites |
| `history` | `Map` | `songId`, `playedAt` |
| `preferences` | `dynamic` | Préférences utilisateur |
| `stats` | `int` | Compteurs de lecture par piste |
| `cache` | `dynamic` | Cache général |

SharedPreferences doit également être cartographié comme stockage adjacent, notamment les clés historiques `mudoo_play_stats` et `mudoo_recent_tracks` mentionnées dans l'audit. Cet inventaire ne prouve ni l'existence physique des fichiers sur un téléphone ni l'exhaustivité des versions installées.

## 4. Décisions interdites à ce stade

- Ne choisir aucune base canonique uniquement à partir de son nom.
- Ne supprimer, renommer, vider ou fusionner aucun fichier SQLite ou box Hive.
- Ne retirer aucun service legacy tant que ses appelants et les données historiques ne sont pas inventoriés.
- Ne lancer aucune migration réelle avant sauvegarde vérifiée, mapping, tests d'interruption/rollback et autorisation distincte.

## 5. Critères d'acceptation

1. Tests FFI exécutés et verts sur le SHA exact.
2. Analyse Flutter sans nouvelle erreur.
3. Test Android/sqflite séparé avant de conclure à la compatibilité runtime Android.
4. Inventaire complété par recherche des chemins, appels, schémas et versions dans toutes les branches/versionnements pertinents, puis vérification physique autorisée.
5. Plan de migration #13 transactionnel, idempotent, non destructif, sauvegardé et réversible soumis à revue avant exécution.
