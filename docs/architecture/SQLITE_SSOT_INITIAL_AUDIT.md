# SQLite SSOT — inventaire technique initial

> État : audit statique partiel de `main` au 19 novembre 2026. Ce document ne constitue ni une validation de migration ni une preuve d'exécution des tests.

## Objectif

Préparer la résolution de l'issue #13 : une seule source de vérité SQLite, migration non destructive et conservation vérifiable des données utilisateur.

## État Git vérifié

- Branche de référence : `main`
- HEAD observé : `844487ef8e9de981b1d03a7ab37f37fb329ec25a`
- Issue active : #13 — `[REFACTOR] Supprimer les services DB dupliqués -- DatabaseService SSOT SQLite`
- Plan directeur : #121 — une seule priorité active à la fois ; #13 reste la priorité autorisée.
- Aucune pull request ouverte au moment de l'audit.
- Branche d'audit créée depuis le HEAD ci-dessus : `refactor/unify-sqlite-database-ssot`

## 1. Stockages persistants identifiés

| Stockage | Fichier / classe | Nom / clé | Usage observé |
|---|---|---|---|
| SQLite cible candidate | `lib/core/database/database_service.dart` — `MudooDatabase` | `mudoo_library.db` | Schéma média v2, pistes, playlists, historique, paroles, cache, index |
| SQLite historique | `lib/services/database_service.dart` — `DatabaseService` | À confirmer dans le code complet et sur appareils | Service encore initialisé au démarrage ; opérations de lecture/écriture historiques |
| Hive | `lib/services/hive_database_service.dart` | boxes `favorites`, `history`, `preferences`, `stats`, `cache` | Favoris, historique, préférences, compteurs, cache |
| SharedPreferences | `lib/core/services/play_history_service.dart` | `mudoo_play_stats`, `mudoo_recent_tracks` | Compteurs, favoris et 50 pistes récentes |

**Conclusion :** plusieurs stockages représentant des données musicales coexistent. Il est interdit de supprimer ou vider l'un d'eux avant d'avoir comparé les données réellement présentes sur les versions installées.

## 2. Initialisation réellement observée

`lib/main.dart` appelle `InitializationManager().initialize()` avant `runApp`.

Dans `lib/core/services/initialization_manager.dart`, l'ordre comprend :
1. `PlayHistoryService.initialize()`
2. `HiveDatabaseService.initialize()`
3. `DatabaseService.initialize()` (service historique, importé depuis `services/database_service.dart`)
4. permissions
5. `MediaLibraryService.initialize()`
6. autres services audio et système.

Le service `MudooDatabase` du dossier `core/database` n'est pas explicitement initialisé dans cette séquence ; il est ouvert à la demande par ses consommateurs.

## 3. Incohérences de contrat SQLite confirmées dans le code

### 3.1 Deux noms de base et deux implémentations

- `MudooDatabase` ouvre `mudoo_library.db`.
- L'issue #13 mentionne `mudoo.db` comme nom cible.
- `DatabaseService` historique est encore appelé à l'initialisation et dans `PersistenceEngine`.

Le nom de la base canonique ne doit pas être choisi avant d'avoir inventorié les fichiers DB existants et leur contenu sur les installations réelles.

### 3.2 Modèle Track et schéma canonique

Le schéma v2 déclare `file_hash TEXT NOT NULL`, `date_added INTEGER NOT NULL` et `date_modified INTEGER NOT NULL`. Le modèle `AudioTrack` ne porte pas de contrat explicite `file_hash` ni `date_added`. Le DAO de pistes doit donc être réconcilié avec le schéma avant toute écriture canonique.

Ne pas substituer arbitrairement un chemin, un identifiant ou un hash de fichier à un fingerprint acoustique. La sémantique de chaque empreinte doit être documentée.

### 3.3 FTS5 et identifiants textuels

Les définitions FTS déclarent `content_rowid=id` pour les pistes et playlists, et `content_rowid=track_id` pour les paroles. Ces colonnes métier sont déclarées `TEXT`, alors que le mécanisme FTS5 d'index externe s'appuie sur un rowid entier.

Les triggers et les requêtes de migration réutilisent ces identifiants textuels comme rowid. Il faut vérifier le comportement avec les valeurs réelles d'ID (numériques, négatives, non numériques et collisions de conversion) et concevoir une clé entière stable ou une stratégie FTS compatible. Ne pas modifier le schéma en production sans tests de migration et de reconstruction d'index.

### 3.4 Migrations non alignées

`lib/data/local/db/migrations/migration_v1.dart` définit un schéma V1 historique avec notamment `album_art_path`, `cover_url`, `added_at`, `created_at` et `updated_at`.

Le schéma v2 dans `database_schema.dart` utilise notamment `cover_art_path`, `date_added`, `date_created` et `date_modified`. La migration `MudooDatabase._onUpgrade` doit être confrontée à chaque schéma réellement distribué ; la présence de deux définitions de V1/V2 rend insuffisante une simple supposition sur la version installée.

## 4. Chemins d'écriture / lecture déjà repérés

- `InitializationManager` initialise Hive et le `DatabaseService` historique.
- `PersistenceEngine` écrit dans le `DatabaseService` historique pour événements de lecture, favoris et préférences ; il appelle aussi `PlayHistoryService`.
- `TrackDao` et `PlaylistDao` utilisent `MudooDatabase`.
- `PlaylistService` utilise `MudooDatabase`.
- `PlaylistRepository` constitue un chemin de persistance de playlists distinct.
- `LibraryProvider.searchLibrary()` utilise directement `MudooDatabase`.
- `MediaLibraryService` s'appuie sur `MusicScannerService` et un cache mémoire ; ce service ne démontre pas, à lui seul, une persistance SQLite canonique.
- Hive expose des opérations musicales de favoris, historique et statistiques.
- SharedPreferences conserve également favoris/compteurs/historique récent.

Cet inventaire est partiel : les appelants indirects, tous les imports, les écritures et les données déjà installées doivent encore être rapprochés avant suppression de services.

## 5. Risques bloquants à traiter dans #13

1. Risque de perte ou de divergence de favoris, historiques et compteurs entre SQLite, Hive et SharedPreferences.
2. Risque d'ouvrir une base différente de celle contenant les données utilisateur (`mudoo.db` vs `mudoo_library.db`).
3. Contrat DAO / schéma incohérent : champs NOT NULL et noms de colonnes.
4. FTS5 utilisant des colonnes TEXT comme rowid.
5. Deux chemins de CRUD playlists et plusieurs mécanismes de persistance.
6. Erreurs de lecture pouvant être masquées par des listes vides dans certains services ; distinguer « aucun résultat » de « échec de stockage ».

## 6. Séquence de résolution proposée

1. Terminer la cartographie exhaustive des consommateurs et des appels directs/indirects.
2. Établir les formats et versions de bases réellement distribués, y compris les bases partielles ou anciennes.
3. Définir le contrat canonique des pistes, playlists, favoris, historiques, pochettes, paroles et préférences.
4. Définir une stratégie de sauvegarde vérifiée, migration transactionnelle/rejouable, journalisation et rollback.
5. Écrire des tests de migration sur fixtures représentant chaque ancien schéma identifié ; tester interruption, reprise, doublons, FK, intégrité et égalité des comptes.
6. Unifier les écritures et lectures sur la source canonique, sans supprimer les anciennes données avant validation.
7. Supprimer les anciens services uniquement après preuve d'absence de consommateurs et migration validée.

## 7. Limites de cet audit

- Audit statique à partir des fichiers accessibles sur GitHub ; aucun appareil utilisateur ni fichier de base local n'a été inspecté.
- Aucune commande Flutter/Dart, aucun test unitaire, aucune migration et aucun build n'ont été exécutés dans cet environnement.
- Aucun fichier de données utilisateur n'a été modifié ou supprimé.
- Les points marqués « à confirmer » ne doivent pas être traités comme des faits établis.

## Références internes

- Issue #13 : https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/13
- Plan directeur #121 : https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/121
- Schéma : `lib/core/database/database_schema.dart`
- Service canonique candidat : `lib/core/database/database_service.dart`
- Migration historique : `lib/data/local/db/migrations/migration_v1.dart`
- Initialisation : `lib/core/services/initialization_manager.dart`
- Modèle : `lib/models/audio_track.dart`


## 8. Contrôles supplémentaires sur les chemins applicatifs

### 8.1 Deux chemins CRUD de playlists

- `lib/core/services/playlist_service.dart` réalise des opérations via `MudooDatabase`.
- `lib/features/playlist/repositories/playlist_repository.dart` expose un second chemin CRUD SQLite.
- `lib/data/local/db/dao/playlist_dao.dart` constitue un troisième adaptateur DAO.
- `PlaylistDao.getAllRaw()` trie par `created_at`, colonne absente du schéma v2 qui déclare `date_created`.
- Plusieurs méthodes du DAO capturent les exceptions et renvoient des résultats neutres ; cela peut transformer une panne en playlist vide ou en opération apparemment terminée.
- La suppression DAO effectue deux suppressions séparées, alors que le repository utilise une transaction.

**Décision requise :** choisir une seule façade de persistance playlist et faire déléguer les autres couches à celle-ci, après tests de contrat.

### 8.2 Le scan de bibliothèque n'est pas la persistance

`MediaLibraryService.getAllSongs()` appelle `MusicScannerService.scanAllAudio()` et conserve les pistes dans `_cachedTracks`. Ce cache est en mémoire. Le chemin observé ne prouve donc pas que les pistes scannées sont enregistrées dans la base candidate.

Avant de relier le scanner au stockage canonique, vérifier la stratégie de scan incrémental, les suppressions de fichiers, les chemins déplacés, les métadonnées éditées par l'utilisateur et la déduplication.

### 8.3 Initialisation dégradée

`InitializationManager._runStep()` capture chaque exception sans la relancer ; à la fin, le statut global passe à `done`, même si une étape DB a échoué. C'est utile pour éviter un crash global, mais le statut `done` ne signifie pas que la persistance est opérationnelle.

Il faut conserver le démarrage résilient tout en exposant un état explicite par service (prêt / dégradé / indisponible) et empêcher les écrans d'écrire silencieusement dans un stockage non initialisé. Ne pas transformer une panne DB en bibliothèque vide.

### 8.4 Ancien service SQLite : surface persistante large

`lib/services/database_service.dart` contient encore un service d'environ 965 lignes avec création de schéma, CRUD pistes, playlists, compteurs, classifications et langues. La méthode `resetDatabase()` est présente et supprime le fichier DB dans son implémentation de reset. Aucun appel automatique à cette méthode n'a été confirmé pendant ce passage ; tous les call sites doivent être recherchés avant retrait du service.

